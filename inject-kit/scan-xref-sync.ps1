<#
.SYNOPSIS
    联动式 xref 监视：检测到扫描生效的瞬间才做 xref

.DESCRIPTION
    先轮询目标假人的 m_highlightTeamBits(0x1E4)，
    一旦检测到从 0 变成非零（扫描生效），
    立即对同一实体实例做 xref 扫描并记录命中列表。

    这样能把「扫描生效」和「内存采样」严格对齐，
    排除时序不确定导致的误判。

.PARAMETER Inst
    目标假人实例地址（十六进制）

.PARAMETER Base
    xref 扫描起始（十六进制），默认 0x11000000

.PARAMETER Size
    xref 扫描长度，默认 64MB

.PARAMETER TimeoutSec
    等待扫描的超时秒数，默认 90

.PARAMETER Samples
    检测到之后连续采样的次数，默认 3
#>
param(
    [Parameter(Mandatory = $true)][string]$Inst,
    [string]$Base = '0x11000000',
    [int64]$Size = 67108864,
    [int]$TimeoutSec = 90,
    [int]$Samples = 3
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')

$inst64 = [Convert]::ToUInt64(($Inst -replace '^0[xX]', ''), 16)
$vHex = $inst64.ToString('X')

Write-Host ("target inst = 0x{0:X}" -f $inst64) -ForegroundColor Cyan
Write-Host ("xref range  = {0} + {1} bytes" -f $Base, $Size)
Write-Host ""

# ---------- 基线：扫描未生效时的引用 ----------
Write-Host "=== baseline xref (no scan) ===" -ForegroundColor Gray
Remove-Item 'C:\ProgramData\sc_xref.txt' -Force -ErrorAction SilentlyContinue
Send-Req ("xref {0} {1} 0x{2}`r`n" -f $Base, $Size, $vHex) | Out-Null
for ($i = 0; $i -lt 100; $i++) {
    Start-Sleep -Milliseconds 100
    if (Test-Path 'C:\ProgramData\sc_xref.txt') {
        $t = Get-Content 'C:\ProgramData\sc_xref.txt' -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
        if ($t -match 'hits=') { break }
    }
}
$baseHits = @()
foreach ($l in (Get-Content 'C:\ProgramData\sc_xref.txt' -Encoding UTF8 -ErrorAction SilentlyContinue)) {
    if ($l -match 'abs 0x([0-9A-F]+)') { $baseHits += $Matches[1] }
}
Write-Host ("  baseline hits = {0}  [{1}]" -f $baseHits.Count, ($baseHits -join ', ')) -ForegroundColor Gray
Write-Host ""

# ---------- 等待扫描生效 ----------
Write-Host "===== WAITING FOR SCAN - PRESS Q NOW =====" -ForegroundColor Yellow
Write-Host ""

# 先读基线，检测「相对基线的变化」而不是「从 0 变非零」
$r0 = Drv-ReadBatch @(@{ Addr = $inst64 + 0x1E4; Len = 8 })
$baseBits = 0
if ($r0 -is [byte[]] -and $r0.Length -ge 4) { $baseBits = [BitConverter]::ToUInt32($r0, 0) }
elseif (-not ($r0 -is [byte[]]) -and $r0.Count -gt 0 -and $null -ne $r0[0] -and $r0[0].Length -ge 4) { $baseBits = [BitConverter]::ToUInt32($r0[0], 0) }
Write-Host ("  baseline TeamBits = 0x{0:X}" -f $baseBits) -ForegroundColor Gray

$sw = [Diagnostics.Stopwatch]::StartNew()
$detected = $false
$poll = 0
while ($sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
    $r = Drv-ReadBatch @(@{ Addr = $inst64 + 0x1E4; Len = 8 })
    $poll++
    $bits = 0
    if ($r -is [byte[]] -and $r.Length -ge 4) { $bits = [BitConverter]::ToUInt32($r, 0) }
    elseif (-not ($r -is [byte[]]) -and $r.Count -gt 0 -and $null -ne $r[0] -and $r[0].Length -ge 4) { $bits = [BitConverter]::ToUInt32($r[0], 0) }

    if ($bits -ne $baseBits) {
        $detected = $true
        Write-Host ("SCAN DETECTED  poll {0}  {1:N1}s  TeamBits=0x{2:X}" -f $poll, $sw.Elapsed.TotalSeconds, $bits) -ForegroundColor Green
        break
    }
    if (($poll % 100) -eq 0) {
        Write-Host ("  poll {0}  {1:N1}s  TeamBits=0x{2:X}" -f $poll, $sw.Elapsed.TotalSeconds, $bits) -ForegroundColor DarkGray
    }
    Start-Sleep -Milliseconds 40
}

if (-not $detected) {
    Write-Host ("no scan detected in {0}s" -f $TimeoutSec) -ForegroundColor Red
    return
}

# ---------- 立即 xref ----------
for ($s = 1; $s -le $Samples; $s++) {
    Remove-Item 'C:\ProgramData\sc_xref.txt' -Force -ErrorAction SilentlyContinue
    Send-Req ("xref {0} {1} 0x{2}`r`n" -f $Base, $Size, $vHex) | Out-Null
    $ok = $false
    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Milliseconds 60
        if (Test-Path 'C:\ProgramData\sc_xref.txt') {
            $t = Get-Content 'C:\ProgramData\sc_xref.txt' -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
            if ($t -match 'hits=') { $ok = $true; break }
        }
    }
    if (-not $ok) { Write-Host ("  sample {0}: timeout" -f $s) -ForegroundColor DarkRed; continue }

    $hits = @()
    foreach ($l in (Get-Content 'C:\ProgramData\sc_xref.txt' -Encoding UTF8 -ErrorAction SilentlyContinue)) {
        if ($l -match 'abs 0x([0-9A-F]+)') { $hits += $Matches[1] }
    }
    $new = @($hits | Where-Object { $baseHits -notcontains $_ })
    Write-Host ("  sample {0}: hits={1}  [{2}]" -f $s, $hits.Count, ($hits -join ', ')) -ForegroundColor $(if ($new.Count -gt 0) { 'Green' } else { 'Gray' })
    if ($new.Count -gt 0) {
        Write-Host ("    NEW REFERENCE: {0}" -f ($new -join ', ')) -ForegroundColor Green
    }
}

Write-Host ""
Write-Host "=== done ===" -ForegroundColor Yellow
Write-Host ("baseline: [{0}]" -f ($baseHits -join ', '))
