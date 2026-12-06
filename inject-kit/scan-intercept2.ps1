<#
.SYNOPSIS
    扫描拦截实验 v2：持续压制指定假人的高亮字段

.DESCRIPTION
    轮询多个假人的 m_highlightTeamBits，检测到被扫描后进入「压制模式」：
    每轮都把 victim 的 TeamBits/+0x204 写回 0，持续 HoldSec 秒。

    这样观察者有时间对比：
      victim 的轮廓是否消失
      其他假人的轮廓是否保持

    若 victim 消失、其他保持 → 这两个字段是渲染开关
    若 victim 轮廓仍在         → RUI 驱动，字段只是副作用
#>
param(
    [int]$PollMs = 40,
    [int]$TimeoutSec = 60,
    [int]$HoldSec = 6,
    [string]$BeforeJson = 'C:\ProgramData\ab_before.json'
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'lib\drv.ps1')

$targets = Get-Content $BeforeJson -Raw -Encoding UTF8 | ConvertFrom-Json
$insts = @()
foreach ($t in $targets) { $insts += [Convert]::ToUInt64($t.Inst, 16) }
$victim = $insts[0]

Write-Host ("victim (will be suppressed) = 0x{0:X}" -f $victim) -ForegroundColor Magenta
Write-Host ("others = " + (($insts[1..($insts.Count-1)] | ForEach-Object { '0x{0:X}' -f $_ }) -join ', '))
Write-Host ""
Write-Host "===== WAITING FOR SCAN - PRESS Q NOW =====" -ForegroundColor Yellow
Write-Host ""

function Read-Bits {
    param($OpList)
    $r = Drv-ReadBatch $OpList
    $v = @()
    for ($k = 0; $k -lt $OpList.Count; $k++) {
        if ($r.Count -gt $k -and $null -ne $r[$k]) { $v += [BitConverter]::ToUInt32($r[$k], 0) } else { $v += 0 }
    }
    return ,$v
}

$sw = [Diagnostics.Stopwatch]::StartNew()
$detected = $false
$frame = 0
$opsPoll = @()
foreach ($inst in $insts) { $opsPoll += @{ Addr = $inst + 0x1E4; Len = 4 } }

# ---------- 阶段 1：等待扫描 ----------
while ($sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
    $vals = Read-Bits $opsPoll
    $frame++
    $hit = -1
    for ($k = 0; $k -lt $vals.Count; $k++) { if ($vals[$k] -ne 0) { $hit = $k; break } }
    if ($hit -ge 0) {
        $detected = $true
        Write-Host ("SCAN DETECTED  frame {0}  {1:N1}s  bits = {2}" -f $frame, $sw.Elapsed.TotalSeconds, (($vals | ForEach-Object { '0x{0:X}' -f $_ }) -join ',')) -ForegroundColor Green
        break
    }
    if (($frame % 50) -eq 0) {
        Write-Host ("  poll {0}  {1:N1}s  bits: {2}" -f $frame, $sw.Elapsed.TotalSeconds, (($vals | ForEach-Object { '0x{0:X}' -f $_ }) -join ',')) -ForegroundColor DarkGray
    }
    Start-Sleep -Milliseconds $PollMs
}

if (-not $detected) {
    Write-Host ("no scan detected in {0}s" -f $TimeoutSec) -ForegroundColor Red
    return
}

# ---------- 阶段 2：压制 victim ----------
Write-Host ""
Write-Host ("===== SUPPRESSING 0x{0:X} FOR {1}s - LOOK AT THE SCREEN =====" -f $victim, $HoldSec) -ForegroundColor Magenta
Write-Host ""

$sw2 = [Diagnostics.Stopwatch]::StartNew()
$holdFrames = 0
while ($sw2.Elapsed.TotalSeconds -lt $HoldSec) {
    # 压住 victim
    [void](Drv-WriteBatch @(
        @{ Addr = $victim + 0x1E4; Bytes = [BitConverter]::GetBytes([uint32]0) },
        @{ Addr = $victim + 0x204; Bytes = [BitConverter]::GetBytes([uint32]0) }
    ))
    $holdFrames++

    $vals = Read-Bits $opsPoll
    if (($holdFrames % 20) -eq 0) {
        Write-Host ("  hold {0,3}  {1:N1}s  bits: {2}   victim={3}  others={4}" -f `
            $holdFrames, $sw2.Elapsed.TotalSeconds, `
            (($vals | ForEach-Object { '0x{0:X}' -f $_ }) -join ','), `
            $(if ($vals[0] -eq 0) { 'SUPPRESSED' } else { 'reverted!' }), `
            $(if (($vals[1..($vals.Count-1)] | Where-Object { $_ -ne 0 }).Count -gt 0) { 'ACTIVE' } else { 'expired' })) -ForegroundColor Cyan
    }
    Start-Sleep -Milliseconds $PollMs
}

$sw2.Stop()
Write-Host ""
Write-Host ("suppress done, {0} writes issued" -f $holdFrames) -ForegroundColor Green
Write-Host ""
Write-Host "=== QUESTION ===" -ForegroundColor Yellow
Write-Host "during suppression, did the victim's outline disappear while others remained?"
Write-Host "  YES -> the two fields ARE the render switch"
Write-Host "  NO  -> RUI drives the outline, fields are just a side effect"
