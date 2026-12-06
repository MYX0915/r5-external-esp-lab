<#
.SYNOPSIS
    ADS 状态差分：捕捉开镜瞬间本地玩家/目标的字段变化

.DESCRIPTION
    连续采集本地玩家（和指定目标实体）的内存，用户在采集期间反复开关镜。
    采集结束后按「首次变化帧」归类，找出与 ADS 同步翻转的字段。

    用途：定位威胁镜（Digital Threat）高亮的真正开关位置。

.PARAMETER Inst
    要采集的实体实例（默认本地玩家）。也可传 -Target 指定额外目标。

.PARAMETER Size
    采集字节数，默认 0x3000

.PARAMETER Count
    帧数，默认 200

.PARAMETER IntervalMs
    帧间隔，默认 60ms

.EXAMPLE
    .\ads-diff.ps1
    .\ads-diff.ps1 -Target 0x218DEF5F0
#>
param(
    [string]$Inst = '',
    [string]$Target = '',
    [int]$Size = 0x3000,
    [int]$Count = 200,
    [int]$IntervalMs = 60
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')

# 找本地玩家
if (-not $Inst) {
    Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
    Send-Req "findlocal`r`n" | Out-Null
    Start-Sleep -Seconds 5
    $fl = Get-Content 'C:\ProgramData\sc_findlocal.txt' -Encoding UTF8 -ErrorAction SilentlyContinue |
          Where-Object { $_ -match '^idx=' } | Select-Object -First 1
    if ($fl -match 'inst=0x([0-9A-F]+)') { $Inst = $Matches[1] } else { Write-Host "找不到本地玩家" -ForegroundColor Red; return }
}
$inst64 = [Convert]::ToUInt64(($Inst -replace '^0[xX]', ''), 16)
$tgt64 = [uint64]0
if ($Target) { $tgt64 = [Convert]::ToUInt64(($Target -replace '^0[xX]', ''), 16) }

Write-Host ("采集目标 0x{0:X}  {1} 字节  {2} 帧 x {3}ms" -f $inst64, $Size, $Count, $IntervalMs) -ForegroundColor Cyan
if ($tgt64 -ne 0) { Write-Host ("附带目标 0x{0:X}" -f $tgt64) -ForegroundColor Cyan }
Write-Host ""
Write-Host "===== 采集开始：请反复【开镜 / 关镜】，每次保持 1~2 秒 =====" -ForegroundColor Yellow
Write-Host ""

$frames = New-Object System.Collections.ArrayList
$tframes = New-Object System.Collections.ArrayList
$sw = [Diagnostics.Stopwatch]::StartNew()
for ($i = 0; $i -lt $Count; $i++) {
    $r = Drv-ReadBatch @(@{ Addr = $inst64; Len = $Size })
    $b = if ($r -is [byte[]]) { $r } elseif ($r -and $r.Count -gt 0) { $r[0] } else { $null }
    [void]$frames.Add($b)

    if ($tgt64 -ne 0) {
        $rt = Drv-ReadBatch @(@{ Addr = $tgt64; Len = 0x800 })
        $bt = if ($rt -is [byte[]]) { $rt } elseif ($rt -and $rt.Count -gt 0) { $rt[0] } else { $null }
        [void]$tframes.Add($bt)
    }

    if (($i % 40) -eq 0) { Write-Host ("  帧 {0}/{1}  {2:N1}s" -f $i, $Count, $sw.Elapsed.TotalSeconds) -ForegroundColor DarkGray }
    Start-Sleep -Milliseconds $IntervalMs
}
$sw.Stop()
Write-Host ("采集完成 {0:N1} 秒" -f $sw.Elapsed.TotalSeconds) -ForegroundColor Green
Write-Host ""

$valid = @($frames | Where-Object { $_ })
if ($valid.Count -lt 10) { Write-Host "有效帧太少" -ForegroundColor Red; return }

$base = $valid[0]
$firstChange = @{}
for ($vi = 1; $vi -lt $valid.Count; $vi++) {
    $cur = $valid[$vi]
    for ($off = 0; $off -lt ($Size - 8); $off += 4) {
        $a = [BitConverter]::ToUInt32($base, $off)
        $c = [BitConverter]::ToUInt32($cur, $off)
        if ($a -ne $c -and -not $firstChange.ContainsKey($off)) {
            $firstChange[$off] = [PSCustomObject]@{ Frame = $vi; From = $a; To = $c }
        }
    }
}

Write-Host ("本地玩家变化字段: {0}" -f $firstChange.Count) -ForegroundColor Yellow
Write-Host ""
Write-Host "=== 变化字段（按偏移排序，只列前 60）===" -ForegroundColor Gray
$n = 0
foreach ($off in ($firstChange.Keys | Sort-Object)) {
    $v = $firstChange[$off]
    $fa = [BitConverter]::ToSingle($base, $off)
    $fb = [BitConverter]::ToSingle($valid[$v.Frame], $off)
    Write-Host ("  +0x{0:X4}  帧{1,-4}  0x{2:X8} -> 0x{3:X8}   [{4:N2} -> {5:N2}]" -f $off, $v.Frame, $v.From, $v.To, $fa, $fb) -ForegroundColor Gray
    $n++
    if ($n -ge 60) { Write-Host ("  ...（共 {0} 处，完整结果见文件）" -f $firstChange.Count) -ForegroundColor DarkGray; break }
}

$out = 'C:\ProgramData\ads_diff.txt'
$lines = @("local 0x{0:X}  size 0x{1:X}  frames {2}  changed {3}" -f $inst64, $Size, $valid.Count, $firstChange.Count)
foreach ($off in ($firstChange.Keys | Sort-Object)) {
    $v = $firstChange[$off]
    $lines += ("+0x{0:X4}  frame {1}  0x{2:X8} -> 0x{3:X8}" -f $off, $v.Frame, $v.From, $v.To)
}
$lines | Set-Content -Path $out -Encoding UTF8
Write-Host ""
Write-Host ("完整结果: {0}" -f $out) -ForegroundColor Green
