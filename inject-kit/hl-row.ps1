<#
.SYNOPSIS
    Highlight 行参数调整（当前锁定 row 69 = 训练场 ADS 高亮行）

.DESCRIPTION
    直接改写全局 HighlightSettings 表中某一行的字段，用于调色 / 调粗细 / 开穿墙。

    行结构（0x34 字节）
      +0x00  functionBits
               b0 = insideFunction
               b1 = outsideFunction
               b2 = outlineRadius      描边粗细
               b3 = state|shouldDraw|postProcess
      +0x04  R (0..1)
      +0x08  G
      +0x0C  B
      +0x10..+0x18  param1
      +0x1C  nearFadeDist
      +0x20  farFadeDist
      +0x2C  flags
      +0x30  visibility

.PARAMETER Row
    行号，默认 69

.PARAMETER Radius
    描边粗细 b2（十六进制，如 40 / 80 / C0 / FF）

.PARAMETER Inside
    insideFunction b0

.PARAMETER Outside
    outsideFunction b1

.PARAMETER Color
    "R,G,B" 浮点 0..1，如 "1,0,0"

.PARAMETER Dump
    只读取当前值，不修改

.EXAMPLE
    .\hl-row.ps1 -Dump
    .\hl-row.ps1 -Radius FF
    .\hl-row.ps1 -Color "0,1,0"
#>
param(
    [int]$Row = 69,
    [string]$Radius = '',
    [string]$Inside = '',
    [string]$Outside = '',
    [string]$Color = '',
    [string]$Vis = '',
    [switch]$Post,
    [switch]$NoPost,
    [switch]$Dump,
    [string]$Table = ''
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'lib\drv.ps1')

# 表基址：优先用参数，其次读缓存文件，最后从模块 + RVA_HIGHLIGHT_GLOBAL 解指针
$tbl = [uint64]0
if ($Table) {
    $tbl = [Convert]::ToUInt64(($Table -replace '^0[xX]', ''), 16)
} elseif (Test-Path 'C:\ProgramData\hl_tbl.txt') {
    $t = (Get-Content 'C:\ProgramData\hl_tbl.txt' -Raw -ErrorAction SilentlyContinue).Trim()
    if ($t -match '^[0-9A-Fa-f]+$') { $tbl = [Convert]::ToUInt64($t, 16) }
}
if ($tbl -eq 0) {
    $mb = Drv-ModuleBase
    $gva = $mb + 0x72BE6C0
    $r = Drv-ReadBatch @(@{ Addr = $gva; Len = 8 }, @{ Addr = $gva; Len = 8 })
    if ($r -is [byte[]]) { $tbl = [BitConverter]::ToUInt64($r, 0) }
    elseif ($r -and $null -ne $r[0]) { $tbl = [BitConverter]::ToUInt64($r[0], 0) }
}
if ($tbl -eq 0) { Write-Host "表指针为空：先让自动初始化跑一次（发 glowon 并等待）" -ForegroundColor Red; return }
Write-Host ("表基址 0x{0:X}   row {1}  entry 0x{2:X}" -f $tbl, $Row, ($tbl + [uint64]$Row * [uint64]0x34)) -ForegroundColor Cyan

$ea = $tbl + [uint64]$Row * [uint64]0x34
$r = Drv-ReadBatch @(@{ Addr = $ea; Len = 0x34 }, @{ Addr = $ea; Len = 0x34 })
$b = if ($r -is [byte[]]) { $r } elseif ($r -and $null -ne $r[0]) { $r[0] } else { $null }
if (-not $b) { Write-Host "行读取失败" -ForegroundColor Red; return }

$bits = [BitConverter]::ToUInt32($b, 0)
$b0 = $bits -band 0xFF
$b1 = ($bits -shr 8) -band 0xFF
$b2 = ($bits -shr 16) -band 0xFF
$b3 = ($bits -shr 24) -band 0xFF

Write-Host ""
Write-Host "当前值：" -ForegroundColor Yellow
Write-Host ("  functionBits = 0x{0:X8}" -f $bits)
Write-Host ("    inside=0x{0:X2}  outside=0x{1:X2}  radius=0x{2:X2}  b3=0x{3:X2}  (pp={4} draw={5})" -f `
    $b0, $b1, $b2, $b3, (($bits -shr 31) -band 1), (($bits -shr 30) -band 1))
Write-Host ("  color = ({0:N3}, {1:N3}, {2:N3})" -f `
    [BitConverter]::ToSingle($b, 4), [BitConverter]::ToSingle($b, 8), [BitConverter]::ToSingle($b, 0xC))
Write-Host ("  nearFade={0:N1}  farFade={1:N1}  flags=0x{2:X}  vis=0x{3:X}" -f `
    [BitConverter]::ToSingle($b, 0x1C), [BitConverter]::ToSingle($b, 0x20), `
    [BitConverter]::ToUInt32($b, 0x2C), [BitConverter]::ToUInt32($b, 0x30))
Write-Host ""

if ($Dump) { return }

# 组装新的 functionBits
$nb0 = $b0; $nb1 = $b1; $nb2 = $b2; $nb3 = $b3
if ($Inside)  { $nb0 = [Convert]::ToByte($Inside, 16) }
if ($Outside) { $nb1 = [Convert]::ToByte($Outside, 16) }
if ($Radius)  { $nb2 = [Convert]::ToByte($Radius, 16) }
if ($Post)    { $nb3 = [byte]([uint32]$nb3 -bor 0x80) }
if ($NoPost)  { $nb3 = [byte]([uint32]$nb3 -band 0x7F) }
$newBits = [uint32]([uint32]$nb0 -bor ([uint32]$nb1 -shl 8) -bor ([uint32]$nb2 -shl 16) -bor ([uint32]$nb3 -shl 24))

$w = @(@{ Addr = $ea; Bytes = [BitConverter]::GetBytes([uint32]$newBits) })
if ($Color) {
    $parts = $Color.Split(',')
    if ($parts.Count -eq 3) {
        $w += @{ Addr = $ea + 4;  Bytes = [BitConverter]::GetBytes([single]$parts[0]) }
        $w += @{ Addr = $ea + 8;  Bytes = [BitConverter]::GetBytes([single]$parts[1]) }
        $w += @{ Addr = $ea + 0xC; Bytes = [BitConverter]::GetBytes([single]$parts[2]) }
    }
}
# ---- vis（+0x30）写入：先备份原值，写后校验，失败则回滚 ----
$visOrig = $null
if ($Vis) {
    $visOrig = [BitConverter]::ToUInt32($b, 0x30)
    $visNew = 0
    $vs = $Vis -replace '^0[xX]', ''
    if (-not [uint32]::TryParse($vs, [System.Globalization.NumberStyles]::HexNumber, $null, [ref]$visNew)) {
        Write-Host "  -Vis 参数无法解析，已跳过 vis 写入" -ForegroundColor Red
    } else {
        $bk = 'C:\ProgramData\vis_backup.txt'
        ("row={0} addr={1:X} orig=0x{2:X8}" -f $Row, $ea, $visOrig) |
            Set-Content -Path $bk -Encoding UTF8
        Write-Host ("  vis 原值 0x{0:X8} 已备份到 {1}" -f $visOrig, $bk) -ForegroundColor DarkGray
        $w += @{ Addr = $ea + 0x30; Bytes = [BitConverter]::GetBytes([uint32]$visNew) }
        Write-Host ("  将把 vis 改为 0x{0:X8}" -f $visNew) -ForegroundColor Yellow
    }
}

[void](Drv-WriteBatch $w)

Start-Sleep -Milliseconds 300
$r2 = Drv-ReadBatch @(@{ Addr = $ea; Len = 0x34 }, @{ Addr = $ea; Len = 0x34 })
$b2b = if ($r2 -is [byte[]]) { $r2 } elseif ($r2 -and $null -ne $r2[0]) { $r2[0] } else { $null }
if ($b2b) {
    $bits2 = [BitConverter]::ToUInt32($b2b, 0)
    Write-Host ("写入后 functionBits = 0x{0:X8}  (inside=0x{1:X2} outside=0x{2:X2} radius=0x{3:X2} b3=0x{4:X2})" -f `
        $bits2, ($bits2 -band 0xFF), (($bits2 -shr 8) -band 0xFF), (($bits2 -shr 16) -band 0xFF), (($bits2 -shr 24) -band 0xFF)) -ForegroundColor Green
    Write-Host ("  color = ({0:N3}, {1:N3}, {2:N3})" -f `
        [BitConverter]::ToSingle($b2b, 4), [BitConverter]::ToSingle($b2b, 8), [BitConverter]::ToSingle($b2b, 0xC)) -ForegroundColor Green

    if ($Vis -and $null -ne $visOrig) {
        # 引擎刷新高亮上下文需要一两帧，
        # 所以多次采样后再判定，避免把有效值误回滚
        $samples = @()
        for ($t = 0; $t -lt 6; $t++) {
            Start-Sleep -Milliseconds 250
            $rv = Drv-ReadBatch @(@{ Addr = $ea + 0x30; Len = 4 }, @{ Addr = $ea + 0x30; Len = 4 })
            $vn = 0
            if ($rv -is [byte[]]) { $vn = [BitConverter]::ToUInt32($rv, 0) }
            elseif ($rv -and $null -ne $rv[0] -and $rv[0].Length -ge 4) { $vn = [BitConverter]::ToUInt32($rv[0], 0) }
            $samples += $vn
        }
        Write-Host ("  vis 采样（每 250ms）: " + (($samples | ForEach-Object { '0x{0:X8}' -f $_ }) -join ' ')) -ForegroundColor Green
        $allZero = ($samples | Where-Object { $_ -ne 0 }).Count -eq 0
        if ($allZero) {
            Write-Host "  ⚠ 6 次采样全为 0，vis 确实被引擎强制回零，执行回滚" -ForegroundColor Yellow
            [void](Drv-WriteBatch @(@{ Addr = $ea + 0x30; Bytes = [BitConverter]::GetBytes([uint32]$visOrig) }))
            Write-Host ("  已回滚为 0x{0:X8}" -f $visOrig) -ForegroundColor Yellow
        } else {
            Write-Host "  ✓ vis 已生效（至少一次采样非 0），引擎未强制回滚" -ForegroundColor Green
        }
    }
}
