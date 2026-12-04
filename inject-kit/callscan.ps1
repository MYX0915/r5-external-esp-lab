<#
.SYNOPSIS
    扫描 .text 中调用指定目标地址的 E8 指令，输出调用点地址

.DESCRIPTION
    用途
      找出「谁调用了某个函数」。Apex 的高亮提交函数族没有数据指针表，
      只能通过扫 E8 rel32 定位调用点。

    性能
      实测 2MB 块读取约 28ms，.text 共 44.6MB，23 块即可扫完。
      用 Latin1 字符串的 IndexOf 做原生字节搜索，比逐字节循环快两个数量级。

.PARAMETER Rvas
    目标函数 RVA 列表（十六进制，逗号分隔），例如 "202DACC,202DB9C"

.PARAMETER Targets
    或直接给绝对地址列表

.PARAMETER MaxHits
    每个目标最多报告多少处调用点，默认 20

.EXAMPLE
    .\callscan.ps1 -Rvas "202DACC,202DB9C"
    .\callscan.ps1 -Rvas "202DACC" -MaxHits 50
#>
param(
    [string]$Rvas = '',
    [string]$Targets = '',
    [int]$MaxHits = 20
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'lib\drv.ps1')

$mb = Drv-ModuleBase
if ($mb -eq 0) { Write-Host "模块基址读取失败（游戏未运行？）" -ForegroundColor Red; return }

# ---------- 解析目标地址 ----------
$tgt = @()
if ($Rvas) {
    foreach ($x in $Rvas.Split(',')) {
        $t = $x.Trim() -replace '^0[xX]', ''
        if ($t -match '^[0-9A-Fa-f]+$') { $tgt += [PSCustomObject]@{ Name = ("RVA 0x" + $t.ToUpper()); Addr = $mb + [Convert]::ToUInt64($t, 16) } }
    }
}
if ($Targets) {
    foreach ($x in $Targets.Split(',')) {
        $t = $x.Trim() -replace '^0[xX]', ''
        if ($t -match '^[0-9A-Fa-f]+$') { $tgt += [PSCustomObject]@{ Name = ("ADDR 0x" + $t.ToUpper()); Addr = [Convert]::ToUInt64($t, 16) } }
    }
}
if ($tgt.Count -eq 0) { Write-Host "没有目标。用 -Rvas 或 -Targets 指定" -ForegroundColor Red; return }

# ---------- 解析 .text ----------
$r = Drv-ReadBatch @(@{ Addr = $mb + 0x3C; Len = 4 }, @{ Addr = $mb + 0x3C; Len = 4 })
$peOff = [BitConverter]::ToUInt32($r[0], 0)
$r2 = Drv-ReadBatch @(@{ Addr = $mb + $peOff + 6; Len = 2 }, @{ Addr = $mb + $peOff + 6; Len = 2 })
$numSec = [BitConverter]::ToUInt16($r2[0], 0)
$r3 = Drv-ReadBatch @(@{ Addr = $mb + $peOff + 20; Len = 2 }, @{ Addr = $mb + $peOff + 20; Len = 2 })
$optSize = [BitConverter]::ToUInt16($r3[0], 0)
$secTable = $mb + $peOff + 24 + $optSize
$textBase = [uint64]0; $textSize = [int64]0
for ($i = 0; $i -lt $numSec; $i++) {
    $off = $secTable + $i * 40
    $rr = Drv-ReadBatch @(@{ Addr = $off; Len = 40 }, @{ Addr = $off; Len = 40 })
    $b = if ($rr -is [byte[]]) { $rr } elseif ($rr -and $null -ne $rr[0]) { $rr[0] } else { $null }
    if (-not $b) { continue }
    $nm = ([System.Text.Encoding]::ASCII.GetString($b[0..7])).TrimEnd([char]0)
    if ($nm -eq '.text') {
        $textBase = $mb + [BitConverter]::ToUInt32($b, 12)
        $textSize = [BitConverter]::ToUInt32($b, 8)
    }
}
if ($textBase -eq 0) { Write-Host ".text 定位失败" -ForegroundColor Red; return }

Write-Host ("模块 0x{0:X}   .text 0x{1:X}  {2:N1} MB" -f $mb, $textBase, ($textSize / 1MB)) -ForegroundColor Cyan
foreach ($t in $tgt) { Write-Host ("  目标 {0} = 0x{1:X}" -f $t.Name, $t.Addr) -ForegroundColor Gray }
Write-Host ""

# ---------- 扫描 ----------
$enc = [System.Text.Encoding]::GetEncoding(28591)
$CHUNK = 0x200000
$OVERLAP = 8
$hits = @{}
$tgtMap = @{}
foreach ($t in $tgt) { $hits[$t.Name] = New-Object System.Collections.ArrayList; $tgtMap[$t.Addr] = $t.Name }

$sw = [Diagnostics.Stopwatch]::StartNew()
$off = [int64]0
$chunks = 0
while ($off -lt $textSize) {
    $len = [int][Math]::Min($CHUNK, $textSize - $off)
    $rr = Drv-ReadBatch @(@{ Addr = $textBase + $off; Len = $len }, @{ Addr = $textBase + $off; Len = $len })
    $b = $null
    if ($rr -is [byte[]] -and $rr.Length -ge $len) { $b = [byte[]]$rr }
    elseif ($rr -and $null -ne $rr[0] -and $rr[0].Length -ge $len) { $b = [byte[]]$rr[0] }
    if ($null -eq $b) { $off += $len - $OVERLAP; continue }
    $chunks++

    $s = $enc.GetString($b)
    $pos = 0
    while ($true) {
        $idx = $s.IndexOf([char]0xE8, $pos)
        if ($idx -lt 0) { break }
        if ($idx + 5 -le $b.Length) {
            $rel = [BitConverter]::ToInt32($b, $idx + 1)
            $callAddr = $textBase + $off + $idx
            $dest = $callAddr + 5 + $rel
            $nm = $tgtMap[$dest]
            if ($nm -and $hits[$nm].Count -lt $MaxHits) {
                [void]$hits[$nm].Add($callAddr)
            }
        }
        $pos = $idx + 1
    }

    if ($off + $len -ge $textSize) { break }
    $off += $len - $OVERLAP
    if (($chunks % 8) -eq 0) {
        ("chunk {0} {1:N1}MB {2:N0}s" -f $chunks, ($off/1MB), $sw.Elapsed.TotalSeconds) | Set-Content C:\ProgramData\callscan_prog.txt
    }
}
$sw.Stop()

Write-Host ""
Write-Host ("扫描完成：{0} 块，{1:N1} 秒" -f $chunks, $sw.Elapsed.TotalSeconds) -ForegroundColor Green
Write-Host ""
foreach ($t in $tgt) {
    $h = $hits[$t.Name]
    Write-Host ("=== {0}  找到 {1} 处调用点 ===" -f $t.Name, $h.Count) -ForegroundColor Cyan
    foreach ($c in $h) {
        Write-Host ("  call 0x{0:X}  RVA=0x{1:X}" -f $c, ($c - $mb)) -ForegroundColor Gray
    }
}

# 保存
$out = @()
foreach ($t in $tgt) {
    foreach ($c in $hits[$t.Name]) {
        $out += ("{0}`t{1:X}`t{2:X}" -f $t.Name, $c, ($c - $mb))
    }
}
$out | Set-Content 'C:\ProgramData\callscan.txt' -Encoding UTF8
Write-Host ""
Write-Host "完整结果：C:\ProgramData\callscan.txt" -ForegroundColor Green
