<#
.SYNOPSIS
    RUI / 实体字段对比工具

.DESCRIPTION
    场景：验证「开枪命中」是否触发原生血条 RUI，
    通过对比命中前后实体内存的差异来定位控制血条显示的字段。

    用法：
      # 1. 记录基线（打之前）
      .\rui-diff.ps1 -Va 0x11B83E160 -Size 0x2000 -Label before

      # 2. 开枪打假人

      # 3. 记录命中后
      .\rui-diff.ps1 -Va 0x11B83E160 -Size 0x2000 -Label after

      # 4. 对比
      .\rui-diff.ps1 -Compare before after

.PARAMETER Va
    实体实例地址（十六进制）

.PARAMETER Size
    dump 字节数，默认 0x2000

.PARAMETER Label
    本次 dump 的标签，会存成 scdump\rui_<label>.bin

.PARAMETER Compare
    两个标签，对比它们的差异
#>
param(
    [string]$Va = '',
    [int]$Size = 0x2000,
    [string]$Label = '',
    [string]$Compare = '',
    [int]$MaxShow = 60
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')

$DIR  = 'C:\ProgramData\scdump'
$LOG  = 'C:\ProgramData\kmaplog.txt'

if (-not (Test-Path $DIR)) { New-Item -ItemType Directory -Path $DIR -Force | Out-Null }

# ---------------- 对比模式 ----------------
$cmpArr = @()
if ($Compare) { $cmpArr = $Compare -split '[, ]+' | Where-Object { $_ } }
if ($cmpArr.Count -eq 2) {
    $a = Join-Path $DIR ("rui_" + $cmpArr[0] + ".bin")
    $b = Join-Path $DIR ("rui_" + $cmpArr[1] + ".bin")
    if (-not (Test-Path $a)) { Write-Host "找不到 $a" -ForegroundColor Red; return }
    if (-not (Test-Path $b)) { Write-Host "找不到 $b" -ForegroundColor Red; return }

    $ba = [System.IO.File]::ReadAllBytes($a)
    $bb = [System.IO.File]::ReadAllBytes($b)
    $n = [Math]::Min($ba.Length, $bb.Length)

    Write-Host ("对比 {0} ({1} 字节) vs {2} ({3} 字节)" -f $cmpArr[0], $ba.Length, $cmpArr[1], $bb.Length) -ForegroundColor Cyan
    Write-Host ""

    $diffs = @()
    for ($off = 0; $off -lt $n; $off += 4) {
        if ($off + 4 -gt $n) { break }
        $va32 = [BitConverter]::ToUInt32($ba, $off)
        $vb32 = [BitConverter]::ToUInt32($bb, $off)
        if ($va32 -ne $vb32) {
            $fa = [BitConverter]::ToSingle($ba, $off)
            $fb = [BitConverter]::ToSingle($bb, $off)
            $diffs += [PSCustomObject]@{
                Off = $off
                A32 = $va32
                B32 = $vb32
                FA  = $fa
                FB  = $fb
            }
        }
    }

    Write-Host ("差异字段数: {0}" -f $diffs.Count) -ForegroundColor Yellow
    Write-Host ""
    Write-Host ("  {0,-8} {1,-12} {2,-12} {3,-14} {4,-14}" -f '偏移', '旧值', '新值', '旧float', '新float') -ForegroundColor Gray
    Write-Host ("  {0}" -f ('-' * 70)) -ForegroundColor Gray

    $shown = 0
    foreach ($d in $diffs) {
        if ($shown -ge $MaxShow) {
            Write-Host ("  ... 还有 {0} 个差异（用 -MaxShow 加大显示数）" -f ($diffs.Count - $shown)) -ForegroundColor DarkGray
            break
        }
        $faS = ''
        $fbS = ''
        if (-not [double]::IsNaN($d.FA) -and [math]::Abs($d.FA) -lt 1e7 -and [math]::Abs($d.FA) -gt 1e-6) { $faS = ('{0:N3}' -f $d.FA) }
        if (-not [double]::IsNaN($d.FB) -and [math]::Abs($d.FB) -lt 1e7 -and [math]::Abs($d.FB) -gt 1e-6) { $fbS = ('{0:N3}' -f $d.FB) }
        Write-Host ("  +0x{0:X4}  0x{1:X8}   0x{2:X8}   {3,-14} {4,-14}" -f $d.Off, $d.A32, $d.B32, $faS, $fbS)
        $shown++
    }

    # 存一份完整结果
    $out = Join-Path $DIR ("diff_" + $cmpArr[0] + "_" + $cmpArr[1] + ".txt")
    $lines = @()
    $lines += ("对比 {0} vs {1}" -f $cmpArr[0], $cmpArr[1])
    $lines += ("差异字段数: {0}" -f $diffs.Count)
    foreach ($d in $diffs) {
        $lines += ("+0x{0:X6}  0x{1:X8} -> 0x{2:X8}   float {3} -> {4}" -f $d.Off, $d.A32, $d.B32, $d.FA, $d.FB)
    }
    $lines | Set-Content -Path $out -Encoding UTF8
    Write-Host ""
    Write-Host ("完整差异已写入: {0}" -f $out) -ForegroundColor Green
    return
}

# ---------------- 捕获模式 ----------------
if (-not $Va -or -not $Label) {
    Write-Host "用法:"
    Write-Host "  .\rui-diff.ps1 -Va 0x11B83E160 -Size 0x2000 -Label before"
    Write-Host "  .\rui-diff.ps1 -Compare before after"
    return
}

$vaClean = $Va -replace '^0[xX]', ''
Write-Host ("dump 0x{0} 大小 0x{1:X} 标签 {2}" -f $vaClean, $Size, $Label)

$req = ("0x$vaClean 0x{0:X}" -f $Size) + "`r`n"
$before = 0
try { $before = (Get-Item $LOG).Length } catch { $before = 0 }

Send-Req $req | Out-Null

# 等待新文件出现
$dst = Join-Path $DIR ("rui_" + $Label + ".bin")
Remove-Item $dst -Force -EA SilentlyContinue

$deadline = (Get-Date).AddSeconds(4)
$ok = $false
while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 150
    $newFile = Get-ChildItem $DIR -Filter '*.bin' -EA SilentlyContinue |
               Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($newFile -and $newFile.LastWriteTime -gt (Get-Date).AddSeconds(-5)) {
        Copy-Item $newFile.FullName $dst -Force
        $ok = $true
        Write-Host ("  抓到: {0}  {1} 字节" -f $newFile.Name, $newFile.Length) -ForegroundColor Green
        break
    }
}

if (-not $ok) {
    Write-Host "  ✗ 没有抓到新 dump，检查驱动是否在运行" -ForegroundColor Red
    return
}

Write-Host ("已保存: {0}" -f $dst) -ForegroundColor Green
Write-Host ""
Write-Host "下一步:" -ForegroundColor Yellow
Write-Host "  1. 开枪打假人（或使用希尔Q）"
Write-Host "  2. 再跑一次: .\rui-diff.ps1 -Va $Va -Size $Size -Label after"
Write-Host "  3. 对比:     .\rui-diff.ps1 -Compare $Label after"
