<#
.SYNOPSIS
    找出随 ADS（开镜/腰射）来回翻转的内存字段

.DESCRIPTION
    连续采集同一块内存若干帧，对每个 4 字节对齐偏移统计：
      · 出现过几种不同取值
      · 相邻帧之间翻转了多少次
    真正的 ADS 状态标志满足：恰好 2 种取值 + 采集期间翻转多次。

    性能
      帧数据先转成 uint32[] 再比对，避免逐元素 BitConverter 调用。
      0x3000 字节 × 64 帧 的分析约 2~4 秒。

.PARAMETER Inst
    目标实例，默认本地玩家

.PARAMETER Size
    采集字节数，默认 0x3000

.PARAMETER Frames
    帧数，默认 64

.PARAMETER IntervalMs
    帧间隔，默认 120ms

.PARAMETER MinFlip
    最少翻转次数，默认 4

.EXAMPLE
    .\ads-flag.ps1
    .\ads-flag.ps1 -Size 0x8000 -Frames 80 -MinFlip 6
#>
param(
    [string]$Inst = '',
    [int]$Size = 0x3000,
    [int]$Frames = 64,
    [int]$IntervalMs = 120,
    [int]$MinFlip = 4
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')

if (-not $Inst) {
    Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
    Send-Req "findlocal`r`n" | Out-Null
    Start-Sleep -Seconds 5
    $l = Get-Content 'C:\ProgramData\sc_findlocal.txt' -Encoding UTF8 -ErrorAction SilentlyContinue |
         Where-Object { $_ -match '^idx=' } | Select-Object -First 1
    if ($l -match 'inst=0x([0-9A-F]+)') { $Inst = $Matches[1] }
    else { Write-Host "找不到本地玩家（未进对局？）" -ForegroundColor Red; return }
}
$inst64 = [Convert]::ToUInt64(($Inst -replace '^0[xX]', ''), 16)

Write-Host ("目标 0x{0:X}   采集 0x{1:X} 字节 x {2} 帧 x {3}ms（约 {4:N1}s）" -f `
    $inst64, $Size, $Frames, $IntervalMs, ($Frames * $IntervalMs / 1000)) -ForegroundColor Cyan
Write-Host ""
Write-Host "==========================================================" -ForegroundColor Yellow
Write-Host "  采集期间请【反复开镜 / 关镜】，每次保持约 1 秒" -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Yellow

# ---------- 采集 ----------
$frames = New-Object System.Collections.ArrayList
for ($i = 0; $i -lt $Frames; $i++) {
    $r = Drv-ReadBatch @(@{ Addr = $inst64; Len = $Size })
    if ($r -is [byte[]] -and $r.Length -ge $Size) {
        [void]$frames.Add([byte[]]$r)
    } elseif ($r -and $r.Count -gt 0 -and $null -ne $r[0] -and $r[0].Length -ge $Size) {
        [void]$frames.Add([byte[]]$r[0])
    }
    if (($i % 16) -eq 0) { Write-Host ("  帧 {0}/{1}" -f $i, $Frames) -ForegroundColor DarkGray }
    Start-Sleep -Milliseconds $IntervalMs
}

$n = $frames.Count
Write-Host ("采集完成：有效帧 {0}" -f $n) -ForegroundColor Green
if ($n -lt 12) { Write-Host "有效帧太少" -ForegroundColor Red; return }

# ---------- 转 uint32[] ----------
$nOff = [int]($Size / 4)
$u = New-Object 'object[]' $n
for ($k = 0; $k -lt $n; $k++) {
    $a = New-Object 'uint32[]' $nOff
    [System.Buffer]::BlockCopy([byte[]]$frames[$k], 0, $a, 0, $Size)
    $u[$k] = $a
}
Write-Host "已转换为 uint32 数组，开始分析..." -ForegroundColor DarkGray

# ---------- 统计 ----------
$results = New-Object System.Collections.ArrayList
$u0 = $u[0]
for ($o = 0; $o -lt $nOff; $o++) {
    $v0 = $u0[$o]
    $v1 = [uint32]0
    $haveSecond = $false
    $thirdOrMore = $false
    $flip = 0
    $prev = $v0
    for ($k = 1; $k -lt $n; $k++) {
        $v = $u[$k][$o]
        if ($v -eq $prev) { continue }
        $flip++
        $prev = $v
        if ($v -eq $v0) { continue }
        if (-not $haveSecond) { $v1 = $v; $haveSecond = $true; continue }
        if ($v -ne $v1) { $thirdOrMore = $true; break }
    }
    if ($thirdOrMore -or -not $haveSecond) { continue }
    if ($flip -lt $MinFlip) { continue }
    [void]$results.Add([PSCustomObject]@{ Off = $o * 4; Flips = $flip; A = $v0; B = $v1 })
}

Write-Host ""
Write-Host ("=== 候选：{0} 个（恰好 2 种取值，翻转 >= {1} 次）===" -f $results.Count, $MinFlip) -ForegroundColor Cyan
if ($results.Count -eq 0) {
    Write-Host "没找到。尝试 -Size 0x8000，或在采集时开镜保持更久" -ForegroundColor Yellow
    return
}

$sorted = $results | Sort-Object -Property Flips -Descending
$sorted | Select-Object -First 40 | ForEach-Object {
    $ia = [int]$_.A; $ib = [int]$_.B
    $fa = [BitConverter]::ToSingle([BitConverter]::GetBytes($ia), 0)
    $fb = [BitConverter]::ToSingle([BitConverter]::GetBytes($ib), 0)
    Write-Host ("  +0x{0:X4}  翻转 {1,3} 次   0x{2:X8} <-> 0x{3:X8}   [{4:N2} <-> {5:N2}]" -f `
        $_.Off, $_.Flips, $_.A, $_.B, $fa, $fb)
}

$sorted | ForEach-Object { "+0x{0:X4} flips={1} 0x{2:X8} 0x{3:X8}" -f $_.Off, $_.Flips, $_.A, $_.B } |
    Set-Content 'C:\ProgramData\ads_flags.txt' -Encoding UTF8
Write-Host ""
Write-Host ("完整结果: C:\ProgramData\ads_flags.txt（{0} 项）" -f $results.Count) -ForegroundColor Green
