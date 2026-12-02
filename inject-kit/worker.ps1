<#
.SYNOPSIS
    功能工作进程 —— 承载所有逻辑，与 UI 完全解耦

.DESCRIPTION
    menu.ps1 只负责面板显示和写开关文件；本进程读开关文件干活。
    这样 UI 线程永远不会被内存读取阻塞，Insert 也不会失灵。

    开关文件 C:\ProgramData\fx_flags.txt，内容形如：
        glow=1
        aim=0
        nade=0
        lootseq=3        （每次菜单勾选物资描边就自增，本进程检测到变化就应用一次）

    本进程职责：
      · Watch-Game：每 2 秒检测游戏是否重开 / 队伍号是否变化，自动重新初始化
      · glow=1：维持 glowsys（队伍号变化时自动重发）
      · aim=1：拉起 bin\aim2.exe + 跑目标选择循环，写 sc_aim.txt
      · nade=1：拉起 nade-agent.ps1
#>
param(
    [double]$Fov = 25.0,
    [double]$Height = 50.0,
    [double]$PxPerDeg = 18.2,
    [double]$MaxStep = 40.0,
    [double]$Lead = 0.15      # 预测提前量（秒）：补偿推送延迟 + 平滑收敛时间
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

$flagFile  = 'C:\ProgramData\fx_flags.txt'
$aimFile   = 'C:\ProgramData\sc_aim.txt'
$statusFile = 'C:\ProgramData\fx_status.txt'
$aim2Path  = Join-Path $here 'bin\aim2.exe'
$nadePath  = Join-Path $here 'nade-agent.ps1'

# ---------- 状态 ----------
$script:LocalInst = [uint64]0
$script:LocalVt   = [uint64]0
$script:LocalTeam = 0
$script:ModBase   = [uint64]0
$script:GameUp    = $false
$script:GlowOn    = $false
$script:GlowTeam  = -1
$script:AimOn     = $false
$script:Aim2Proc  = $null
$script:NadeProc  = $null
$script:Enemies   = @()
$script:LastRefresh = [datetime]::MinValue
$script:LastTeamScan = [datetime]::MinValue
$script:EnemyMode = ''      # 'player' 或 'dummy'
$script:DummyVt   = [uint64]0   # 缓存假人 vtable，避免每次都跑 findteam
$script:EnemyInsts = @()        # 全量扫描得到的实例列表（轻量刷新用）
$script:LastFullScan = [datetime]::MinValue
$script:LastPosUpdate = [datetime]::MinValue
$script:EnemyVel = @{}          # inst -> @{VX;VY;VZ}   速度估计（EMA 平滑）
$script:EnemyPrev = @{}         # inst -> @{X;Y;Z;T}   上一次采样
$script:LastWatch   = [datetime]::MinValue
$script:LastLootSeq = -1

function Read-Flags {
    $f = @{ glow = 0; aim = 0; nade = 0; lootseq = 0 }
    if (-not (Test-Path $flagFile)) { return $f }
    foreach ($l in (Get-Content $flagFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
        if ($l -match '^\s*(\w+)\s*=\s*(-?\d+)') {
            $k = $Matches[1]; $v = [int]$Matches[2]
            if ($f.ContainsKey($k)) { $f[$k] = $v }
        }
    }
    return $f
}

function Write-Status([string]$t) {
    try { [System.IO.File]::WriteAllText($statusFile, $t, (New-Object System.Text.UTF8Encoding($false))) } catch { }
}

# ---------- 游戏状态 ----------
function Resolve-Local {
    $mb = Drv-ModuleBase
    if ($mb -eq 0) { return $false }
    $script:ModBase = $mb

    Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
    Send-Req "findlocal`r`n" | Out-Null
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Milliseconds 100
        $p = 'C:\ProgramData\sc_findlocal.txt'
        if (Test-Path $p) {
            $l = Get-Content $p -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^idx=' } | Select-Object -First 1
            if ($l -match 'idx=(\d+) inst=0x([0-9A-F]+) ser=(\d+) hp=(\d+) team=(\d+)') {
                $hp = [int]$Matches[4]; $team = [int]$Matches[5]
                if ($hp -le 0 -or $team -lt 1 -or $team -gt 60) { continue }
                $inst = [Convert]::ToUInt64($Matches[2],16)
                $vtm = Game-ReadVtables -Ents @([PSCustomObject]@{ Inst=$inst; Idx=[int]$Matches[1]; Serial=[int]$Matches[3] })
                $vt = $vtm[$inst]
                if (-not $vt) { continue }
                $script:LocalInst = $inst
                $script:LocalTeam = $team
                $script:LocalVt = $vt
                return $true
            }
        }
    }
    return $false
}

function Test-LocalValid {
    if ($script:LocalInst -eq 0 -or $script:LocalVt -eq 0) { return $false }
    $r = Drv-ReadBatch @(
        @{ Addr = $script:LocalInst; Len = 8 },
        @{ Addr = $script:LocalInst + 0x330; Len = 4 }
    )
    if (-not $r) { return $false }
    if ($r -is [byte[]]) { return $false }
    if ($r.Count -lt 2 -or $null -eq $r[0]) { return $false }
    $vt = [BitConverter]::ToUInt64($r[0], 0)
    return ($vt -eq $script:LocalVt)
}

function Watch-Game {
    $now = Get-Date
    if (($now - $script:LastWatch).TotalSeconds -lt 2) { return }
    $script:LastWatch = $now

    if (Test-LocalValid) { $script:GameUp = $true; return }

    $script:GameUp = $false
    $script:Enemies = @()
    $script:GlowTeam = -1
    if (Resolve-Local) {
        $script:GameUp = $true
        $script:LastRefresh = [datetime]::MinValue
        Write-Status ("就绪  我方队伍 {0}" -f $script:LocalTeam)
    } else {
        Write-Status '等待游戏进入对局...'
    }
}

function FullScan-Enemies {
    if (-not $script:GameUp -or $script:LocalVt -eq 0) { return }

    $all = Game-AllEntities -ModBase $script:ModBase -ArrSize 0x100000
    if (-not $all -or $all.Count -eq 0) { return }

    # ① 快路径 A：按本地玩家 vtable 找同类实体（真实对局）
    $list = @()
    $players = Game-EntitiesByVtable -Ents $all -Vtable $script:LocalVt
    if ($players -and $players.Count -gt 0) {
        $f = Game-ReadFields -Ents $players
        $o = Game-ReadOrigin -Ents $players
        foreach ($k in $f.Keys) {
            $e = $f[$k]
            if ($e.Hp -le 0 -or $e.Hp -gt 300) { continue }
            if ($e.Team -eq $script:LocalTeam) { continue }
            if (-not $o.ContainsKey($k)) { continue }
            $p = $o[$k]
            if ($p.X -eq 0 -and $p.Y -eq 0) { continue }
            $list += [PSCustomObject]@{ Inst=$k; Hp=$e.Hp; X=$p.X; Y=$p.Y; Z=$p.Z }
        }
    }

    # ② 快路径 B：用缓存的假人 vtable（训练场，无需 findteam）
    if ($list.Count -eq 0 -and $script:DummyVt -ne 0) {
        $dummies = Game-EntitiesByVtable -Ents $all -Vtable $script:DummyVt
        if ($dummies -and $dummies.Count -gt 0) {
            $f2 = Game-ReadFields -Ents $dummies
            $o2 = Game-ReadOrigin -Ents $dummies
            foreach ($k in $f2.Keys) {
                $e = $f2[$k]
                if ($e.Hp -le 0 -or $e.Hp -gt 200) { continue }
                if (-not $o2.ContainsKey($k)) { continue }
                $p = $o2[$k]
                if ($p.X -eq 0 -and $p.Y -eq 0) { continue }
                $list += [PSCustomObject]@{ Inst=$k; Hp=$e.Hp; X=$p.X; Y=$p.Y; Z=$p.Z }
            }
        }
    }

    # ③ 慢路径：两条快路都空才跑 findteam（最多 20 秒一次）
    if ($list.Count -eq 0) {
        $now = Get-Date
        if (($now - $script:LastTeamScan).TotalSeconds -ge 20) {
            $script:LastTeamScan = $now
            Remove-Item 'C:\ProgramData\sc_findteam.txt' -Force -ErrorAction SilentlyContinue
            $sendAt = Get-Date
            Send-Req "findteam 97`r`n" | Out-Null

            # 不再固定睡 8 秒：轮询文件时间戳，最多等 6 秒
            for ($w = 0; $w -lt 60; $w++) {
                Start-Sleep -Milliseconds 100
                $fp = 'C:\ProgramData\sc_findteam.txt'
                if (Test-Path $fp) {
                    $fi = Get-Item $fp
                    if ($fi.LastWriteTime -ge $sendAt) {
                        $txt = Get-Content $fp -Encoding UTF8 -ErrorAction SilentlyContinue
                        if ($txt -match 'found=') { break }
                    }
                }
            }

            # 从结果里拿一个假人，读出它的 vtable 缓存起来
            $p2 = 'C:\ProgramData\sc_findteam.txt'
            if (Test-Path $p2) {
                foreach ($l in (Get-Content $p2 -Encoding UTF8 -ErrorAction SilentlyContinue)) {
                    if ($l -match 'inst=0x([0-9A-F]+)') {
                        $probe = [Convert]::ToUInt64($Matches[1],16)
                        $vr = Drv-ReadBatch @(@{ Addr = $probe; Len = 8 })
                        $vb = if ($vr -is [byte[]]) { $vr } elseif ($vr -and $vr.Count -gt 0) { $vr[0] } else { $null }
                        if ($vb -and $vb.Length -ge 8) {
                            $v = [BitConverter]::ToUInt64($vb, 0)
                            if ($v -gt 0x7FF000000000 -and $v -lt 0x800000000000) {
                                $script:DummyVt = $v
                            }
                        }
                        break
                    }
                }
            }
        }

        # 用刚才得到的结果直接解析
        $p3 = 'C:\ProgramData\sc_findteam.txt'
        if (Test-Path $p3) {
            foreach ($l in (Get-Content $p3 -Encoding UTF8 -ErrorAction SilentlyContinue)) {
                if ($l -match 'idx=(\d+).*inst=0x([0-9A-F]+).*hp=(\d+).*pos=\(([-\d.]+),([-\d.]+),([-\d.]+)\)') {
                    $hp = [int]$Matches[3]
                    if ($hp -le 0 -or $hp -gt 200) { continue }
                    $list += [PSCustomObject]@{
                        Inst = [Convert]::ToUInt64($Matches[2],16)
                        Hp = $hp
                        X = [double]$Matches[4]; Y = [double]$Matches[5]; Z = [double]$Matches[6]
                    }
                }
            }
        }
    }

    if ($list.Count -gt 0) {
        $script:EnemyMode = '假人'
    } else {
        $script:EnemyMode = ''
    }
    $script:Enemies = $list
    $script:EnemyInsts = @($list | ForEach-Object { $_.Inst })
    $script:LastFullScan = Get-Date
    Update-Velocity $list
}

# 根据两次采样的位置差估算速度，用 EMA 平滑抑制噪声
function Update-Velocity($list) {
    $now = Get-Date
    foreach ($e in $list) {
        $prev = $script:EnemyPrev[$e.Inst]
        if ($prev) {
            $dt = ($now - $prev.T).TotalSeconds
            if ($dt -gt 0.02 -and $dt -lt 1.0) {
                $vx = ($e.X - $prev.X) / $dt
                $vy = ($e.Y - $prev.Y) / $dt
                $vz = ($e.Z - $prev.Z) / $dt
                # 粒子不可能超过 1500 单位/秒（约 38 米/秒）
                if ($vx -gt 1500 -or $vx -lt -1500) { $vx = 0 }
                if ($vy -gt 1500 -or $vy -lt -1500) { $vy = 0 }
                if ($vz -gt 1500 -or $vz -lt -1500) { $vz = 0 }
                $old = $script:EnemyVel[$e.Inst]
                if ($old) {
                    # EMA: 新值占 35%，避免单次误差带偏
                    $vx = $old.VX * 0.65 + $vx * 0.35
                    $vy = $old.VY * 0.65 + $vy * 0.35
                    $vz = $old.VZ * 0.65 + $vz * 0.35
                }
                $script:EnemyVel[$e.Inst] = [PSCustomObject]@{ VX=$vx; VY=$vy; VZ=$vz }
            }
        }
        $script:EnemyPrev[$e.Inst] = [PSCustomObject]@{ X=$e.X; Y=$e.Y; Z=$e.Z; T=$now }
    }
}

function FastUpdate-Enemies {
    if ($script:Enemies.Count -eq 0) { return }
    $ents = @()
    foreach ($e in $script:Enemies) {
        $ents += [PSCustomObject]@{ Inst = $e.Inst; Idx = 0; Serial = 0 }
    }
    $o = Game-ReadOrigin -Ents $ents
    $list = @()
    foreach ($e in $script:Enemies) {
        if (-not $o.ContainsKey($e.Inst)) { continue }
        $p = $o[$e.Inst]
        if ($p.X -eq 0 -and $p.Y -eq 0) { continue }
        $list += [PSCustomObject]@{ Inst=$e.Inst; Hp=$e.Hp; X=$p.X; Y=$p.Y; Z=$p.Z }
    }
    if ($list.Count -gt 0) {
        $script:Enemies = $list
        Update-Velocity $list
    }
    $script:LastPosUpdate = Get-Date
}

# ---------- 自瞄 ----------
function Start-Aim2 {
    if ($script:Aim2Proc -and -not $script:Aim2Proc.HasExited) { return }
    if (-not (Test-Path $aim2Path)) { return }
    # 清掉所有残留 aim2，避免重复注入
    Get-Process aim2 -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch { } }
    Start-Sleep -Milliseconds 200
    $script:Aim2Proc = Start-Process -FilePath $aim2Path -ArgumentList @(
        $PxPerDeg.ToString(), $MaxStep.ToString(), '0x02', '-1'
    ) -WindowStyle Minimized -PassThru
}

function Stop-Aim2 {
    Remove-Item $aimFile -Force -ErrorAction SilentlyContinue
    if ($script:Aim2Proc -and -not $script:Aim2Proc.HasExited) { try { $script:Aim2Proc.Kill() } catch { } }
    $script:Aim2Proc = $null
}

function Tick-Aim {
    if (-not $script:AimOn) { Write-Status '自瞄: 开关未开'; return }
    if (-not $script:GameUp) { Remove-Item $aimFile -Force -ErrorAction SilentlyContinue; Write-Status '自瞄: 等待对局'; return }

    # 分层刷新：全量 5 秒一次（~940ms），轻量 0.3 秒一次（~50ms）
    $nowA = Get-Date
    if (($nowA - $script:LastFullScan).TotalSeconds -gt 2) {
        FullScan-Enemies
    } elseif (($nowA - $script:LastPosUpdate).TotalSeconds -gt 0.15) {
        FastUpdate-Enemies
    }
    if ($script:Enemies.Count -eq 0) { Write-Status '自瞄: 扫描中（暂无目标）' }
    if ($script:Enemies.Count -eq 0) {
        Remove-Item $aimFile -Force -ErrorAction SilentlyContinue
        Write-Status '自瞄: 无敌人'
        return
    }

    $ang = Drv-Angle
    if (-not $ang -or -not $ang.HasCam) { return }
    if ($ang.CamX -eq 0 -and $ang.CamY -eq 0) { return }

    $best = $null; $bestScore = 9999.0
    foreach ($e in $script:Enemies) {
        # 预测位置：当前位置 + 速度 × 提前量
        $px = $e.X; $py = $e.Y; $pz = $e.Z
        $vel = $script:EnemyVel[$e.Inst]
        if ($vel) {
            $px += $vel.VX * $Lead
            $py += $vel.VY * $Lead
            $pz += $vel.VZ * $Lead
        }
        $dx = $px - $ang.CamX
        $dy = $py - $ang.CamY
        $dz = $pz + $Height - $ang.CamZ
        $horiz = [math]::Sqrt($dx*$dx + $dy*$dy)
        if ($horiz -lt 1.0) { continue }
        $tYaw   = [math]::Atan2($dy, $dx) * 180.0 / [math]::PI
        $tPitch = -[math]::Atan2($dz, $horiz) * 180.0 / [math]::PI
        $dYaw = $tYaw - $ang.Yaw
        while ($dYaw -gt  180.0) { $dYaw -= 360.0 }
        while ($dYaw -lt -180.0) { $dYaw += 360.0 }
        $dPitch = $tPitch - $ang.Pitch
        $score = [math]::Sqrt($dYaw*$dYaw + $dPitch*$dPitch)
        if ($score -lt $bestScore) {
            $bestScore = $score
            $best = [PSCustomObject]@{ Inst=$e.Inst; Hp=$e.Hp; Pitch=$tPitch; Yaw=$tYaw; Score=$score }
        }
    }

    if ($best -and $best.Score -le $Fov) {
        $content = ("{0:F3}`r`n{1:F3}`r`n{2:F2}`r`n{3:F2}`r`n" -f $best.Pitch, $best.Yaw, $PxPerDeg, $MaxStep)
        [System.IO.File]::WriteAllText($aimFile, $content, (New-Object System.Text.UTF8Encoding($false)))
        Write-Status ("自瞄: 锁定 {0} 0x{1:X} hp={2} 偏差 {3:F1}°" -f $script:EnemyMode, $best.Inst, $best.Hp, $best.Score)
    } else {
        Remove-Item $aimFile -Force -ErrorAction SilentlyContinue
        Write-Status ("自瞄: 视野内无目标（最近 {0:F1}°）" -f $(if ($best) { $best.Score } else { 999 }))
    }
}

# ---------- 单实例保护 ----------
$pidFile = 'C:\ProgramData\fx_worker.pid'
if (Test-Path $pidFile) {
    $oldPid = 0
    try { $oldPid = [int](Get-Content $pidFile -Raw -ErrorAction SilentlyContinue) } catch { }
    if ($oldPid -gt 0 -and $oldPid -ne $PID) {
        $alive = Get-Process -Id $oldPid -ErrorAction SilentlyContinue
        if ($alive) {
            Write-Host "worker already running (PID $oldPid), exit" -ForegroundColor Yellow
            return
        }
    }
}
[System.IO.File]::WriteAllText($pidFile, $PID.ToString(), (New-Object System.Text.UTF8Encoding($false)))

# ---------- 主循环 ----------
Get-Process aim2 -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch { } }
Write-Host "worker started PID=$PID" -ForegroundColor Cyan
Send-Req "glowoff`r`n" | Out-Null
Start-Sleep -Milliseconds 500

$tick = 0
while ($true) {
    $tick++
    $f = Read-Flags

    # 每 12 次循环（约 2 秒）做一次游戏状态检测
    if (($tick % 12) -eq 0) { Watch-Game }

    # ---- 描边 ----
    $wantGlow = ($f.glow -eq 1)
    if ($wantGlow) {
        if (-not $script:GlowOn -or ($script:GameUp -and $script:LocalTeam -ne $script:GlowTeam)) {
            Send-Req "glowspoof 1`r`n" | Out-Null
            Start-Sleep -Milliseconds 200
            Send-Req ("glowsys on {0} 300`r`n" -f $(if ($script:LocalTeam -gt 0) { $script:LocalTeam } else { 2 })) | Out-Null
            $script:GlowOn = $true
            $script:GlowTeam = $script:LocalTeam
            Write-Status ("敌人描边: 开（队伍 {0}）" -f $script:LocalTeam)
        }
    } else {
        if ($script:GlowOn) {
            Send-Req "glowsys off`r`n" | Out-Null
            $script:GlowOn = $false
            $script:GlowTeam = -1
            Write-Status '敌人描边: 关'
        }
    }

    # ---- 物资描边（一次性，按 lootseq 变化触发）----
    if ($f.lootseq -ne $script:LastLootSeq) {
        if ($script:LastLootSeq -ne -1) {
            Start-Process -FilePath 'powershell' -ArgumentList @(
                '-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $here 'apply-loot-preset.ps1')
            ) -WindowStyle Hidden
            Write-Status '物资描边: 已应用'
        }
        $script:LastLootSeq = $f.lootseq
    }

    # ---- 自瞄 ----
    $script:AimOn = ($f.aim -eq 1)
    if ($script:AimOn) { Start-Aim2; Tick-Aim } else { Stop-Aim2 }

    # ---- 手雷 ----
    if ($f.nade -eq 1) {
        if (-not $script:NadeProc -or $script:NadeProc.HasExited) {
            $script:NadeProc = Start-Process -FilePath 'powershell' -ArgumentList @(
                '-NoProfile','-ExecutionPolicy','Bypass','-File',$nadePath
            ) -WindowStyle Minimized -PassThru
            Write-Status '手雷辅助: 已启动'
        }
    } else {
        if ($script:NadeProc -and -not $script:NadeProc.HasExited) {
            try { $script:NadeProc.Kill() } catch { }
            $script:NadeProc = $null
            Write-Status '手雷辅助: 已停止'
        }
    }

    Start-Sleep -Milliseconds 40
}
