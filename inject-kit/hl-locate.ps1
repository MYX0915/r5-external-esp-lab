<#
.SYNOPSIS
    自动定位 HighlightSettings 表，并把 row 50 的穿墙配方克隆到目标行

.DESCRIPTION
    为什么需要
      高亮表基址在每次游戏启动后都会变，缓存值会失效
      驱动自带自动初始化（GlowAutoTick）会扫描定位并打印
        [auto] 表基址 = 0xXXXXXXXX  扫描耗时 XXXXXX ms
      本脚本触发该流程、从日志里取出基址、验证并缓存

    流程
      1. 确认驱动在线、游戏在跑
      2. 发 glowon 触发自动初始化
      3. 轮询 kmaplog.txt 找新增的 "表基址 = 0x..." 行（最长 5 分钟）
      4. 用 row 50 的 functionBits 校验基址正确性
      5. 把 row 50 整行 0x34 字节复制到目标行（默认 69）
      6. 写入缓存 C:\ProgramData\hl_tbl.txt

.PARAMETER TargetRow
    要写配方过去的目标行，默认 69

.PARAMETER VerifyOnly
    只定位并校验，不克隆

.EXAMPLE
    .\hl-locate.ps1
    .\hl-locate.ps1 -VerifyOnly
#>
param(
    [int]$TargetRow = 69,
    [switch]$VerifyOnly
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')

$log = 'C:\ProgramData\kmaplog.txt'
$cache = 'C:\ProgramData\hl_tbl.txt'
$ROW50_BITS = [Convert]::ToUInt32('C040670F', 16)

function Say([string]$m, [string]$c = 'Gray') { Write-Host $m -ForegroundColor $c }
function Say-D([string]$m) { Say $m 'DarkGray' }

Say "===== 定位 HighlightSettings 表 =====" 'Cyan'

# ---------- 1. 前置检查 ----------
if (-not (Test-Path $log)) { Say "驱动日志不存在，先运行 启动.cmd" 'Red'; return }
$age = [math]::Round(((Get-Date) - (Get-Item $log).LastWriteTime).TotalSeconds)
if ($age -gt 60) { Say ("驱动日志 {0} 秒未更新，驱动可能未加载" -f $age) 'Red'; return }
Say-D ("驱动在线（最后写入 {0} 秒前）" -f $age)

$apex = Get-Process r5apex_dx12 -ErrorAction SilentlyContinue
if (-not $apex) { Say "游戏未运行，先启动 Apex 并进入对局/训练场" 'Red'; return }
Say-D ("游戏 PID={0}" -f $apex.Id)

$mb = Drv-ModuleBase
if ($mb -eq 0) { Say "模块基址读取失败" 'Red'; return }
Say-D ("模块基址 0x{0:X}" -f $mb)

# ---------- 2. 触发自动初始化 ----------
Say ""
Say "触发驱动的自动初始化（发送 glowon）..." 'Yellow'
$startAt = Get-Date
$startLen = (Get-Item $log).Length
Send-Req "glowon`r`n" | Out-Null
Start-Sleep -Milliseconds 800

# ---------- 3. 等表基址出现 ----------
Say "等待扫描完成（最长 5 分钟，扫描约 120 秒）..." 'Yellow'
$tbl = [uint64]0
$deadline = (Get-Date).AddMinutes(5)
$lastReport = 0

while ((Get-Date) -lt $deadline -and $tbl -eq 0) {
    Start-Sleep -Seconds 2
    $elapsed = [int]((Get-Date) - $startAt).TotalSeconds

    # 只看追加部分
    $txt = ''
    try {
        $fs = [System.IO.File]::Open($log, 'Open', 'Read', 'ReadWrite')
        try {
            if ($fs.Length -gt $startLen) {
                [void]$fs.Seek($startLen, 'Begin')
                $n = [int]($fs.Length - $startLen)
                if ($n -gt 0 -and $n -lt 8MB) {
                    $buf = New-Object byte[] $n
                    [void]$fs.Read($buf, 0, $n)
                    $txt = [System.Text.Encoding]::UTF8.GetString($buf)
                }
            }
        } finally { $fs.Dispose() }
    } catch { }

    if ($txt) {
        $m = [regex]::Match($txt, '表基址\s*=\s*0x([0-9A-Fa-f]+)')
        if ($m.Success) {
            $tbl = [Convert]::ToUInt64($m.Groups[1].Value, 16)
            Say ("  找到表基址 0x{0:X}" -f $tbl) 'Green'
            break
        }
    }

    if ($elapsed - $lastReport -ge 20) {
        $lastReport = $elapsed
        Say-D ("  {0}s ..." -f $elapsed)
    }
}

if ($tbl -eq 0) {
    Say "5 分钟内未拿到表基址" 'Red'
    Say "可能原因：自动初始化被 glowoff 关过 / 游戏不在对局中 / 表结构变化" 'Yellow'
    Say "请检查日志末尾：" 'Yellow'
    Get-Content $log -Tail 15 | Where-Object { $_ -notmatch 'glowrow|esp tick' } | ForEach-Object { Say-D ("  " + $_) }
    return
}

# ---------- 4. 校验 ----------
Say ""
Say "校验基址..." 'Gray'
$ra50 = $tbl + [uint64]50 * [uint64]0x34
$r = Drv-ReadBatch @(@{ Addr = $ra50; Len = 4 }, @{ Addr = $ra50; Len = 4 })
$bits50 = [uint32]0
if ($r -is [byte[]]) { $bits50 = [BitConverter]::ToUInt32($r, 0) }
elseif ($r -and $null -ne $r[0] -and $r[0].Length -ge 4) { $bits50 = [BitConverter]::ToUInt32($r[0], 0) }

Say ("  row 50 functionBits = 0x{0:X8}" -f $bits50)
if ($bits50 -eq $ROW50_BITS) {
    Say "  ✓ 基址正确（与已知穿墙配方一致）" 'Green'
} else {
    Say "  ⚠ 与预期值 0xC040670F 不符，基址可能偏移，仍继续但请留意" 'Yellow'
}

$tbl.ToString('X') | Set-Content $cache -Encoding ASCII
Say-D ("已缓存到 {0}" -f $cache)

if ($VerifyOnly) { return }

# ---------- 5. 克隆 row 50 -> 目标行 ----------
Say ""
Say ("克隆 row 50 配方到 row {0}..." -f $TargetRow) 'Yellow'
$r2 = Drv-ReadBatch @(@{ Addr = $ra50; Len = 0x34 }, @{ Addr = $ra50; Len = 0x34 })
$rowBytes = if ($r2 -is [byte[]]) { $r2 } elseif ($r2 -and $null -ne $r2[0]) { $r2[0] } else { $null }
if (-not $rowBytes -or $rowBytes.Length -lt 0x34) { Say "  row 50 读取失败" 'Red'; return }

$raT = $tbl + [uint64]$TargetRow * [uint64]0x34
[void](Drv-WriteBatch @(@{ Addr = $raT; Bytes = $rowBytes }))
Start-Sleep -Milliseconds 400

$r3 = Drv-ReadBatch @(@{ Addr = $raT; Len = 0x34 }, @{ Addr = $raT; Len = 0x34 })
$bT = if ($r3 -is [byte[]]) { $r3 } elseif ($r3 -and $null -ne $r3[0]) { $r3[0] } else { $null }
if ($bT) {
    $bitsT = [BitConverter]::ToUInt32($bT, 0)
    Say ("  row {0} functionBits = 0x{1:X8}  {2}" -f $TargetRow, $bitsT, $(if ($bitsT -eq $bits50) { '✓ 与 row 50 一致' } else { '⚠ 不一致' })) 'Green'
    Say-D ("  颜色 = ({0:N2}, {1:N2}, {2:N2})" -f `
        [BitConverter]::ToSingle($bT, 4), [BitConverter]::ToSingle($bT, 8), [BitConverter]::ToSingle($bT, 0xC))
}

Say ""
Say "===== 就绪 =====" 'Cyan'
Say ("  context = {0}   表基址 0x{1:X}" -f $TargetRow, $tbl) 'Green'
Say "  下一步：双击 ctx-hl.cmd" 'Yellow'
