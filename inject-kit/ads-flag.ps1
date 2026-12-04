<#
.SYNOPSIS
    找出随 ADS（开镜/腰射）来回翻转的内存字段

.DESCRIPTION
    思路
      连续采集同一块内存若干帧，然后对每个 4 字节对齐的偏移统计：
        · 出现过几种不同值
        · 在相邻帧之间翻转了多少次
      一个真正的 ADS 状态标志应该满足：
        恰好 2 种取值，并且在采集期间翻转多次
      这样能把几千个每秒都在变的字段筛到只剩几十个候选。

    相比全量差分的好处
      不依赖「首帧作为基准」，连续变化的字段（坐标、动画）不会淹没结果
      翻转次数排序后，最像开关的字段排最前面

.PARAMETER Size
    采集字节数，默认 0x3000（覆盖武器、缩放、状态区）

.PARAMETER Frames
    帧数，默认 60

.PARAMETER IntervalMs
    帧间隔，默认 120ms

.PARAMETER MinFlip
    最少翻转次数，默认 4

.PARAMETER Inst
    目标实例，默认本地玩家

.EXAMPLE
    .\ads-flag.ps1
    .\ads-flag.ps1 -Size 0x4000 -Frames 80
#>
param(
    [string]$Inst = '',
    [int]$Size = 0x3000,
    [int]$Frames = 60,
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
    if ($l -match 'inst=0x([0-9A-F]+)') { $Inst = $Matches[1] } else { Write-Host "找不到本地玩家" -ForegroundColor Red; return }
}
$inst64 = [Convert]::ToUInt64(($Inst -replace '^0[xX]', ''), 16)

Write-Host ("目标 0x{0:X}   采集 {1} 字节 x {2} 帧 x {3}ms" -f $inst64, $Size, $Frames, $IntervalMs) -ForegroundColor Cyan
Write-Host ""
Write-Host "==========================================================" -ForegroundColor Yellow
Write-Host "  采集期间请【反复开镜 / 关镜】，每次保持约 1 秒" -ForegroundColor Yellow
Write-Host "  共约 {0:N0} 秒" -ForegroundColor Yellow -f ($Frames * $IntervalMs / 1000)
Write-Host "==========================================================" -ForegroundColor Yellow

$vals = New-Object 'System.Collections.Generic.List[object]'
$sw = [Diagnostics.Stopwatch]::StartNew()
for ($i = 0; $i -lt $Frames; $i++) {
    $r = Drv-ReadBatch @(@{ Addr = $inst64; Len = $Size })
    $b = if ($r -is [byte[]]) { $r } elseif ($r -and $null -ne $r[0] -and $r[0].Length -ge $Size) { $r[0] } else { $null }
    if ($null -ne $b) { [void]$vals.Add($b) }
    if (($i % 15) -eq 0) { Write-Host ("  帧 {0}/{1}" -f $i, $Frames) -ForegroundColor DarkGray }
    Start-Sleep -Milliseconds $IntervalMs
}
$sw.Stop()

$n = $vals.Count
Write-Host ("采集完成：有效帧 {0}，耗时 {1:N1}s" -f $n, $sw.Elapsed.TotalSeconds) -ForegroundColor Green
if ($n -lt 10) { Write-Host "有效帧太少" -ForegroundColor Red; return }

# ---------- 统计每个偏移的取值集合与翻转次数 ----------
$results = New-Object System.Collections.ArrayList
$nOff = [int]($Size / 4)

for ($o = 0; $o -lt $nOff; $o++) {
    $b0 = $vals[0]
    $first = [BitConverter]::ToUInt32($b0, $o * 4)
    $set = New-Object 'System.Collections.Generic.HashSet[uint32]'
    [void]$set.Add($first)
    $flip = 0
    $prev = $first
    $tooMany = $false
    for ($k = 1; $k -lt $n; $k++) {
        $v = [BitConverter]::ToUInt32($vals[$k], $o * 4)
        if ($v -ne $prev) {
            $flip++
            $prev = $v
            if ($set.Count -lt 8) { [void]$set.Add($v) }
            if ($set.Count -ge 8) { $tooMany = $true; break }
        }
    }
    if ($tooMany) { continue }
    if ($set.Count -ne 2) { continue }
    if ($flip -lt $MinFlip) { continue }
    $arr = @($set)
    [void]$results.Add([PSCustomObject]@{ Off = $o * 4; Flips = $flip; A = $arr[0]; B = $arr[1] })
}

Write-Host ""
Write-Host ("=== 候选项（恰好 2 种取值、翻转 >= {0} 次）：{1} 个 ===" -f $MinFlip, $results.Count) -ForegroundColor Cyan
if ($results.Count -eq 0) {
    Write-Host "没有找到。可能这块内存不含 ADS 状态，换 -Size 0x8000 或换个实体试" -ForegroundColor Yellow
    return
}

$results | Sort-Object -Property Flips -Descending | Select-Object -First 40 | ForEach-Object {
    $fa = [BitConverter]::ToSingle([BitConverter]::GetBytes([uint32]$_.A), 0)
    $fb = [BitConverter]::ToSingle([BitConverter]::GetBytes([uint32]$_.B), 0)
    Write-Host ("  +0x{0:X4}  翻转 {1,3} 次   0x{2:X8} <-> 0x{3:X8}   [{4:N2} <-> {5:N2}]" -f `
        $_.Off, $_.Flips, $_.A, $_.B, $fa, $fb)
}

$results | Sort-Object -Property Flips -Descending |
    ForEach-Object { "+0x{0:X4} flips={1} 0x{2:X8} 0x{3:X8}" -f $_.Off, $_.Flips, $_.A, $_.B } |
    Set-Content 'C:\ProgramData\ads_flags.txt' -Encoding UTF8
Write-Host ""
Write-Host ("完整结果: C:\ProgramData\ads_flags.txt（{0} 项）" -f $results.Count) -ForegroundColor Green
