<#
.SYNOPSIS
    连续快照差分：捕捉扫描技能触发瞬间的实体内存变化

.DESCRIPTION
    用 rdm 原语高频读取实体的内存区域，连续采集成帧，
    然后对比帧与帧之间哪些字段发生了变化。

    用途：
      在靶场对假人按 Q（扫描技能），捕捉扫描瞬间实体上新增/改变的字段，
      从而定位扫描轮廓与 RUI 的挂载点。

    相比「A/B 两次 dump」的优势：
      不需要精确卡在扫描生效的 3 秒窗口内
      按 Q 的时刻落在采集区间内就行，之后回放帧数据找出变化点

.PARAMETER Inst
    目标实体实例地址（十六进制）

.PARAMETER Size
    每次读取的字节数，默认 0x2000

.PARAMETER Count
    采集帧数，默认 80

.PARAMETER IntervalMs
    帧间隔毫秒，默认 100

.PARAMETER DumpFrames
    是否把每帧存到 scdump\scan_frames\ 便于事后分析

.EXAMPLE
    .\scan-capture.ps1 -Inst 0x290F5300
#>
param(
    [Parameter(Mandatory = $true)][string]$Inst,
    [int]$Size = 0x2000,
    [int]$Count = 80,
    [int]$IntervalMs = 100,
    [switch]$DumpFrames
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'lib\drv.ps1')

$inst64 = [Convert]::ToUInt64(($Inst -replace '^0[xX]',''), 16)
$frameDir = 'C:\ProgramData\scdump\scan_frames'
if ($DumpFrames) {
    if (-not (Test-Path $frameDir)) { New-Item -ItemType Directory -Path $frameDir -Force | Out-Null }
    Get-ChildItem $frameDir -Filter *.bin -EA SilentlyContinue | Remove-Item -Force -EA SilentlyContinue
}

Write-Host "===== 连续快照差分 =====" -ForegroundColor Cyan
Write-Host ("目标: 0x{0:X}   区域: 0x{1:X} 字节   帧数: {2}   间隔: {3}ms" -f $inst64, $Size, $Count, $IntervalMs)
Write-Host ("总时长约 {0:N1} 秒" -f ($Count * $IntervalMs / 1000.0))
Write-Host ""
Write-Host ">>> 现在开始采集，请在采集期间对目标按 Q <<<" -ForegroundColor Yellow
Write-Host ""

$frames = New-Object System.Collections.ArrayList
$sw = [Diagnostics.Stopwatch]::StartNew()

for ($i = 0; $i -lt $Count; $i++) {
    $r = Drv-ReadBatch @(@{ Addr = $inst64; Len = $Size })
    if ($r.Count -gt 0 -and $null -ne $r[0]) {
        [void]$frames.Add($r[0])
        if ($DumpFrames) {
            [System.IO.File]::WriteAllBytes((Join-Path $frameDir ("frame_{0:D3}.bin" -f $i)), $r[0])
        }
    } else {
        [void]$frames.Add($null)
    }
    if (($i % 10) -eq 0) {
        Write-Host ("  帧 {0}/{1}  {2:N1}s" -f $i, $Count, $sw.Elapsed.TotalSeconds) -ForegroundColor DarkGray
    }
    Start-Sleep -Milliseconds $IntervalMs
}

$sw.Stop()
Write-Host ("采集完成，{0:N1} 秒，有效帧 {1}" -f $sw.Elapsed.TotalSeconds, (@($frames | Where-Object { $_ }).Count)) -ForegroundColor Green
Write-Host ""

# ---------- 找出第一帧与其他帧的差异，并按「首次出现变化的帧号」归类 ----------
$valid = @()
for ($i = 0; $i -lt $frames.Count; $i++) { if ($frames[$i]) { $valid += $i } }
if ($valid.Count -lt 2) { Write-Host "有效帧太少，无法差分" -ForegroundColor Red; return }

$baseIdx = $valid[0]
$base = $frames[$baseIdx]
$size = $base.Length

# 记录每个偏移首次出现变化的帧
$firstChange = @{}

for ($vi = 1; $vi -lt $valid.Count; $vi++) {
    $fi = $valid[$vi]
    $cur = $frames[$fi]
    if (-not $cur) { continue }
    $n = [Math]::Min($size, $cur.Length)
    for ($off = 0; $off -lt $n - 4; $off += 4) {
        $a = [BitConverter]::ToUInt32($base, $off)
        $b = [BitConverter]::ToUInt32($cur, $off)
        if ($a -ne $b) {
            if (-not $firstChange.ContainsKey($off)) {
                $firstChange[$off] = [PSCustomObject]@{ Frame = $fi; From = $a; To = $b }
            }
        }
    }
}

Write-Host ("变化字段数: {0}" -f $firstChange.Count) -ForegroundColor Yellow
Write-Host ""

if ($firstChange.Count -eq 0) {
    Write-Host "  没有检测到任何变化" -ForegroundColor DarkYellow
    Write-Host "  可能原因：扫描没有触发 / 扫描不影响该实体 / 采集窗口没覆盖到" -ForegroundColor DarkGray
    return
}

Write-Host "  偏移        首次变化帧  变化前      变化后      可能含义" -ForegroundColor Gray
Write-Host "  $('-' * 78)" -ForegroundColor Gray

foreach ($off in ($firstChange.Keys | Sort-Object)) {
    $c = $firstChange[$off]
    $fa = [BitConverter]::ToSingle($base, $off)
    $curFrame = $frames[$c.Frame]
    $fb = [BitConverter]::ToSingle($curFrame, $off)

    $hint = ''
    switch ($off) {
        0x18C { $hint = 'm_shieldHealth' }
        0x190 { $hint = 'm_shieldHealthMax' }
        0x2A0 { $hint = 'm_highlightGenericContexts' }
        0x2A8 { $hint = 'm_highlightFocused' }
        0x2AC { $hint = 'm_highlightFadeDuration' }
        0x2B4 { $hint = 'm_highlightFadeParity' }
        0x330 { $hint = 'm_iHealth' }
        0x340 { $hint = 'm_iTeamNum' }
        0x470 { $hint = 'm_iMaxHealth' }
    }
    if (-not $hint -and $c.From -gt 0x10000 -and $c.To -gt 0x10000 -and $c.To -lt 0x7FFFFFFFFFFF) { $hint = '★ 疑似指针（新分配对象）' }

    Write-Host ("  +0x{0:X4}   帧 {1,-4}    0x{2:X8}  0x{3:X8}  {4}" -f $off, $c.Frame, $c.From, $c.To, $hint)
}

# 保存结果
$outFile = 'C:\ProgramData\scdump\scan_diff.txt'
$lines = @()
$lines += ("目标 0x{0:X}  区域 0x{1:X}  帧数 {2}" -f $inst64, $Size, $Count)
$lines += ("变化字段数: {0}" -f $firstChange.Count)
foreach ($off in ($firstChange.Keys | Sort-Object)) {
    $c = $firstChange[$off]
    $lines += ("+0x{0:X4}  帧{1}  0x{2:X8} -> 0x{3:X8}" -f $off, $c.Frame, $c.From, $c.To)
}
$lines | Set-Content -Path $outFile -Encoding UTF8
Write-Host ""
Write-Host ("完整结果: {0}" -f $outFile) -ForegroundColor Green
