<#
.SYNOPSIS
    阶段③：扫描触发瞬间定位 SQTable 节点

.DESCRIPTION
    1. 轮询目标假人的 m_highlightTeamBits，检测到变化即认为扫描生效
    2. 立刻 xref 搜索字符串对象地址（reconScanRUIs 的 SQString）
    3. 命中后自动 dump 命中点前后内存，便于识别 SQTable 指针

    原理：
      SQTable 的节点结构里，key 字段保存 SQString 指针。
      表创建后，字符串对象就会多出 1~2 处引用。

.PARAMETER WatchInst
    用于检测扫描生效的假人实例（选最近的一个）

.PARAMETER StrObj
    reconScanRUIs 字符串对象基址（chars - 0x10）

.PARAMETER Ranges
    要搜索的区域，格式 "base:size,base:size"

.PARAMETER TimeoutSec
    等待扫描的超时

.PARAMETER Samples
    命中后采样次数
#>
param(
    [Parameter(Mandatory = $true)][string]$WatchInst,
    [Parameter(Mandatory = $true)][string]$StrObj,
    [string]$Ranges = '0x14000000:67108864,0x11000000:67108864,0x18000000:67108864',
    [int]$TimeoutSec = 120,
    [int]$Samples = 2
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')

$inst = [Convert]::ToUInt64(($WatchInst -replace '^0[xX]',''), 16)
$sobj = [Convert]::ToUInt64(($StrObj -replace '^0[xX]',''), 16)
$sobjHex = $sobj.ToString('X')

$rangeList = @()
foreach ($r in $Ranges.Split(',')) {
    $p = $r.Split(':')
    $rangeList += [PSCustomObject]@{ Base = $p[0]; Size = [int64]$p[1] }
}

function Read-Bits32([uint64]$addr) {
    $r = Drv-ReadBatch @(@{ Addr = $addr; Len = 8 })
    if ($r -is [byte[]] -and $r.Length -ge 4) { return [BitConverter]::ToUInt32($r, 0) }
    if (-not ($r -is [byte[]]) -and $r.Count -gt 0 -and $null -ne $r[0] -and $r[0].Length -ge 4) { return [BitConverter]::ToUInt32($r[0], 0) }
    return 0
}

function Invoke-Xref([string]$base, [int64]$size, [string]$valueHex) {
    Remove-Item 'C:\ProgramData\sc_xref.txt' -Force -ErrorAction SilentlyContinue
    Send-Req ("xref {0} {1} 0x{2}`r`n" -f $base, $size, $valueHex) | Out-Null
    for ($i = 0; $i -lt 120; $i++) {
        Start-Sleep -Milliseconds 60
        if (Test-Path 'C:\ProgramData\sc_xref.txt') {
            $t = Get-Content 'C:\ProgramData\sc_xref.txt' -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
            if ($t -match 'hits=') { break }
        }
    }
    $hits = @()
    foreach ($l in (Get-Content 'C:\ProgramData\sc_xref.txt' -Encoding UTF8 -ErrorAction SilentlyContinue)) {
        if ($l -match 'abs 0x([0-9A-F]+)') { $hits += ('0x' + $Matches[1]) }
    }
    return ,$hits
}

Write-Host ("watch inst = 0x{0:X}" -f $inst) -ForegroundColor Cyan
Write-Host ("string obj = 0x{0:X}" -f $sobj) -ForegroundColor Cyan
Write-Host ""

# baseline bits
$baseBits = Read-Bits32 ($inst + 0x1E4)
Write-Host ("baseline TeamBits = 0x{0:X}" -f $baseBits) -ForegroundColor Gray

# baseline xref（表创建前的引用数）
Write-Host ""
Write-Host "=== baseline xref (table not created yet) ===" -ForegroundColor Gray
$baseHitsAll = @()
foreach ($rg in $rangeList) {
    $h = Invoke-Xref $rg.Base $rg.Size $sobjHex
    Write-Host ("  {0}+{1}MB : {2} hits" -f $rg.Base, [int]($rg.Size/1MB), $h.Count) -ForegroundColor DarkGray
    $baseHitsAll += $h
}
Write-Host ("  baseline total = {0}" -f $baseHitsAll.Count) -ForegroundColor Gray

# 等待扫描
Write-Host ""
Write-Host "===== WAITING FOR SCAN - PRESS Q NOW =====" -ForegroundColor Yellow
Write-Host ""

$sw = [Diagnostics.Stopwatch]::StartNew()
$detected = $false
$poll = 0
while ($sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
    $bits = Read-Bits32 ($inst + 0x1E4)
    $poll++
    if ($bits -ne $baseBits) {
        $detected = $true
        Write-Host ("SCAN DETECTED  poll {0}  {1:N1}s  TeamBits=0x{2:X}" -f $poll, $sw.Elapsed.TotalSeconds, $bits) -ForegroundColor Green
        break
    }
    if (($poll % 150) -eq 0) {
        Write-Host ("  poll {0}  {1:N1}s" -f $poll, $sw.Elapsed.TotalSeconds) -ForegroundColor DarkGray
    }
    Start-Sleep -Milliseconds 30
}

if (-not $detected) {
    Write-Host ("no scan detected in {0}s" -f $TimeoutSec) -ForegroundColor Red
    return
}

# 立刻 xref
Write-Host ""
$allNew = @()
for ($s = 1; $s -le $Samples; $s++) {
    foreach ($rg in $rangeList) {
        $h = Invoke-Xref $rg.Base $rg.Size $sobjHex
        $new = @($h | Where-Object { $baseHitsAll -notcontains $_ })
        Write-Host ("  sample {0}  {1}+{2}MB : {3} hits  new={4}" -f $s, $rg.Base, [int]($rg.Size/1MB), $h.Count, $new.Count) -ForegroundColor $(if ($new.Count -gt 0) { 'Green' } else { 'Gray' })
        if ($new.Count -gt 0) {
            Write-Host ("    NEW: {0}" -f ($new -join ', ')) -ForegroundColor Green
            $allNew += $new
        }
    }
}

# dump 新命中的附近内存
if ($allNew.Count -gt 0) {
    Write-Host ""
    Write-Host "=== DUMP around new hits ===" -ForegroundColor Yellow
    foreach ($hs in ($allNew | Select-Object -Unique)) {
        $a = [Convert]::ToUInt64(($hs -replace '^0[xX]',''), 16)
        Write-Host ("`n--- {0} ---" -f $hs) -ForegroundColor Cyan
        $r = Drv-ReadBatch @(@{ Addr = $a - 0x30; Len = 0x80 })
        $b = if ($r -is [byte[]]) { $r } elseif ($r -and $r.Count -gt 0) { $r[0] } else { $null }
        if ($null -eq $b) { Write-Host "  read failed" -ForegroundColor DarkRed; continue }
        for ($i = 0; $i -lt 0x80; $i += 16) {
            $hex = (($b[$i..($i+15)]) | ForEach-Object { '{0:X2}' -f $_ }) -join ' '
            $addr = $a - 0x30 + $i
            $mark = if ($addr -le $a -and $addr + 16 -gt $a) { ' <<<' } else { '' }
            Write-Host ("  0x{0:X}  {1}{2}" -f $addr, $hex, $mark)
        }
    }
} else {
    Write-Host ""
    Write-Host "no new reference found - table may still not be created, or key stored differently" -ForegroundColor DarkYellow
}
