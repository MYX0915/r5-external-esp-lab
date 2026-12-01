<#
.SYNOPSIS
    SkyNade 自动抬角（独立运行，不需要 overlay）

.DESCRIPTION
    读取本地玩家视角 pitch，用固定引信时间反解发射仰角，
    通过鼠标注入把视角抬到目标角度。

    公式（复用旧 overlay 实现）：
        A = D / t
        B = (dh + 0.5*g*t^2) / t
        reqV = sqrt(A^2 + B^2)
        base = atan2(B, A)        -> 发射仰角
        targetPitch = -base        (Apex: 向上为负)

    鼠标灵敏度自动标定。

.EXAMPLE
    .\nade-aim.ps1 -TargetX -6464 -TargetY 512 -TargetZ -21.85

.EXAMPLE
    .\nade-aim.ps1 -TargetX -6464 -TargetY 512 -TargetZ -21.85 -V0 1330 -Fuse 3
#>
param(
    [double]$TargetX = 0,
    [double]$TargetY = 0,
    [double]$TargetZ = 0,

    [string]$LocalInst = '',

    [double]$V0   = 1330,
    [double]$G    = 785,
    [double]$Fuse = 3.0,

    [double]$ToleranceDeg = 0.4,
    [double]$MaxPxPerTick = 60.0,
    [int]$MaxIterations   = 300,
    [int]$PollMs          = 90
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')

if (-not ('NadeMouse' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class NadeMouse {
    [DllImport("user32.dll")] public static extern void mouse_event(uint f, int dx, int dy, uint d, IntPtr e);
    public static void Move(int dx, int dy) { mouse_event(0x0001, dx, dy, 0, IntPtr.Zero); }
}
'@
}

$script:LOG = 'C:\ProgramData\kmaplog.txt'
$LOG = $script:LOG

# ---------------- 从日志取一行匹配 ----------------
function Find-LogMatch([string]$pattern, [int]$tail = 800) {
    $lines = Get-Content $LOG -Tail $tail -ErrorAction SilentlyContinue
    return ($lines | Where-Object { $_ -match $pattern } | Select-Object -Last 1)
}

# ---------------- 读取实时 pitch / yaw（一次 p 调用读 8 字节）----------------
function Get-ViewAngles([uint64]$inst) {
    # p 命令格式: "first8=40 XX XX XX XX XX XX XX"  0x40 是标记，后面 7 字节是数据
    # pitch(+0x1F84) = 前 4 字节，小端
    $addr = ($inst + 0x1F84).ToString('X')
    $before = (Get-Content $script:LOG -ErrorAction SilentlyContinue).Count
    Send-Req ("p 0x" + $addr + "`r`n") | Out-Null
    for ($i = 0; $i -lt 15; $i++) {
        Start-Sleep -Milliseconds 40
        $new = (Get-Content $script:LOG -ErrorAction SilentlyContinue) | Select-Object -Skip $before
        $hit = $new | Where-Object { $_ -match ('probe 0x' + $addr) } | Select-Object -Last 1
        if ($hit) {
            if ($hit -match 'first8=(.+)$') {
                $tok = ($Matches[1].Trim() -split '\s+')
                if ($tok.Count -ge 5 -and $tok[0] -eq '40') {
                    $d0 = [Convert]::ToUInt32(($tok[4] + $tok[3] + $tok[2] + $tok[1]), 16)
                    $pitch = [BitConverter]::ToSingle([BitConverter]::GetBytes([uint32]$d0), 0)
                    return [PSCustomObject]@{ Pitch = $pitch; Yaw = 0.0 }
                }
            }
            return $null
        }
    }
    return $null
}

# ---------------- 主流程 ----------------
Write-Host "===== SkyNade 自动抬角 =====" -ForegroundColor Cyan
Write-Host ("v0={0}  g={1}  fuse={2}s  容差={3}deg" -f $V0, $G, $Fuse, $ToleranceDeg)
Write-Host ""

# 本地玩家实体
if (-not $LocalInst) {
    $ln = Find-LogMatch 'esp tick ok=1 inst=0x([0-9A-F]+)'
    if ($ln -and $ln -match 'inst=0x([0-9A-F]+)') { $LocalInst = $Matches[1] }
}
if (-not $LocalInst) { Write-Host "✗ 找不到本地玩家实体，请用 -LocalInst 指定" -ForegroundColor Red; exit 1 }
$inst = [Convert]::ToUInt64(($LocalInst -replace '^0[xX]', ''), 16)
Write-Host ("本地玩家实体: 0x{0:X}" -f $inst)

# 玩家相机位置
# cam 优先从 findlocal 的实时输出读（日志会滞后最多 2 秒）
$cx = 0; $cy = 0; $cz = 0
$got = $false
if (Test-Path 'C:\ProgramData\sc_findlocal.txt') {
    $fl = Get-Content 'C:\ProgramData\sc_findlocal.txt' -Encoding UTF8 -ErrorAction SilentlyContinue |
          Where-Object { $_ -match '^idx=' -and $_ -match 'cam=\(' } | Select-Object -First 1
    if ($fl -and $fl -match 'cam=\(([-\d.]+),([-\d.]+),([-\d.]+)\)') {
        $cx = [double]$Matches[1]; $cy = [double]$Matches[2]; $cz = [double]$Matches[3]
        $got = $true
    }
}
if (-not $got) {
    $camLn = Find-LogMatch 'esp tick ok=1.*cam=\(([-\d.]+),([-\d.]+),([-\d.]+)\)'
    if ($camLn -match 'cam=\(([-\d.]+),([-\d.]+),([-\d.]+)\)') {
        $cx = [double]$Matches[1]; $cy = [double]$Matches[2]; $cz = [double]$Matches[3]
        $got = $true
    }
}
if (-not $got) { Write-Host "✗ 无法读取相机坐标" -ForegroundColor Red; exit 1 }
Write-Host ("相机位置: ({0:N0}, {1:N0}, {2:N0})" -f $cx, $cy, $cz)

# 初始视角
$st = Get-ViewAngles $inst
if (-not $st) { Write-Host "✗ 读取视角失败" -ForegroundColor Red; exit 1 }
Write-Host ("初始视角: pitch={0:N1}  yaw={1:N1}" -f $st.Pitch, $st.Yaw)

# 解算
$dx = $TargetX - $cx
$dy = $TargetY - $cy
$dz = $TargetZ - $cz
$D = [math]::Sqrt($dx * $dx + $dy * $dy)
$halfGt2 = 0.5 * $G * $Fuse * $Fuse
$A = $D / $Fuse
$B = ($dz + $halfGt2) / $Fuse
$reqV = [math]::Sqrt($A * $A + $B * $B)
$base = [math]::Atan2($B, $A) * 180.0 / [math]::PI
$maxRange = [math]::Sqrt([math]::Max(0.0, $V0 * $V0 - 0.25 * $G * $G * $Fuse * $Fuse)) * $Fuse

Write-Host ""
Write-Host ("水平距离: {0:N0} 单位 ({1:N1} 米)" -f $D, ($D / 39.37))
Write-Host ("高度差:   {0:N0} 单位" -f $dz)
Write-Host ("需求初速: {0:N0}   当前 v0={1}   理论最大 {2:N0} 单位" -f $reqV, $V0, $maxRange)
if ($reqV -gt ($V0 + 0.1)) {
    Write-Host ("✗ 超出射程：需要 {0:N0}，只有 {1}" -f $reqV, $V0) -ForegroundColor Red
    exit 1
}
$targetPitch = -$base
Write-Host ("目标仰角: {0:N1}°   （Apex 向上为负）" -f $targetPitch) -ForegroundColor Green
Write-Host ""
Write-Host "开始自动抬角（Ctrl+C 中止）..." -ForegroundColor Yellow

$pxPerDeg = 20.0
$prevPitch = $null
$prevPx = 0
$iter = 0
$done = $false

while ($iter -lt $MaxIterations) {
    $iter++
    $s = Get-ViewAngles $inst
    if (-not $s) { Start-Sleep -Milliseconds $PollMs; continue }

    $diff = $targetPitch - $s.Pitch
    if ([math]::Abs($diff) -le $ToleranceDeg) {
        Write-Host ("`n✓ 到位：当前 {0:N2}° / 目标 {1:N2}° （{2} 次迭代，灵敏度 {3:N1} px/deg）" -f $s.Pitch, $targetPitch, $iter, $pxPerDeg) -ForegroundColor Green
        $done = $true
        break
    }

    if ($null -ne $prevPitch -and $prevPx -ne 0) {
        $dp = $s.Pitch - $prevPitch
        if ([math]::Abs($dp) -gt 0.08 -and [math]::Abs($dp) -lt 60) {
            $est = [math]::Abs([double]$prevPx) / [math]::Abs($dp)
            if ($est -gt 0.5 -and $est -lt 500) { $pxPerDeg = $pxPerDeg * 0.75 + $est * 0.25 }
        }
    }

    $px = $diff * $pxPerDeg
    if ($px -gt $MaxPxPerTick)  { $px = $MaxPxPerTick }
    if ($px -lt -$MaxPxPerTick) { $px = -$MaxPxPerTick }
    if ([math]::Abs($px) -lt 1) { $px = if ($px -gt 0) { 1 } else { -1 } }
    $pxInt = [int][math]::Round($px)

    [NadeMouse]::Move(0, $pxInt)

    $prevPitch = $s.Pitch
    $prevPx = $pxInt

    if (($iter % 5) -eq 0) {
        Write-Host ("  {0,3}: 当前 {1,8:N2}°  目标 {2,8:N2}°  差 {3,7:N2}°  灵敏度 {4:N1} px/deg" -f $iter, $s.Pitch, $targetPitch, $diff, $pxPerDeg)
    }
    Start-Sleep -Milliseconds $PollMs
}

if (-not $done) {
    $s = Get-ViewAngles $inst
    if ($s) { Write-Host ("`n未收敛：当前 {0:N2}° / 目标 {1:N2}°" -f $s.Pitch, $targetPitch) -ForegroundColor Yellow }
}
