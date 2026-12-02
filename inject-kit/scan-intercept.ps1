<#
.SYNOPSIS
    扫描拦截实验：在扫描生效的瞬间清掉指定假人的高亮字段

.DESCRIPTION
    轮询多个假人的 m_highlightTeamBits(0x1E4)，
    一旦检测到被扫描（变成 0x2000），立即把【第一个】假人的字段清回 0。

    观察点：
      若该假人轮廓消失、其他假人仍在 → 字段是渲染开关
      若该假人轮廓仍在            → 是 RUI 驱动，字段只是副作用
#>
param(
    [int]$PollMs = 50,
    [int]$TimeoutSec = 60,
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

Write-Host ("targets: " + (($insts | ForEach-Object { '0x{0:X}' -f $_ }) -join ', '))
Write-Host "===== WAITING FOR SCAN - PRESS Q NOW =====" -ForegroundColor Yellow
Write-Host ""

$sw = [Diagnostics.Stopwatch]::StartNew()
$detected = $false
$detectFrame = -1
$frame = 0

while ($sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
    $ops = @()
    foreach ($inst in $insts) { $ops += @{ Addr = $inst + 0x1E4; Len = 4 } }
    $r = Drv-ReadBatch $ops
    $frame++

    $vals = @()
    for ($k = 0; $k -lt $insts.Count; $k++) {
        if ($r.Count -gt $k -and $null -ne $r[$k]) { $vals += [BitConverter]::ToUInt32($r[$k], 0) } else { $vals += 0 }
    }

    $hitIdx = -1
    for ($k = 0; $k -lt $vals.Count; $k++) {
        if ($vals[$k] -ne 0) { $hitIdx = $k; break }
    }

    if ($hitIdx -ge 0) {
        $detected = $true
        $detectFrame = $frame
        Write-Host ("SCAN DETECTED at frame {0} ({1:N1}s): dummy {2} TeamBits=0x{3:X}" -f $frame, $sw.Elapsed.TotalSeconds, ($hitIdx + 1), $vals[$hitIdx]) -ForegroundColor Green
        Write-Host ("  all TeamBits: " + (($vals | ForEach-Object { '0x{0:X}' -f $_ }) -join ', '))

        # 立即清掉第一个假人的字段
        $victim = $insts[0]
        $ops2 = @(
            @{ Addr = $victim + 0x1E4; Bytes = [BitConverter]::GetBytes([uint32]0) },
            @{ Addr = $victim + 0x204; Bytes = [BitConverter]::GetBytes([uint32]0) }
        )
        [void](Drv-WriteBatch $ops2)
        Write-Host ("  CLEARED dummy 1 (0x{0:X}) TeamBits -> 0" -f $victim) -ForegroundColor Magenta

        # 回读确认
        Start-Sleep -Milliseconds 150
        $chk = Drv-ReadBatch @(@{ Addr = $victim + 0x1E4; Len = 4 })
        if ($chk.Count -gt 0 -and $null -ne $chk[0]) {
            $tv = [BitConverter]::ToUInt32($chk[0], 0)
            Write-Host ("  verify: dummy1 TeamBits = 0x{0:X}  {1}" -f $tv, $(if ($tv -eq 0) { 'OK cleared' } else { 'reverted by engine' })) -ForegroundColor Magenta
        }

        # 再看其他假人还在不在
        $ops3 = @()
        foreach ($inst in $insts) { $ops3 += @{ Addr = $inst + 0x1E4; Len = 4 } }
        $r3 = Drv-ReadBatch $ops3
        $vals3 = @()
        for ($k = 0; $k -lt $insts.Count; $k++) {
            if ($r3.Count -gt $k -and $null -ne $r3[$k]) { $vals3 += [BitConverter]::ToUInt32($r3[$k], 0) } else { $vals3 += 0 }
        }
        Write-Host ("  after clear, all TeamBits: " + (($vals3 | ForEach-Object { '0x{0:X}' -f $_ }) -join ', ')) -ForegroundColor Cyan
        break
    }

    if (($frame % 40) -eq 0) {
        Write-Host ("  poll {0}  {1:N1}s  TeamBits: {2}" -f $frame, $sw.Elapsed.TotalSeconds, (($vals | ForEach-Object { '0x{0:X}' -f $_ }) -join ',')) -ForegroundColor DarkGray
    }
    Start-Sleep -Milliseconds $PollMs
}

$sw.Stop()
if (-not $detected) {
    Write-Host ("no scan detected in {0}s" -f $TimeoutSec) -ForegroundColor Red
} else {
    Write-Host ""
    Write-Host "=== LOOK AT THE SCREEN NOW ===" -ForegroundColor Yellow
    Write-Host "dummy 1 (closest, left) outline gone? others still there?"
}
