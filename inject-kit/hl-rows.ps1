<#
.SYNOPSIS
    高亮表全行结构导出与位掩码特征分析

.DESCRIPTION
    用途
      定位 HighlightSettings 表后，导出全部 128 行的关键字段，
      重点观察 +0x24 / +0x28 / +0x2C / +0x30 四个用途未知的 dword
      是否具备「队伍可见位掩码」特征（取值只有 2 的幂或位组合）。

    行结构（0x34 字节）
      +0x00  functionBits  (b0 inside / b1 outside / b2 radius / b3 state|draw|pp)
      +0x04  R
      +0x08  G
      +0x0C  B
      +0x10  param1
      +0x14  param2
      +0x18  param3
      +0x1C  nearFadeDist
      +0x20  farFadeDist
      +0x24  未知
      +0x28  未知
      +0x2C  flags
      +0x30  vis（疑似队伍可见掩码）

.PARAMETER Table
    表基址（十六进制）。缺省读 C:\ProgramData\hl_tbl.txt

.PARAMETER Rows
    导出行数，默认 128

.PARAMETER Find
    只显示「+0x30 具备位掩码特征」或以指定值结尾的行

.EXAMPLE
    .\hl-rows.ps1
    .\hl-rows.ps1 -Table E57D3594
#>
param(
    [string]$Table = '',
    [int]$Rows = 128
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'lib\drv.ps1')

if (-not $Table) {
    if (Test-Path 'C:\ProgramData\hl_tbl.txt') {
        $Table = (Get-Content 'C:\ProgramData\hl_tbl.txt' -Raw -ErrorAction SilentlyContinue).Trim()
    }
}
if (-not $Table -or $Table -notmatch '^[0-9A-Fa-f]+$') {
    Write-Host "没有表基址。先跑 hl-locate 或 scan32 定位" -ForegroundColor Red
    return
}
$tbl = [Convert]::ToUInt64($Table, 16)
$EXPECT = [Convert]::ToUInt32('C040670F', 16)

# 先验证表有效性
$ra50 = $tbl + [uint64]50 * [uint64]0x34
$r = Drv-ReadBatch @(@{ Addr = $ra50; Len = 4 }, @{ Addr = $ra50; Len = 4 })
$fb50 = [uint32]0
if ($r -is [byte[]]) { $fb50 = [BitConverter]::ToUInt32($r, 0) }
elseif ($r -and $null -ne $r[0] -and $r[0].Length -ge 4) { $fb50 = [BitConverter]::ToUInt32($r[0], 0) }

Write-Host ("表基址 0x{0:X}   row50 functionBits = 0x{1:X8}" -f $tbl, $fb50) -ForegroundColor Cyan
if ($fb50 -eq $EXPECT) {
    Write-Host "  ✓ 表有效" -ForegroundColor Green
} else {
    Write-Host "  ⚠ row50 与预期 0xC040670F 不符，表可能是旧的，请重新定位" -ForegroundColor Yellow
}

# 逐行读取（每批 20 行 = 20 段）
$rowList = New-Object System.Collections.ArrayList
for ($k = 0; $k -lt $Rows; $k += 20) {
    $end = [Math]::Min($k + 19, $Rows - 1)
    $ops = @()
    for ($i = $k; $i -le $end; $i++) {
        $ops += @{ Addr = $tbl + [uint64]$i * [uint64]0x34; Len = 0x34 }
    }
    $res = Drv-ReadBatch $ops
    if (-not $res -or ($res -is [byte[]])) { continue }
    for ($i = $k; $i -le $end; $i++) {
        $idx = $i - $k
        if ($res.Count -le $idx -or $null -eq $res[$idx] -or $res[$idx].Length -lt 0x34) { continue }
        $b = $res[$idx]
        $fb = [BitConverter]::ToUInt32($b, 0)
        [void]$rowList.Add([PSCustomObject]@{
            Row      = $i
            Bits     = $fb
            Inside   = $fb -band 0xFF
            Outside  = ($fb -shr 8) -band 0xFF
            Radius   = ($fb -shr 16) -band 0xFF
            B3       = ($fb -shr 24) -band 0xFF
            R        = [BitConverter]::ToSingle($b, 4)
            G        = [BitConverter]::ToSingle($b, 8)
            Bl       = [BitConverter]::ToSingle($b, 0xC)
            U24      = [BitConverter]::ToUInt32($b, 0x24)
            U28      = [BitConverter]::ToUInt32($b, 0x28)
            Flags    = [BitConverter]::ToUInt32($b, 0x2C)
            Vis      = [BitConverter]::ToUInt32($b, 0x30)
        })
    }
}

Write-Host ("`n读到 {0} 行" -f $rowList.Count) -ForegroundColor Cyan

$valid = $rowList | Where-Object { $_.R -ge -0.01 -and $_.R -le 1.01 -and $_.G -ge -0.01 -and $_.G -le 1.01 }
Write-Host ("其中颜色合理的 {0} 行`n" -f $valid.Count) -ForegroundColor Gray

Write-Host "  行号   functionBits   in  out  rad  b3    rgb(0..1)              +0x24      +0x28      +0x2C      +0x30(vis)" -ForegroundColor Yellow
foreach ($x in $valid) {
    Write-Host ("  {0,-5} 0x{1:X8}   0x{2:X2} 0x{3:X2} 0x{4:X2} 0x{5:X2}   ({6:N2},{7:N2},{8:N2})   0x{9:X8} 0x{10:X8} 0x{11:X8} 0x{12:X8}" -f `
        $x.Row, $x.Bits, $x.Inside, $x.Outside, $x.Radius, $x.B3, $x.R, $x.G, $x.Bl, $x.U24, $x.U28, $x.Flags, $x.Vis)
}

# ---- +0x30 的位掩码特征分析 ----
Write-Host "`n=== +0x30(vis) 取值分布 ===" -ForegroundColor Cyan
$visHist = @{}
foreach ($x in $valid) {
    $v = $x.Vis
    if ($visHist.ContainsKey($v)) { $visHist[$v]++ } else { $visHist[$v] = 1 }
}
$visHist.GetEnumerator() | Sort-Object -Property Value -Descending | Select-Object -First 15 | ForEach-Object {
    $v = [uint64]$_.Key
    $isPow2 = ($v -ne 0) -and (($v -band ($v - 1)) -eq 0)
    Write-Host ("  0x{0:X8}  出现 {1,3} 次   {2}" -f $_.Key, $_.Value, $(if ($isPow2) { '← 单个 2 的幂（位掩码特征）' } else { '' })) -ForegroundColor Gray
}

$pow2count = ($valid | Where-Object { $_.Vis -ne 0 -and (($_.Vis -band ($_.Vis - 1)) -eq 0) }).Count
Write-Host ("`n  vis 是单个 2 的幂的行数: {0} / {1}" -f $pow2count, $valid.Count) -ForegroundColor $(if ($pow2count -gt $valid.Count * 0.5) { 'Green' } else { 'Yellow' })
if ($pow2count -gt $valid.Count * 0.5) {
    Write-Host "  → 大概率是队伍可见位掩码，可以继续测试单行改写" -ForegroundColor Green
} else {
    Write-Host "  → 位掩码特征不明显，vis 可能不是队伍权限" -ForegroundColor Yellow
}

$valid | Export-Csv 'C:\ProgramData\hl_rows.csv' -NoTypeInformation -Encoding UTF8
Write-Host "`n完整数据: C:\ProgramData\hl_rows.csv" -ForegroundColor Green
