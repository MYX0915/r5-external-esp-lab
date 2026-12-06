<#
.SYNOPSIS
    双字段高亮注入：context 槽位 + 队伍位字段，用于验证 A 路线的完整条件

.DESCRIPTION
    背景
      第 209 节的结论：高亮生效可能需要两组条件同时满足
        ① context 行配置      m_highlightGenericContexts (+0x2A0)
        ② 队伍位授权          m_highlightTeamBits        (+0x1E4)
      之前只单独改 ①，缺少 ②，所以真实玩家不渲染。

    本脚本对敌人实体同时写两个字段，并分别采样观察
      槽位(context) 是否被引擎覆盖
      队伍位字段     是否被引擎覆盖

    安全
      · 只写 1 字节（槽位）+ 1 个 dword（队伍位），不碰 m_iTeamNum
      · 写前把两个字段的原值都备份到文件
      · -Restore 可完整还原

.PARAMETER Context
    context 行号，默认 69（0x45）

.PARAMETER Slot
    context 槽位 0~3，默认 2

.PARAMETER TeamBits
    队伍位字段值，默认 0xFFFFFFFF（全开）
    也可给具体值，例如 0x4 表示只开某一位

.PARAMETER MaxDist
    距离上限（米），默认 400

.PARAMETER WatchSec
    采样观察秒数，默认 8

.PARAMETER Hz
    大于 0 启用高频维持（两个字段一起刷）

.PARAMETER Restore
    从备份还原后退出

.EXAMPLE
    .\ctx-team.ps1
    .\ctx-team.ps1 -TeamBits FFFFFFFF
    .\ctx-team.ps1 -Hz 300
    .\ctx-team.ps1 -Restore
#>
param(
    [int]$Context = 69,
    [int]$Slot = 2,
    [string]$Ctx1 = '',
    [string]$Ctx3 = '',
    [string]$TeamBits = 'FFFFFFFF',
    [int]$MaxDist = 400,
    [int]$WatchSec = 8,
    [int]$Hz = 0,
    [switch]$Restore
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

$OFF_CTX  = 0x2A0
$OFF_BITS = 0x1E4
$BK = 'C:\ProgramData\ctx_team_backup.txt'

if ($Slot -lt 1 -or $Slot -gt 3) {
    Write-Host "Slot 只能是 1~3。槽 0(+0x2A0) 由引擎每帧维护，硬写会导致游戏崩溃（已实测两次 215MB dump）。" -ForegroundColor Red
    Write-Host "槽位布局：0=引擎维护  1=空闲  2=空闲  3=空闲" -ForegroundColor Gray
    return
}
$targetOff = $OFF_CTX + $Slot
$bitsVal = [Convert]::ToUInt32(($TeamBits -replace '^0[xX]', ''), 16)

# ---------------- 还原 ----------------
if ($Restore) {
    Write-Host "还原：从备份恢复槽位与队伍位字段" -ForegroundColor Yellow
    if (-not (Test-Path $BK)) { Write-Host "没有备份文件" -ForegroundColor Green; return }
    $n = 0
    $batch = @()
    foreach ($l in (Get-Content $BK -ErrorAction SilentlyContinue)) {
        if ($l -match '^([0-9A-Fa-f]+)\s+ctx\s+(\d)\s+([0-9A-Fa-f]{2})$') {
            $inst = [Convert]::ToUInt64($Matches[1], 16)
            $sl = [int]$Matches[2]
            $orig = [Convert]::ToByte($Matches[3], 16)
            $batch += @{ Addr = $inst + $OFF_CTX + $sl; Bytes = [byte[]]@($orig) }
        } elseif ($l -match '^([0-9A-Fa-f]+)\s+bits\s+([0-9A-Fa-f]{8})$') {
            $inst = [Convert]::ToUInt64($Matches[1], 16)
            $orig = [Convert]::ToUInt32($Matches[2], 16)
            $batch += @{ Addr = $inst + $OFF_BITS; Bytes = [BitConverter]::GetBytes($orig) }
        }
        if ($batch.Count -ge 40) { [void](Drv-WriteBatch $batch); $n += $batch.Count; $batch = @() }
    }
    if ($batch.Count -gt 0) { [void](Drv-WriteBatch $batch); $n += $batch.Count }
    Write-Host ("  已还原 {0} 处" -f $n) -ForegroundColor Green
    return
}

# ---------------- 主流程 ----------------
Write-Host "=== 双字段高亮注入 ===" -ForegroundColor Cyan
Write-Host ("  槽位 {0}(+0x{1:X}) = 0x{2:X2}" -f $Slot, $targetOff, [byte]$Context) -ForegroundColor Gray
Write-Host ("  队伍位(+0x{0:X}) = 0x{1:X8}" -f $OFF_BITS, $bitsVal) -ForegroundColor Gray
Send-Req "glowoff`r`n" | Out-Null
Start-Sleep -Milliseconds 500

$mb = Drv-ModuleBase
if ($mb -eq 0) { Write-Host "模块基址失败" -ForegroundColor Red; return }

Write-Host "`n等待本地玩家..." -ForegroundColor Yellow
$local = $null
for ($w = 0; $w -lt 90 -and -not $local; $w++) {
    Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
    Send-Req "findlocal`r`n" | Out-Null
    Start-Sleep -Milliseconds 500
    $l = Get-Content 'C:\ProgramData\sc_findlocal.txt' -Encoding UTF8 -ErrorAction SilentlyContinue |
         Where-Object { $_ -match '^idx=' } | Select-Object -First 1
    if ($l -match 'idx=(\d+) inst=0x([0-9A-F]+) ser=(\d+) hp=(\d+) team=(\d+)') {
        $local = [PSCustomObject]@{
            Idx = [int]$Matches[1]; Inst = [Convert]::ToUInt64($Matches[2], 16)
            Serial = [int]$Matches[3]; Hp = [int]$Matches[4]; Team = [int]$Matches[5]
        }
    }
    if (-not $local) { Start-Sleep -Seconds 2 }
}
if (-not $local) { Write-Host "找不到本地玩家（未进对局？）" -ForegroundColor Red; return }
Write-Host ("本地玩家 0x{0:X}  team={1}" -f $local.Inst, $local.Team) -ForegroundColor Cyan

$vt = [uint64]0
for ($try = 0; $try -lt 15 -and -not $vt; $try++) {
    $vtm = Game-ReadVtables -Ents @([PSCustomObject]@{ Inst = $local.Inst; Idx = $local.Idx; Serial = $local.Serial })
    if ($vtm -and $null -ne $vtm[$local.Inst]) { $vt = $vtm[$local.Inst] }
    if (-not $vt) { Start-Sleep -Milliseconds 500 }
}
if (-not $vt) { Write-Host "vtable 读取失败" -ForegroundColor Red; return }

Write-Host "扫描敌人..." -ForegroundColor Yellow
$enemies = @()
for ($try = 0; $try -lt 8 -and $enemies.Count -eq 0; $try++) {
    $all = Game-AllEntities -ModBase $mb -ArrSize 0x200000
    if ($all -and $all.Count -gt 0) {
        $players = Game-EntitiesByVtable -Ents $all -Vtable $vt
        if ($players -and $players.Count -gt 0) {
            $f = Game-ReadFields -Ents $players
            $o = Game-ReadOrigin -Ents $players
            $ang = Drv-Angle
            if ($f.Count -gt 0) {
                foreach ($k in $f.Keys) {
                    if ($k -eq $local.Inst) { continue }
                    $e = $f[$k]
                    if ($e.Hp -le 0 -or $e.Hp -gt 300) { continue }
                    if ($e.Team -lt 1 -or $e.Team -gt 60) { continue }
                    if ($e.Team -eq $local.Team) { continue }
                    $d = 0.0
                    if ($o.ContainsKey($k) -and $ang.HasCam) {
                        $p = $o[$k]
                        $d = [Math]::Sqrt(($p.X - $ang.CamX) * ($p.X - $ang.CamX) + ($p.Y - $ang.CamY) * ($p.Y - $ang.CamY)) / 39.37
                        if ($d -gt $MaxDist) { continue }
                    }
                    $enemies += [PSCustomObject]@{ Inst = $k; D = $d; Team = $e.Team }
                }
            }
        }
    }
    if ($enemies.Count -eq 0) { Start-Sleep -Seconds 2 }
}
if ($enemies.Count -eq 0) { Write-Host "没有找到敌人" -ForegroundColor Red; return }
$enemies = $enemies | Sort-Object D
Write-Host ("找到 {0} 个敌人" -f $enemies.Count) -ForegroundColor Green
$i = 0
foreach ($e in ($enemies | Select-Object -First 6)) {
    Write-Host ("  #{0}  0x{1,-11} team={2,3}  {3,7:N1} 米" -f $i, $e.Inst.ToString('X'), $e.Team, $e.D) -ForegroundColor Gray
    $i++
}

# ---------- 备份两个字段的原值 ----------
Write-Host "`n读取并备份原值..." -ForegroundColor Yellow
$ops = @()
foreach ($e in $enemies) {
    $ops += @{ Addr = $e.Inst + $OFF_CTX;  Len = 4 }
    $ops += @{ Addr = $e.Inst + $OFF_BITS; Len = 4 }
}
$bkLines = @()
$ctxOrig = @{}; $bitsOrig = @{}
for ($k = 0; $k -lt $enemies.Count; $k += 40) {
    $end = [Math]::Min($k + 39, $enemies.Count - 1)
    $chunk = @()
    for ($j = $k; $j -le $end; $j++) {
        $chunk += @{ Addr = $enemies[$j].Inst + $OFF_CTX;  Len = 4 }
        $chunk += @{ Addr = $enemies[$j].Inst + $OFF_BITS; Len = 4 }
    }
    $rr = Drv-ReadBatch $chunk
    if (-not $rr -or ($rr -is [byte[]])) { continue }
    for ($j = $k; $j -le $end; $j++) {
        $iC = ($j - $k) * 2; $iB = $iC + 1
        if ($rr.Count -gt $iB -and $null -ne $rr[$iC] -and $null -ne $rr[$iB]) {
            $c4 = [byte[]]$rr[$iC]; $b4 = [byte[]]$rr[$iB]
            if ($c4.Length -ge 4 -and $b4.Length -ge 4) {
                $ctxOrig[$enemies[$j].Inst]  = $c4
                $bitsOrig[$enemies[$j].Inst] = [BitConverter]::ToUInt32($b4, 0)
                $bkLines += ("{0} ctx {1} {2:X2}" -f $enemies[$j].Inst.ToString('X'), $Slot, $c4[$Slot])
                if ($Ctx1) { $bkLines += ("{0} ctx 1 {1:X2}" -f $enemies[$j].Inst.ToString('X'), $c4[1]) }
                if ($Ctx3) { $bkLines += ("{0} ctx 3 {1:X2}" -f $enemies[$j].Inst.ToString('X'), $c4[3]) }
                $bkLines += ("{0} bits {1:X8}" -f $enemies[$j].Inst.ToString('X'), $bitsOrig[$enemies[$j].Inst])
            }
        }
    }
}
$bkLines | Set-Content $BK -Encoding ASCII
Write-Host ("  已备份 {0} 条到 {1}" -f $bkLines.Count, $BK) -ForegroundColor DarkGray

$shown = 0
foreach ($e in ($enemies | Select-Object -First 5)) {
    if ($ctxOrig.ContainsKey($e.Inst)) {
        $c4 = $ctxOrig[$e.Inst]
        $c0=$(if($c4.Length -gt 0){$c4[0]}else{0}); $c1=$(if($c4.Length -gt 1){$c4[1]}else{0})
        $c2=$(if($c4.Length -gt 2){$c4[2]}else{0}); $c3=$(if($c4.Length -gt 3){$c4[3]}else{0})
        Write-Host ("  0x{0,-11} slots=[{1:X2},{2:X2},{3:X2},{4:X2}]  bits=0x{5:X8}" -f `
            $e.Inst.ToString('X'), $c0, $c1, $c2, $c3, $bitsOrig[$e.Inst]) -ForegroundColor DarkGray
    }
    $shown++
}

# ---------- 写入 ----------
$ctxByte = [byte]$Context
$b1 = if ($Ctx1) { [byte]::Parse(($Ctx1 -replace '^0[xX]',''), 'HexNumber') } else { $null }
$b3 = if ($Ctx3) { [byte]::Parse(($Ctx3 -replace '^0[xX]',''), 'HexNumber') } else { $null }
Write-Host ""
if ($Hz -gt 0) {
    Write-Host ("高频维持 {0} Hz，持续 {1} 秒..." -f $Hz, $WatchSec) -ForegroundColor Yellow
    $cmd = "wrm " + ($enemies.Count * 2)
    foreach ($e in $enemies) {
        $cmd += (" {0:X} {1:X2}"      -f ($e.Inst + $targetOff), $ctxByte)
        $cmd += (" {0:X} {1}"         -f ($e.Inst + $OFF_BITS), ($bitsVal.ToString('X8') -replace '^(.{2})(.{2})(.{2})(.{2})$','$4$3$2$1'))
    }
    $cmd += "`r`n"
    $interval = [Math]::Max(1, [int](1000 / $Hz))
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $sent = 0
    while ($sw.Elapsed.TotalSeconds -lt $WatchSec) { Drv-Send $cmd; $sent++; Start-Sleep -Milliseconds $interval }
    $sw.Stop()
    Write-Host ("  发送 {0} 次，{1:N0} Hz" -f $sent, ($sent / $sw.Elapsed.TotalSeconds)) -ForegroundColor Gray
} else {
    Write-Host "单次写入两个字段..." -ForegroundColor Yellow
    if ($null -ne $b1 -or $null -ne $b3) {
        Write-Host ("  附带：槽1={0}  槽3={1}  （槽0 保持原值不碰）" -f `
            $(if ($null -ne $b1) { "0x{0:X2}" -f $b1 } else { "不变" }), `
            $(if ($null -ne $b3) { "0x{0:X2}" -f $b3 } else { "不变" })) -ForegroundColor Gray
    }
    $w = @()
    foreach ($e in $enemies) {
        $w += @{ Addr = $e.Inst + $targetOff; Bytes = [byte[]]@($ctxByte) }
        if ($null -ne $b1) { $w += @{ Addr = $e.Inst + $OFF_CTX + 1; Bytes = [byte[]]@($b1) } }
        if ($null -ne $b3) { $w += @{ Addr = $e.Inst + $OFF_CTX + 3; Bytes = [byte[]]@($b3) } }
        $w += @{ Addr = $e.Inst + $OFF_BITS;  Bytes = [BitConverter]::GetBytes([uint32]$bitsVal) }
    }
    for ($k = 0; $k -lt $w.Count; $k += 40) {
        $end = [Math]::Min($k + 39, $w.Count - 1)
        [void](Drv-WriteBatch $w[$k..$end])
    }
    Write-Host ("  已写入 {0} 个实体" -f $enemies.Count) -ForegroundColor Green
}

# ---------- 采样 ----------
Write-Host "`n观察 {0} 秒，两个字段分别统计保持情况..." -ForegroundColor Yellow
$ctxSeq = @(); $bitsSeq = @()
for ($t = 0; $t -lt $WatchSec * 2; $t++) {
    Start-Sleep -Milliseconds 500
    $ops2 = @()
    foreach ($e in $enemies) {
        $ops2 += @{ Addr = $e.Inst + $OFF_CTX;  Len = 4 }
        $ops2 += @{ Addr = $e.Inst + $OFF_BITS; Len = 4 }
    }
    $rr2 = Drv-ReadBatch $ops2
    if (-not $rr2 -or ($rr2 -is [byte[]])) { continue }
    $okC = 0; $okB = 0; $ok1 = 0; $ok3 = 0
    for ($j = 0; $j -lt $enemies.Count; $j++) {
        $iC = $j * 2; $iB = $iC + 1
        if ($rr2.Count -gt $iB -and $null -ne $rr2[$iC] -and $null -ne $rr2[$iB]) {
            $c4 = [byte[]]$rr2[$iC]; $b4 = [byte[]]$rr2[$iB]
            if ($c4.Length -ge 4 -and $c4[$Slot] -eq $ctxByte) { $okC++ }
            if ($null -ne $b1 -and $c4.Length -ge 2 -and $c4[1] -eq $b1) { $ok1++ }
            if ($null -ne $b3 -and $c4.Length -ge 4 -and $c4[3] -eq $b3) { $ok3++ }
            if ($b4.Length -ge 4 -and [BitConverter]::ToUInt32($b4,0) -eq $bitsVal) { $okB++ }
        }
    }
    $ctxSeq += $okC; $bitsSeq += $okB
}
Write-Host ("  槽位 {0} 保持: {1}" -f $Slot, ($ctxSeq -join ' ')) -ForegroundColor Gray
Write-Host ("  队伍位   保持: {0}" -f ($bitsSeq -join ' ')) -ForegroundColor Gray
Write-Host ""
$lastC = if ($ctxSeq.Count -gt 0) { $ctxSeq[-1] } else { 0 }
$lastB = if ($bitsSeq.Count -gt 0) { $bitsSeq[-1] } else { 0 }
Write-Host ("  context 槽位: {0}/{1}   队伍位字段: {2}/{1}" -f $lastC, $enemies.Count, $lastB) -ForegroundColor $(if ($lastC -eq $enemies.Count -and $lastB -eq $enemies.Count) { 'Green' } else { 'Yellow' })

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "  请观察：" -ForegroundColor Yellow
Write-Host "    ① 敌人有没有橙色穿墙轮廓" -ForegroundColor Yellow
Write-Host "    ② 小队面板 / 小地图有没有被污染（这是关键区别点）" -ForegroundColor Yellow
Write-Host "  测试结束执行：ctx-team.cmd -Restore" -ForegroundColor Gray
Write-Host "==========================================================" -ForegroundColor Cyan