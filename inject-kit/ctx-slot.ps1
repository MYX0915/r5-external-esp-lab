<#
.SYNOPSIS
    只写 m_highlightGenericContexts 的指定槽位（默认槽 2），不碰引擎维护的槽 0

.DESCRIPTION
    背景
      训练场已实测：给实体 +0x2A0 写 0x45454545（四槽全 69）即可获得原生穿墙轮廓，
      不需要 sonar_detected、不需要开镜、不需要改 vis、也不需要 postProcess 位。

      正式对局的卡点是：真实玩家的槽 0 会被引擎每帧重写回 0x32（row 50），
      而假人不受这条同步逻辑影响。

    本脚本的策略
      只写目标槽位的那 1 个字节，槽 0 / 其余槽位保持引擎当前值不动。
      写入后连续采样观察目标槽位是否被引擎改回，据此判断方案 A 是否成立。

    槽位布局（+0x2A0 起 4 字节）
      slot0 = +0x2A0   引擎每帧维护
      slot1 = +0x2A1
      slot2 = +0x2A2   默认写入目标
      slot3 = +0x2A3

.PARAMETER Context
    要写入的 context 行号，默认 69（0x45）

.PARAMETER Slot
    目标槽位 0~3，默认 2

.PARAMETER MaxDist
    距离上限（米），默认 400

.PARAMETER WatchSec
    写入后观察秒数，默认 6

.PARAMETER Hz
    大于 0 时启用高频维持（方案 B 兜底），例如 -Hz 300

.PARAMETER Restore
    只还原：从 ctx_slot_backup.txt 读取原值写回后退出

.EXAMPLE
    .\ctx-slot.ps1
    .\ctx-slot.ps1 -Slot 1 -Context 69
    .\ctx-slot.ps1 -Hz 300
    .\ctx-slot.ps1 -Restore
#>
param(
    [int]$Context = 69,
    [int]$Slot = 2,
    [int]$MaxDist = 400,
    [int]$WatchSec = 6,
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

$OFF_CTX = 0x2A0
$BK = 'C:\ProgramData\ctx_slot_backup.txt'

if ($Slot -lt 0 -or $Slot -gt 3) { Write-Host "Slot 必须是 0~3" -ForegroundColor Red; return }
$targetOff = $OFF_CTX + $Slot

# ---------------- 还原模式 ----------------
if ($Restore) {
    Write-Host "还原：从备份文件恢复各实体的槽位原值" -ForegroundColor Yellow
    if (-not (Test-Path $BK)) { Write-Host "没有备份文件" -ForegroundColor Green; return }
    $lines = Get-Content $BK -ErrorAction SilentlyContinue
    $n = 0; $skip = 0
    $batch = @()
    foreach ($l in $lines) {
        if ($l -match '^([0-9A-Fa-f]+)\s+(\d)\s+([0-9A-Fa-f]{2})$') {
            $inst = [Convert]::ToUInt64($Matches[1], 16)
            $sl = [int]$Matches[2]
            $orig = [Convert]::ToByte($Matches[3], 16)
            $batch += @{ Addr = $inst + $OFF_CTX + $sl; Bytes = [byte[]]@($orig) }
            if ($batch.Count -ge 40) {
                [void](Drv-WriteBatch $batch); $n += $batch.Count; $batch = @()
            }
        } else { $skip++ }
    }
    if ($batch.Count -gt 0) { [void](Drv-WriteBatch $batch); $n += $batch.Count }
    Write-Host ("  已还原 {0} 处，跳过 {1} 行" -f $n, $skip) -ForegroundColor Green
    return
}

# ---------------- 主流程 ----------------
Write-Host ("=== 只写槽位 {0}（+0x{1:X}）= context {2} ===" -f $Slot, $targetOff, $Context) -ForegroundColor Cyan
Send-Req "glowoff`r`n" | Out-Null
Start-Sleep -Milliseconds 500

$mb = Drv-ModuleBase
if ($mb -eq 0) { Write-Host "模块基址失败" -ForegroundColor Red; return }

Write-Host "等待本地玩家..." -ForegroundColor Yellow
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

# ---------- 收集敌人 ----------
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
foreach ($e in ($enemies | Select-Object -First 8)) {
    Write-Host ("  #{0}  0x{1,-11} team={2,3}  {3,7:N1} 米" -f $i, $e.Inst.ToString('X'), $e.Team, $e.D) -ForegroundColor Gray
    $i++
}

# ---------- 记录原值 ----------
Write-Host ""
Write-Host "读取并备份各实体的 4 个槽位原值..." -ForegroundColor Yellow
$ops = @()
foreach ($e in $enemies) { $ops += @{ Addr = $e.Inst + $OFF_CTX; Len = 4 } }
$origMap = @{}
$bkLines = @()
for ($k = 0; $k -lt $ops.Count; $k += 40) {
    $end = [Math]::Min($k + 39, $ops.Count - 1)
    $chunk = $ops[$k..$end]
    $origMap = @{}
    break
}
# 直接全量读（敌人不多）
$rr = Drv-ReadBatch $ops
$idx = 0
$origMap = @{}
foreach ($e in $enemies) {
    if ($rr -and -not ($rr -is [byte[]]) -and $rr.Count -gt $idx -and $null -ne $rr[$idx] -and $rr[$idx].Length -ge 4) {
        $b4 = $rr[$idx]
        $origMap[$e.Inst] = [BitConverter]::ToUInt32($b4, 0)
        $bkLines += ("{0} {1} {2:X2}" -f $e.Inst.ToString('X'), $Slot, $b4[$Slot])
    }
    $idx++
}
$bkLines | Set-Content $BK -Encoding ASCII
Write-Host ("  已备份 {0} 条到 {1}" -f $bkLines.Count, $BK) -ForegroundColor DarkGray

# 显示前几个的原值
$shown = 0
foreach ($e in ($enemies | Select-Object -First 5)) {
    if ($origMap.ContainsKey($e.Inst)) {
        $v = $origMap[$e.Inst]
        Write-Host ("  0x{0,-11} 原 contexts = 0x{1:X8}  槽{2} = 0x{3:X2}" -f `
            $e.Inst.ToString('X'), $v, $Slot, (($v -shr ($Slot*8)) -band 0xFF)) -ForegroundColor DarkGray
    }
    $shown++
}

# ---------- 写入 ----------
$ctxByte = [byte]$Context
Write-Host ""
Write-Host ("写入槽位 {0} = 0x{1:X2}（其余槽位不动）..." -f $Slot, $ctxByte) -ForegroundColor Yellow

if ($Hz -gt 0) {
    Write-Host ("  高频维持模式：{0} Hz，持续 {1} 秒" -f $Hz, $WatchSec) -ForegroundColor Yellow
    $cmdBase = "wrm " + $enemies.Count
    foreach ($e in $enemies) {
        $cmdBase += (" {0:X} {1:X2}" -f ($e.Inst + $targetOff), $ctxByte)
    }
    $cmdBase += "`r`n"
    $interval = [Math]::Max(1, [int](1000 / $Hz))
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $sent = 0
    while ($sw.Elapsed.TotalSeconds -lt $WatchSec) {
        Drv-Send $cmdBase
        $sent++
        Start-Sleep -Milliseconds $interval
    }
    $sw.Stop()
    Write-Host ("  发送 {0} 次，实际 {1:N0} Hz" -f $sent, ($sent / $sw.Elapsed.TotalSeconds)) -ForegroundColor Gray
} else {
    $w = @()
    foreach ($e in $enemies) { $w += @{ Addr = $e.Inst + $targetOff; Bytes = [byte[]]@($ctxByte) } }
    for ($k = 0; $k -lt $w.Count; $k += 40) {
        $end = [Math]::Min($k + 39, $w.Count - 1)
        [void](Drv-WriteBatch $w[$k..$end])
    }
    Write-Host ("  已单次写入 {0} 个实体" -f $w.Count) -ForegroundColor Green
}

# ---------- 观察目标槽位是否被覆盖 ----------
Write-Host ""
Write-Host ("观察 {0} 秒，看槽位 {1} 是否被引擎改回..." -f $WatchSec, $Slot) -ForegroundColor Yellow
$ops2 = @()
foreach ($e in $enemies) { $ops2 += @{ Addr = $e.Inst + $OFF_CTX; Len = 4 } }
$stillTarget = 0
$changed = 0
$samples = @()
for ($t = 0; $t -lt $WatchSec * 2; $t++) {
    Start-Sleep -Milliseconds 500
    $rr2 = Drv-ReadBatch $ops2
    if (-not $rr2 -or ($rr2 -is [byte[]])) { continue }
    $i2 = 0; $okCnt = 0
    foreach ($e in $enemies) {
        if ($rr2.Count -gt $i2 -and $null -ne $rr2[$i2] -and $rr2[$i2].Length -ge 4) {
            $cur = ($rr2[$i2][$Slot])
            if ($cur -eq $ctxByte) { $okCnt++ }
        }
        $i2++
    }
    $samples += $okCnt
    $stillTarget = $okCnt
    $changed = $enemies.Count - $okCnt
}

Write-Host ("  采样（每 500ms，保持住的数量）：" + ($samples -join ' ')) -ForegroundColor Gray
Write-Host ""
if ($stillTarget -eq $enemies.Count) {
    Write-Host ("  ✓ 全部 {0} 个实体的槽位 {1} 保持住了，方案 A 成立" -f $enemies.Count, $Slot) -ForegroundColor Green
} elseif ($stillTarget -gt 0) {
    Write-Host ("  ⚠ 部分保持：{0}/{1}，其余被引擎改回" -f $stillTarget, $enemies.Count) -ForegroundColor Yellow
} else {
    Write-Host ("  ✗ 全部被引擎改回，方案 A 不成立，需改用 -Hz 高频维持（方案 B）") -ForegroundColor Red
}

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host ("  请观察：敌人身上有没有出现穿墙轮廓？" ) -ForegroundColor Yellow
Write-Host ("  测试结束执行：ctx-slot.cmd -Restore") -ForegroundColor Gray
Write-Host "==========================================================" -ForegroundColor Cyan
