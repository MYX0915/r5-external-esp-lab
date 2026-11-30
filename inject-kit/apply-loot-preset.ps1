<#
.SYNOPSIS
    一键应用物资/武器/假人的描边配色 + 穿墙配方

.DESCRIPTION
    对全局高亮表的 8 个已知行写入完整 0x34 字节配置。
    训练场/对局重载会把整张表重置回原始值，重载后跑一次本脚本即可。

    三种渲染形态（实测互斥，见主文档第 176 节）：
      wall  点状线框 + 穿墙   outside=0x67  ← 默认，推荐
      solid 实线粗框 + 不穿墙 outside=0x88
      fill  实体填充 + 不穿墙 outside=0x68

.PARAMETER TableBase
    高亮表基址（十六进制，不带 0x）。不传则复用上次值或自动 scan32。

.PARAMETER Radius
    描边粗细（十六进制字节），默认 A0。FF 最粗，40 最细。

.PARAMETER Form
    渲染形态：wall / solid / fill，默认 wall。

.EXAMPLE
    .\apply-loot-preset.ps1
    .\apply-loot-preset.ps1 -TableBase 29002954
    .\apply-loot-preset.ps1 -Radius FF
    .\apply-loot-preset.ps1 -Form solid
#>
param(
    [string]$TableBase = '',
    [string]$Radius    = 'A0',
    [ValidateSet('wall', 'solid', 'fill')]
    [string]$Form      = 'wall'
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')

# ---------- 配色方案 ----------
$preset = @(
    @{ Row = 20; Name = 'WorldWeapon';  C1 = @(255, 166,   0); C2 = @(140,  89,  13) },
    @{ Row = 27; Name = 'Gold/Tier5';   C1 = @(255, 204,  64); C2 = @(140, 140, 120) },
    @{ Row = 54; Name = 'Airdrop/T4';   C1 = @(255,  13,  13); C2 = @(140,  92,  92) },
    @{ Row = 60; Name = 'Tier3';        C1 = @(140,  38, 255); C2 = @(120,  92, 140) },
    @{ Row = 67; Name = 'Tier2';        C1 = @( 13, 115, 255); C2 = @( 77, 120, 140) },
    @{ Row = 71; Name = 'Ammo';         C1 = @( 25, 230,  51); C2 = @( 71, 140,  71) },
    @{ Row = 79; Name = 'Tier1';        C1 = @(230, 230, 230); C2 = @(140, 140, 140) },
    @{ Row = 80; Name = 'Dummy';        C1 = @(  0, 230, 255); C2 = @(128, 255, 255) }
)

function FHex([double]$v) {
    $b = [BitConverter]::GetBytes([single]$v)
    return ($b | ForEach-Object { $_.ToString('X2') }) -join ''
}

# ---------- 确定表基址 ----------
if (-not $TableBase -and (Test-Path 'C:\ProgramData\sc_tabbase.txt')) {
    $TableBase = ((Get-Content 'C:\ProgramData\sc_tabbase.txt' -Raw -Encoding UTF8) -replace '[^0-9A-Fa-f]', '')
}

if (-not $TableBase -or $TableBase.Length -lt 6) {
    Write-Host 'No table base provided, running scan32 (~2 min)...' -ForegroundColor Yellow
    $b = (Get-Content C:\ProgramData\kmaplog.txt).Count
    Send-Req "scan32 0xC040670F`r`n" | Out-Null
    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Seconds 4
        if ((Get-Content C:\ProgramData\kmaplog.txt) | Select-Object -Skip $b |
            Where-Object { $_ -match 'scan32 done' }) { break }
        if (($i % 8) -eq 0) { Write-Host "  ...$(($i + 1) * 4)s" }
    }
    if (Test-Path 'C:\ProgramData\sc_scan32.txt') {
        $line = Get-Content 'C:\ProgramData\sc_scan32.txt' -Encoding UTF8 |
                Where-Object { $_ -match 'table=0x' } | Select-Object -First 1
        if ($line -match 'table=0x([0-9A-Fa-f]+)') { $TableBase = $Matches[1] }
    }
}

if (-not $TableBase) {
    Write-Host 'ERROR: cannot determine table base. Enter a match, then rerun.' -ForegroundColor Red
    exit 1
}

$tb = [Convert]::ToUInt64($TableBase, 16)
Write-Host ("Table base: 0x{0:X}" -f $tb) -ForegroundColor Cyan

# ---------- 构造 functionBits ----------
switch ($Form) {
    'solid' { $fbRaw = "0F88$Radius" + "40" }
    'fill'  { $fbRaw = "0F68$Radius" + "40" }
    default { $fbRaw = "0F67$Radius" + "C0" }
}
$fbDisp = ($fbRaw -split '(..)' | Where-Object { $_ }) -join ' '

# ---------- 校验表有效性 ----------
$chk = ($tb + [uint64](50 * 52)).ToString('X')
Send-Req ("p 0x" + $chk + "`r`n") | Out-Null
Start-Sleep -Milliseconds 900
$ln = ((Get-Content C:\ProgramData\kmaplog.txt | Select-String ("probe 0x" + $chk) |
        Select-Object -Last 1).Line -replace '.*first8=40 ', '').Trim()
$by = $ln -split ' '
if ($by.Count -ge 2 -and $by[0] -eq '0F') {
    Write-Host "Table OK (row50 = $($by[0]) $($by[1]) $($by[2]) $($by[3]))" -ForegroundColor Green
} else {
    Write-Host "WARN: row50 read as [$ln] - base may be stale, consider rescan" -ForegroundColor Yellow
}

# ---------- 写入 ----------
$nearHex = FHex -1.0
$farHex  = FHex 3000.0
$tail    = '88000000' + '88000000' + '00000000' + '00000000'

Write-Host ""
Write-Host "Applying: functionBits = $fbDisp  (form=$Form, radius=0x$Radius)" -ForegroundColor Cyan
Write-Host ""

foreach ($p in $preset) {
    $base = $tb + [uint64]($p.Row * 52)
    $payload = $fbRaw +
               (FHex ($p.C1[0] / 255.0)) + (FHex ($p.C1[1] / 255.0)) + (FHex ($p.C1[2] / 255.0)) +
               (FHex ($p.C2[0] / 255.0)) + (FHex ($p.C2[1] / 255.0)) + (FHex ($p.C2[2] / 255.0)) +
               $nearHex + $farHex + $tail
    Send-Req ("w 0x" + $base.ToString('X') + " " + $payload + "`r`n") | Out-Null
    Start-Sleep -Milliseconds 340
    Write-Host ("  row {0,-3} {1,-14} main({2,3},{3,3},{4,3}) glow({5,3},{6,3},{7,3})" -f `
        $p.Row, $p.Name, $p.C1[0], $p.C1[1], $p.C1[2], $p.C2[0], $p.C2[1], $p.C2[2])
}

Start-Sleep -Seconds 2
Write-Host ""
Write-Host "Verify:" -ForegroundColor Cyan
foreach ($p in $preset) {
    $a = ($tb + [uint64]($p.Row * 52)).ToString('X')
    Send-Req ("p 0x" + $a + "`r`n") | Out-Null
    Start-Sleep -Milliseconds 520
    $l = ((Get-Content C:\ProgramData\kmaplog.txt | Select-String ("probe 0x" + $a) |
           Select-Object -Last 1).Line -replace '.*first8=40 ', '').Trim()
    $v = (($l -split ' ')[0..3]) -join ' '
    $mark = if ($v -eq $fbDisp) { 'OK' } else { 'FAIL' }
    Write-Host ("  row {0,-3} : {1}  {2}" -f $p.Row, $v, $mark)
}

Write-Host ""
Write-Host "Done. If a target still shows the old look, exit and re-enter the range, then rerun." -ForegroundColor Green
