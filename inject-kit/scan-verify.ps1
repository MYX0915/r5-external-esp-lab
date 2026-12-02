<#
.SYNOPSIS
    扫描时玩家内存的重复验证采集

.DESCRIPTION
    针对 reconScan 期间玩家实体的变化做重复采集，
    重点观察 +0x35C8 是否每次都出现新指针，
    以及高亮字段（0x1D4/0x1E4/0x2A0/0x2A8/0x2AC）的变化规律。
#>
param(
    [int]$Count = 150,
    [int]$IntervalMs = 80,
    [int]$Size = 0x4000
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')

$log = 'C:\ProgramData\kmaplog.txt'

Write-Host "===== CAPTURE START - PRESS Q NOW =====" -ForegroundColor Yellow
Write-Host ""

Send-Req "findlocal`r`n" | Out-Null
Start-Sleep -Seconds 4
$fl = Get-Content 'C:\ProgramData\sc_findlocal.txt' -Encoding UTF8 -EA SilentlyContinue |
      Where-Object { $_ -match '^idx=' } | Select-Object -First 1
if ($fl -match 'inst=0x([0-9A-F]+)') {
    $inst = [Convert]::ToUInt64($Matches[1], 16)
} else {
    Write-Host "local player not found" -ForegroundColor Red
    return
}
Write-Host ("player inst = 0x{0:X}" -f $inst) -ForegroundColor Cyan

$frames = New-Object System.Collections.ArrayList
for ($i = 0; $i -lt $Count; $i++) {
    $r = Drv-ReadBatch @(@{ Addr = $inst; Len = $Size })
    if ($r.Count -gt 0 -and $null -ne $r[0] -and $r[0].Length -ge $Size) {
        [void]$frames.Add($r[0])
    } else {
        [void]$frames.Add($null)
    }
    if (($i % 30) -eq 0) { Write-Host ("  frame {0}/{1}" -f $i, $Count) -ForegroundColor DarkGray }
    Start-Sleep -Milliseconds $IntervalMs
}

$valid = @($frames | Where-Object { $_ })
Write-Host ("capture done, valid frames = {0}" -f $valid.Count) -ForegroundColor Green
Write-Host ""

if ($valid.Count -lt 5) { Write-Host "too few frames" -ForegroundColor Red; return }

$base = $valid[0]
$firstChange = @{}
for ($vi = 1; $vi -lt $valid.Count; $vi++) {
    $cur = $valid[$vi]
    for ($off = 0; $off -lt ($Size - 4); $off += 4) {
        $a = [BitConverter]::ToUInt32($base, $off)
        $b = [BitConverter]::ToUInt32($cur, $off)
        if ($a -ne $b -and -not $firstChange.ContainsKey($off)) {
            $firstChange[$off] = [PSCustomObject]@{ F = $vi; A = $a; B = $b }
        }
    }
}

Write-Host "=== key offsets ===" -ForegroundColor Yellow
foreach ($key in @(0x35C8, 0x02A0, 0x02A8, 0x02AC, 0x01D4, 0x01E4, 0x01DC, 0x0204)) {
    if ($firstChange.ContainsKey($key)) {
        $c = $firstChange[$key]
        $fa = [BitConverter]::ToSingle($base, $key)
        $fb = [BitConverter]::ToSingle($valid[$c.F], $key)
        Write-Host ("  +0x{0:X4}  frame {1,-4}  0x{2:X8} -> 0x{3:X8}   (float {4:N2} -> {5:N2})" -f `
            $key, $c.F, $c.A, $c.B, $fa, $fb) -ForegroundColor Green
    } else {
        Write-Host ("  +0x{0:X4}  no change" -f $key) -ForegroundColor DarkGray
    }
}

Write-Host ""
Write-Host "=== new pointers (0 -> big) ===" -ForegroundColor Yellow
$n = 0
foreach ($off in ($firstChange.Keys | Sort-Object)) {
    $c = $firstChange[$off]
    if ($c.A -lt 0x100000 -and $c.B -gt 0x1000000 -and $c.B -lt 0x7FFFFFFFFFFF) {
        Write-Host ("  +0x{0:X4}  frame {1,-4}  0x{2:X8} -> 0x{3:X8}" -f $off, $c.F, $c.A, $c.B) -ForegroundColor Green
        $n++
    }
}
if ($n -eq 0) { Write-Host "  none" -ForegroundColor DarkGray }

Write-Host ""
Write-Host ("total changed offsets = {0}" -f $firstChange.Count) -ForegroundColor DarkGray

# 保存
$out = 'C:\ProgramData\scdump\scan_player_diff.txt'
$lines = @("player 0x{0:X}  frames {1}  changed {2}" -f $inst, $valid.Count, $firstChange.Count)
foreach ($off in ($firstChange.Keys | Sort-Object)) {
    $c = $firstChange[$off]
    $lines += ("+0x{0:X4}  frame {1}  0x{2:X8} -> 0x{3:X8}" -f $off, $c.F, $c.A, $c.B)
}
$lines | Set-Content -Path $out -Encoding UTF8
Write-Host ("saved: {0}" -f $out) -ForegroundColor Green
