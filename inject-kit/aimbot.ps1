<#
.SYNOPSIS
    自瞄 · 目标选择与角度解算

.DESCRIPTION
    与 bin\aim2.exe 分工：
      本脚本：选目标、算目标 pitch/yaw、写 sc_aim.txt
      aim2.exe：读推送视角、闭环双轴注入鼠标、检测热键

    瞄准点：实体 origin + 高度偏移（默认 +50，约胸部；+58 约头部）

    目标选择：在当前视角 FOV 锥角内，取角度差最小的存活敌人

.PARAMETER Fov
    FOV 锥角（度），默认 12

.PARAMETER Height
    瞄准点相对 origin 的高度偏移（单位），默认 50

.PARAMETER MaxDist
    最大距离（米），默认 300

.PARAMETER PxPerDeg
    灵敏度，写入 sc_aim.txt 第三行，默认 18.2

.PARAMETER MaxStep
    单步上限像素，默认 40

.PARAMETER Vtable
    实体 vtable 过滤（十六进制）。留空则用本地玩家的 vtable
    靶场测试时传假人 vtable

.PARAMETER LoopMs
    选目标周期，默认 40ms

.EXAMPLE
    .\aimbot.ps1
    .\aimbot.ps1 -Fov 8 -Height 58
    .\aimbot.ps1 -Vtable 0x7FF7E6B3A620
#>
param(
    [double]$Fov = 12.0,
    [double]$Height = 50.0,
    [double]$MaxDist = 300.0,
    [double]$PxPerDeg = 18.2,
    [double]$MaxStep = 40.0,
    [string]$Vtable = '',
    [int]$LoopMs = 40
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

$aimFile = 'C:\ProgramData\sc_aim.txt'

# 驱动的自动扫描会独占请求循环，先停掉
Send-Req "glowoff`r`n" | Out-Null
Start-Sleep -Milliseconds 500

$mb = Drv-ModuleBase
if ($mb -eq 0) {
    Write-Host "模块基址读取失败，驱动可能未加载" -ForegroundColor Red
    return
}
Write-Host ("模块基址 0x{0:X}" -f $mb) -ForegroundColor Cyan

# ---------- 本地玩家 ----------
function Get-LocalPlayer {
    Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
    Send-Req "findlocal`r`n" | Out-Null
    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Milliseconds 100
        $f = 'C:\ProgramData\sc_findlocal.txt'
        if (Test-Path $f) {
            $l = Get-Content $f -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^idx=' } | Select-Object -First 1
            if ($l -match 'idx=(\d+) inst=0x([0-9A-F]+) ser=(\d+) hp=(\d+) team=(\d+)') {
                return [PSCustomObject]@{
                    Idx = [int]$Matches[1]; Inst = [Convert]::ToUInt64($Matches[2],16)
                    Serial = [int]$Matches[3]; Hp = [int]$Matches[4]; Team = [int]$Matches[5]
                }
            }
        }
    }
    return $null
}

$local = Get-LocalPlayer
if (-not $local) { Write-Host "找不到本地玩家" -ForegroundColor Red; return }
Write-Host ("本地玩家 0x{0:X}  team={1}  hp={2}" -f $local.Inst, $local.Team, $local.Hp) -ForegroundColor Cyan

# vtable
if ($Vtable) {
    $vt = [Convert]::ToUInt64(($Vtable -replace '^0[xX]',''), 16)
} else {
    $vtm = Game-ReadVtables -Ents @([PSCustomObject]@{ Inst = $local.Inst; Idx = $local.Idx; Serial = $local.Serial })
    $vt = $vtm[$local.Inst]
}
if (-not $vt) { Write-Host "vtable 读取失败" -ForegroundColor Red; return }
Write-Host ("vtable 0x{0:X}" -f $vt) -ForegroundColor DarkGray

Write-Host ""
Write-Host ("自瞄已启动  FOV={0}°  瞄准高度=+{1}  最大距离={2}米  px/deg={3}  单步={4}px" -f $Fov, $Height, $MaxDist, $PxPerDeg, $MaxStep) -ForegroundColor Yellow
Write-Host "按住热键（默认鼠标侧键 2）开始自瞄，松开停止" -ForegroundColor Yellow
Write-Host "Ctrl+C 退出" -ForegroundColor DarkGray
Write-Host ""

$lastRefresh = [datetime]::MinValue
$enemies = @()
$loop = 0
$hitCount = 0

while ($true) {
    $loop++

    # 每 3 秒刷新目标列表
    if (((Get-Date) - $lastRefresh).TotalSeconds -gt 3) {
        $all = Game-AllEntities -ModBase $mb -ArrSize 0x100000
        if ($all -and $all.Count -gt 0) {
            $players = Game-EntitiesByVtable -Ents $all -Vtable $vt
            if ($players -and $players.Count -gt 0) {
                $f = Game-ReadFields -Ents $players
                $o = Game-ReadOrigin -Ents $players
                $enemies = @()
                foreach ($k in $f.Keys) {
                    $e = $f[$k]
                    if ($e.Hp -le 0 -or $e.Hp -gt 300) { continue }
                    if ($e.Team -eq $local.Team) { continue }
                    if (-not $o.ContainsKey($k)) { continue }
                    $p = $o[$k]
                    if ($p.X -eq 0 -and $p.Y -eq 0) { continue }
                    $enemies += [PSCustomObject]@{ Inst = $k; Hp = $e.Hp; Team = $e.Team; X = $p.X; Y = $p.Y; Z = $p.Z }
                }
            } else { $enemies = @() }
        }
        $lastRefresh = Get-Date
    }

    $ang = Drv-Angle
    if (-not $ang -or -not $ang.HasCam) { Start-Sleep -Milliseconds $LoopMs; continue }
    if ($ang.CamX -eq 0 -and $ang.CamY -eq 0) { Start-Sleep -Milliseconds $LoopMs; continue }

    if ($enemies.Count -eq 0) {
        Remove-Item $aimFile -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 200
        continue
    }

    # 选角度差最小的目标
    $best = $null
    $bestScore = 9999.0
    foreach ($e in $enemies) {
        $dx = $e.X - $ang.CamX
        $dy = $e.Y - $ang.CamY
        $dz = $e.Z + $Height - $ang.CamZ
        $horiz = [math]::Sqrt($dx * $dx + $dy * $dy)
        if ($horiz -lt 1.0) { continue }
        $distM = [math]::Sqrt($dx * $dx + $dy * $dy + $dz * $dz) / 39.37
        if ($distM -gt $MaxDist) { continue }

        $tYaw   = [math]::Atan2($dy, $dx) * 180.0 / [math]::PI
        $tPitch = -[math]::Atan2($dz, $horiz) * 180.0 / [math]::PI

        $dYaw = $tYaw - $ang.Yaw
        while ($dYaw -gt  180.0) { $dYaw -= 360.0 }
        while ($dYaw -lt -180.0) { $dYaw += 360.0 }
        $dPitch = $tPitch - $ang.Pitch

        $score = [math]::Sqrt($dYaw * $dYaw + $dPitch * $dPitch)
        if ($score -lt $bestScore) {
            $bestScore = $score
            $best = [PSCustomObject]@{
                Inst = $e.Inst; Hp = $e.Hp; Dist = $distM
                Pitch = $tPitch; Yaw = $tYaw; Score = $score
            }
        }
    }

    if ($best -and $best.Score -le $Fov) {
        $hitCount++
        $content = ("{0:F3}`r`n{1:F3}`r`n{2:F2}`r`n{3:F2}`r`n" -f $best.Pitch, $best.Yaw, $PxPerDeg, $MaxStep)
        [System.IO.File]::WriteAllText($aimFile, $content, (New-Object System.Text.UTF8Encoding($false)))
        if (($loop % 25) -eq 0) {
            Write-Host ("  锁定 0x{0:X}  {1:F0}米  hp={2}  偏差 {3:F1}°  目标 pitch={4:F1} yaw={5:F1}" -f `
                $best.Inst, $best.Dist, $best.Hp, $best.Score, $best.Pitch, $best.Yaw) -ForegroundColor Green
        }
    } else {
        Remove-Item $aimFile -Force -ErrorAction SilentlyContinue
        if (($loop % 25) -eq 0) {
            Write-Host ("  视野内无目标（最近 {0:F1}°，FOV {1}°）" -f $(if ($best) { $best.Score } else { 999 }), $Fov) -ForegroundColor DarkGray
        }
    }

    Start-Sleep -Milliseconds $LoopMs
}
