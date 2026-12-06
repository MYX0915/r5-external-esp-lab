<#
.SYNOPSIS
    靶场专用：导出全部 128 行高亮配置，筛出所有带 postProcess 的候选行

.DESCRIPTION
    背景
      高亮渲染形态完全由「行」的 functionBits 决定：
        byte0 inside / byte1 outside / byte2 radius / byte3 = 状态位
        byte3 的 bit31（0x80）为 postProcess，开启后处理 → 可穿墙
        byte3 的 bit30（0x40）为 shouldDraw

      row69 在训练场是 0x4040A90C（byte3=0x40，不穿墙）
      row50 在训练场是 0xC040670F（byte3=0xC0，穿墙）
      但正式对局的行配置与训练场不同，无法直接在实体上填训练场的行号。

    本脚本
      在训练场定位表 → 读全部 128 行 → 输出所有 byte3 含 bit31 的行
      → 得到候选行号清单 → 带回正式对局逐个试

    用法
      训练场里跑：hl-pprows.cmd
      结果保存到 C:\ProgramData\pp_rows.txt，格式：行号,TAB,functionBits,TAB,颜色

.PARAMETER Rows
    要扫描的行数，默认 128

.PARAMETER Locate
    强制重新定位表（默认先用缓存，校验失败才重定位）

.EXAMPLE
    .\hl-pprows.cmd
    .\hl-pprows.ps1 -Locate
#>
param(
    [int]$Rows = 128,
    [switch]$Locate
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

$TBLFILE = 'C:\ProgramData\hl_tbl.txt'
$OUTFILE = 'C:\ProgramData\pp_rows.txt'
$EXPECT50 = [Convert]::ToUInt32('C040670F', 16)

function Test-Table([uint64]$tbl) {
    if ($tbl -eq 0) { return $false }
    $ra = $tbl + [uint64]50 * [uint64]0x34
    $r = Drv-ReadBatch @(@{ Addr = $ra; Len = 4 }, @{ Addr = $ra; Len = 4 })
    $fb = [uint32]0
    if ($r -is [byte[]]) { $fb = [BitConverter]::ToUInt32($r, 0) }
    elseif ($r -and $null -ne $r[0] -and $r[0].Length -ge 4) { $fb = [BitConverter]::ToUInt32([byte[]]$r[0], 0) }
    return ($fb -eq $EXPECT50)
}

# ---------- 定位表 ----------
$tbl = [uint64]0
if (-not $Locate -and (Test-Path $TBLFILE)) {
    $t = (Get-Content $TBLFILE -Raw -ErrorAction SilentlyContinue).Trim()
    if ($t -match '^[0-9A-Fa-f]+$') { $tbl = [Convert]::ToUInt64($t, 16) }
}
if ($tbl -eq 0 -or -not (Test-Table $tbl)) {
    Write-Host "缓存无效，触发驱动的自动扫描（glowon）..." -ForegroundColor Yellow
    Write-Host "  扫描约 120 秒，请等待" -ForegroundColor Gray
    Send-Req "glowon`r`n" | Out-Null
    $ok = $false
    for ($i = 0; $i -lt 150; $i++) {
        Start-Sleep -Seconds 2
        $log = Get-Content 'C:\ProgramData\kmaplog.txt' -Raw -ErrorAction SilentlyContinue
        if ($log -match '表基址\s*=\s*0x([0-9A-Fa-f]+)') {
            $cand = [Convert]::ToUInt64($Matches[1], 16)
            if (Test-Table $cand) {
                $tbl = $cand
                $tbl.ToString('X') | Set-Content $TBLFILE -Encoding ASCII
                $ok = $true
                break
            }
        }
        if (($i % 15) -eq 0 -and $i -gt 0) { Write-Host ("  {0}s ..." -f ($i*2)) -ForegroundColor DarkGray }
    }
    if (-not $ok) {
        Write-Host "定位失败。可能原因：" -ForegroundColor Red
        Write-Host "  · 不在训练场（正式对局的行配置与训练场不同，row50 校验会失败）" -ForegroundColor Gray
        Write-Host "  · 高亮表尚未分配（靶场刚加载，等实体全部就绪再试）" -ForegroundColor Gray
        return
    }
}
Write-Host ("表基址 0x{0:X}  （row50 = 0xC040670F 校验通过）" -f $tbl) -ForegroundColor Green

# ---------- 读全表 ----------
$total = $Rows * 0x34
$data = $null
for ($try = 0; $try -lt 3 -and -not $data; $try++) {
    $r = Drv-ReadBatch @(@{ Addr = $tbl; Len = $total }, @{ Addr = $tbl; Len = $total })
    if ($r -is [byte[]] -and $r.Length -ge $total) { $data = [byte[]]$r }
    elseif ($r -and $null -ne $r[0] -and $r[0].Length -ge $total) { $data = [byte[]]$r[0] }
    if (-not $data) { Start-Sleep -Milliseconds 500 }
}
if (-not $data) { Write-Host "读表失败" -ForegroundColor Red; return }
Write-Host ("读到 {0} 字节（{1} 行）" -f $data.Length, $Rows) -ForegroundColor Gray

# ---------- 解析 ----------
$all = @()
$ppRows = @()
$drawRows = @()
for ($i = 0; $i -lt $Rows; $i++) {
    $o = $i * 0x34
    if ($o + 0x34 -gt $data.Length) { break }
    $fb = [BitConverter]::ToUInt32($data, $o)
    $rr = [BitConverter]::ToSingle($data, $o + 4)
    $gg = [BitConverter]::ToSingle($data, $o + 8)
    $bb = [BitConverter]::ToSingle($data, $o + 0x0C)
    $b0 = $fb -band 0xFF
    $b1 = ($fb -shr 8) -band 0xFF
    $b2 = ($fb -shr 16) -band 0xFF
    $b3 = ($fb -shr 24) -band 0xFF
    $pp = (($b3 -shr 7) -band 1)      # bit31 = postProcess
    $draw = (($b3 -shr 6) -band 1)    # bit30 = shouldDraw
    $rgbOk = ($rr -ge -0.01 -and $rr -le 1.01 -and $gg -ge -0.01 -and $gg -le 1.01 -and $bb -ge -0.01 -and $bb -le 1.01)
    $rec = [PSCustomObject]@{
        Row = $i; FB = $fb; B0 = $b0; B1 = $b1; B2 = $b2; B3 = $b3
        PP = $pp; Draw = $draw; R = $rr; G = $gg; B = $bb; RgbOk = $rgbOk
    }
    $all += $rec
    if ($pp -eq 1 -and $rgbOk) { $ppRows += $rec }
    elseif ($draw -eq 1 -and $rgbOk) { $drawRows += $rec }
}

# ---------- 输出 ----------
Write-Host ""
Write-Host "=== 全部带 postProcess（可穿墙）的行 ===" -ForegroundColor Cyan
if ($ppRows.Count -eq 0) {
    Write-Host "  没有找到 byte3 含 bit31 的行" -ForegroundColor Yellow
} else {
    Write-Host ("  {0,3}  {1,-12}  {2}  {3}" -f '行号', 'functionBits', 'in/out/rad/b3', '颜色') -ForegroundColor Gray
    foreach ($r in $ppRows) {
        Write-Host ("  {0,3}  0x{1:X8}  {2:X2}/{3:X2}/{4:X2}/{5:X2}      ({6:N2},{7:N2},{8:N2})" -f `
            $r.Row, $r.FB, $r.B0, $r.B1, $r.B2, $r.B3, $r.R, $r.G, $r.B) -ForegroundColor Green
    }
}
Write-Host ""
Write-Host ("=== 只有 shouldDraw（不穿墙）的行：{0} 个 ===" -f $drawRows.Count) -ForegroundColor Cyan
$drawRows | Select-Object -First 10 | ForEach-Object {
    Write-Host ("  {0,3}  0x{1:X8}  ({2:N2},{3:N2},{4:N2})" -f $_.Row, $_.FB, $_.R, $_.G, $_.B) -ForegroundColor Gray
}
if ($drawRows.Count -gt 10) { Write-Host ("  ... 共 {0} 个" -f $drawRows.Count) -ForegroundColor DarkGray }

# 保存
$out = @()
$out += "# postProcess rows (byte3 bit31 = 1)  table=0x$($tbl.ToString('X'))"
foreach ($r in $ppRows) { $out += ("{0}`t0x{1:X8}`t{2:X2}/{3:X2}/{4:X2}/{5:X2}`t{6:N2},{7:N2},{8:N2}" -f $r.Row, $r.FB, $r.B0, $r.B1, $r.B2, $r.B3, $r.R, $r.G, $r.B) }
$out += ""
$out += "# all rows"
foreach ($r in $all) { $out += ("{0}`t0x{1:X8}`tpp={2} draw={3}`trgb={4:N2},{5:N2},{6:N2}" -f $r.Row, $r.FB, $r.PP, $r.Draw, $r.R, $r.G, $r.B) }
$out | Set-Content $OUTFILE -Encoding UTF8

Write-Host ""
Write-Host ("候选行清单已保存：{0}" -f $OUTFILE) -ForegroundColor Green
Write-Host ""
Write-Host "下一步：进正式对局，对每个候选行号执行" -ForegroundColor Yellow
Write-Host "  ctx-team.cmd -Slot 2 -Context <行号> -Ctx1 FF -Ctx3 FF" -ForegroundColor Yellow
Write-Host "观察轮廓是否出现且能穿墙" -ForegroundColor Yellow
