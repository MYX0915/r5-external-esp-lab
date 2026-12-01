<#
.SYNOPSIS
    EnemyHealthBar RUI 指针差分定位工具

.DESCRIPTION
    用于定位「开枪命中后创建的血条 RUI 对象」在内存中的位置。

    原理（对齐 UC 逆向标准流程）：
      RUI 管理器维护一个 RUI 实例数组，每个实例含 targetEntityPtr / bVisible / lifetime。
      血条只在实际命中时实例化，约 3 秒后销毁。
      因此在「血条显示中」和「血条消失后」各做一次全内存扫描并差分，
      只在 A 出现、B 不出现的地址，就是 RUI 实例挂载点。

    工作流：
      1. 靶场选中假人，记录实例地址（findteam 97）
      2. 等血条彻底消失，拍快照 A
      3. 开枪打该假人，血条出现后 1 秒内拍快照 B
      4. 差分 A B
      5. 对候选地址做结构探测（找 vtable / 目标指针 / 布尔位）

.PARAMETER Snap
    拍快照，需配合 -Value 和 -Label

.PARAMETER Value
    要扫描的值（假人实例地址，可带 0x）

.PARAMETER Label
    快照标签

.PARAMETER Bits
    32 或 64，默认 32

.PARAMETER Diff
    两个标签，形如 "A,B"

.PARAMETER Probe
    两个标签，对差分结果逐个 dump 并分析结构

.EXAMPLE
    .\rui-find.ps1 -Snap -Value 0xF973CA10 -Label A
    # 开枪
    .\rui-find.ps1 -Snap -Value 0xF973CA10 -Label B
    .\rui-find.ps1 -Diff A,B
    .\rui-find.ps1 -Probe A,B
#>
param(
    [switch]$Snap,
    [string]$Value = '',
    [string]$Label = '',
    [int]$Bits = 32,

    [string]$Diff = '',
    [string]$Probe = '',

    [int]$ProbeDepth = 0x200,
    [int]$MaxProbe = 20
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')

$DIR      = 'C:\ProgramData\scdump'
$LOG      = 'C:\ProgramData\kmaplog.txt'
$FINDVAL  = 'C:\ProgramData\sc_findval.txt'
$SCDUMP   = 'C:\ProgramData\scdump'

if (-not (Test-Path $DIR)) { New-Item -ItemType Directory -Path $DIR -Force | Out-Null }

# ---------------- 拍快照 ----------------
if ($Snap) {
    if (-not $Value -or -not $Label) {
        Write-Host "用法: .\rui-find.ps1 -Snap -Value 0x<inst> -Label A [-Bits 32|64]" -ForegroundColor Yellow
        return
    }
    $clean = $Value -replace '^0[xX]', ''
    $cmd = if ($Bits -eq 64) { "find64 0x$clean" } else { "find32 0x$clean" }

    Write-Host ("拍快照 [{0}]  命令: {1}" -f $Label, $cmd) -ForegroundColor Cyan

    Remove-Item $FINDVAL -Force -EA SilentlyContinue
    $before = 0
    try { $before = (Get-Item $LOG).Length } catch { $before = 0 }

    Send-Req ($cmd + "`r`n") | Out-Null

    # 扫描较慢（全内存），最多等 60 秒
    $deadline = (Get-Date).AddSeconds(60)
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 500
        if (Test-Path $FINDVAL) {
            $txt = Get-Content $FINDVAL -Raw -Encoding UTF8 -EA SilentlyContinue
            if ($txt -and $txt -match 'hits=\d+') { break }
        }
    }

    if (-not (Test-Path $FINDVAL)) {
        Write-Host "  ✗ 没拿到扫描结果（驱动是否加载了 find32 命令？）" -ForegroundColor Red
        return
    }

    $hits = @()
    foreach ($line in (Get-Content $FINDVAL -Encoding UTF8)) {
        if ($line -match '^hit(32|64)\s+(0x[0-9A-Fa-f]+)') { $hits += $Matches[2].ToUpper().Replace('0X','0x') }
    }

    $out = Join-Path $DIR ("rui_snap_" + $Label + ".txt")
    $hits | Set-Content -Path $out -Encoding UTF8

    Write-Host ("  命中 {0} 处  已存 {1}" -f $hits.Count, $out) -ForegroundColor Green
    if ($hits.Count -gt 0 -and $hits.Count -le 12) {
        $hits | ForEach-Object { Write-Host ("    " + $_) }
    } elseif ($hits.Count -gt 12) {
        Write-Host ("    前 12 个: " + (($hits | Select-Object -First 12) -join ', '))
    }
    Write-Host ""
    Write-Host "下一步:" -ForegroundColor Yellow
    Write-Host "  血条出现后拍 B:  .\rui-find.ps1 -Snap -Value $Value -Label B"
    Write-Host "  差分:            .\rui-find.ps1 -Diff $Label,B"
    return
}

# ---------------- 差分 ----------------
if ($Diff) {
    $arr = $Diff -split '[, ]+' | Where-Object { $_ }
    if ($arr.Count -ne 2) {
        Write-Host "用法: .\rui-find.ps1 -Diff A,B" -ForegroundColor Yellow
        return
    }
    $fa = Join-Path $DIR ("rui_snap_" + $arr[0] + ".txt")
    $fb = Join-Path $DIR ("rui_snap_" + $arr[1] + ".txt")
    if (-not (Test-Path $fa)) { Write-Host "找不到 $fa" -ForegroundColor Red; return }
    if (-not (Test-Path $fb)) { Write-Host "找不到 $fb" -ForegroundColor Red; return }

    $A = @(Get-Content $fa -Encoding UTF8 | Where-Object { $_ })
    $B = @(Get-Content $fb -Encoding UTF8 | Where-Object { $_ })

    Write-Host ("快照 {0}: {1} 处   快照 {2}: {3} 处" -f $arr[0], $A.Count, $arr[1], $B.Count) -ForegroundColor Cyan

    $onlyB = @($B | Where-Object { $A -notcontains $_ })
    $onlyA = @($A | Where-Object { $B -notcontains $_ })
    $both  = @($B | Where-Object { $A -contains $_ })

    Write-Host ""
    Write-Host ("只在 {0} 出现（血条创建时新增的引用）: {1} 处" -f $arr[1], $onlyB.Count) -ForegroundColor Green
    $onlyB | ForEach-Object { Write-Host ("  + " + $_) -ForegroundColor Green }

    Write-Host ""
    Write-Host ("只在 {0} 出现（血条消失后释放）: {1} 处" -f $arr[0], $onlyA.Count) -ForegroundColor DarkYellow
    $onlyA | Select-Object -First 20 | ForEach-Object { Write-Host ("  - " + $_) }

    Write-Host ""
    Write-Host ("两份都有（常驻引用，实体数组/缓存）: {0} 处" -f $both.Count) -ForegroundColor DarkGray

    $out = Join-Path $DIR ("rui_cand_" + $arr[1] + ".txt")
    $onlyB | Set-Content -Path $out -Encoding UTF8
    Write-Host ""
    Write-Host ("候选地址已存: {0}" -f $out) -ForegroundColor Green
    Write-Host ""
    Write-Host "下一步（结构探测）:" -ForegroundColor Yellow
    Write-Host ("  .\rui-find.ps1 -Probe {0},{1}" -f $arr[0], $arr[1])
    return
}

# ---------------- 结构探测 ----------------
if ($Probe) {
    $arr = $Probe -split '[, ]+' | Where-Object { $_ }
    if ($arr.Count -ne 2) { Write-Host "用法: .\rui-find.ps1 -Probe A,B" -ForegroundColor Yellow; return }

    $candFile = Join-Path $DIR ("rui_cand_" + $arr[1] + ".txt")
    if (-not (Test-Path $candFile)) {
        Write-Host "找不到候选列表，先跑 -Diff" -ForegroundColor Red
        return
    }
    $cands = @(Get-Content $candFile -Encoding UTF8 | Where-Object { $_ })
    if ($cands.Count -eq 0) { Write-Host "候选为空" -ForegroundColor Yellow; return }

    Write-Host ("探测 {0} 个候选地址，每个 dump 0x{1:X} 字节" -f [Math]::Min($cands.Count, $MaxProbe), $ProbeDepth) -ForegroundColor Cyan
    Write-Host ""

    $n = 0
    foreach ($c in $cands) {
        if ($n -ge $MaxProbe) {
            Write-Host ("  ... 还有 {0} 个未探测" -f ($cands.Count - $n)) -ForegroundColor DarkGray
            break
        }
        $n++
        $addr = $c -replace '^0x', ''

        Write-Host ("[{0}] 0x{1}" -f $n, $addr) -ForegroundColor White

        # dump
        $tmpLabel = "probe" + $n
        & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here 'rui-diff.ps1') `
            -Va ("0x" + $addr) -Size $ProbeDepth -Label $tmpLabel 2>&1 | Out-Null

        $f = Join-Path $SCDUMP ("rui_" + $tmpLabel + ".bin")
        if (-not (Test-Path $f)) { Write-Host "    dump 失败" -ForegroundColor Red; continue }

        $b = [System.IO.File]::ReadAllBytes($f)

        # 找 vtable（0x7FF6xxxxxxxx 范围）
        $vt = $null
        for ($off = 0; $off -lt [Math]::Min($b.Length - 8, 0x40); $off += 8) {
            $v = [BitConverter]::ToUInt64($b, $off)
            if ($v -ge 0x00007FF600000000 -and $v -le 0x00007FFF00000000) {
                $vt = [PSCustomObject]@{ Off = $off; Val = $v }
                break
            }
        }

        if ($vt) {
            Write-Host ("    vtable? +0x{0:X2} = 0x{1:X}" -f $vt.Off, $vt.Val) -ForegroundColor Green
        } else {
            Write-Host "    无 vtable 指针（可能是数据槽不是对象）" -ForegroundColor DarkGray
        }

        # 找 0/1 布尔位
        $bools = @()
        for ($off = 0; $off -lt $b.Length - 4; $off += 4) {
            $v = [BitConverter]::ToUInt32($b, $off)
            if ($v -eq 1) { $bools += $off }
        }
        if ($bools.Count -gt 0 -and $bools.Count -le 8) {
            Write-Host ("    =1 的 dword: " + (($bools | ForEach-Object { ('+0x{0:X}' -f $_) }) -join ', ')) -ForegroundColor Yellow
        }

        # 找 float 时间戳（1..100000 之间）
        $floats = @()
        for ($off = 0; $off -lt $b.Length - 4; $off += 4) {
            $f32 = [BitConverter]::ToSingle($b, $off)
            if (-not [double]::IsNaN($f32) -and $f32 -gt 100 -and $f32 -lt 1000000) {
                $floats += ('+0x{0:X}={1:N1}' -f $off, $f32)
            }
        }
        if ($floats.Count -gt 0 -and $floats.Count -le 5) {
            Write-Host ("    类时间戳 float: " + ($floats -join ', ')) -ForegroundColor DarkCyan
        }

        Write-Host ""
    }

    Write-Host "判读要点:" -ForegroundColor Yellow
    Write-Host "  1. 有 vtable 的 = 真正的 C++ 对象，优先看"
    Write-Host "  2. 对象内 +0x08/+0x10 附近应能找到目标实体地址"
    Write-Host "  3. 只有一个 dword =1 的位置，很可能就是 isVisible"
    Write-Host "  4. 写测试: .\rui-find.ps1 里用 w 命令，格式 w 0x<addr> 01000000"
    return
}

Write-Host "EnemyHealthBar RUI 指针差分工具" -ForegroundColor Cyan
Write-Host ""
Write-Host "完整流程:"
Write-Host "  1. findteam 97                 → 取假人 inst"
Write-Host "  2. .\rui-find.ps1 -Snap -Value 0x<inst> -Label A      （血条消失时）"
Write-Host "  3. 开枪打该假人，血条出现"
Write-Host "  4. .\rui-find.ps1 -Snap -Value 0x<inst> -Label B      （血条显示中）"
Write-Host "  5. .\rui-find.ps1 -Diff A,B"
Write-Host "  6. .\rui-find.ps1 -Probe A,B"
