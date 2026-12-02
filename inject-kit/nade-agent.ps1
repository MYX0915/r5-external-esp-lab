<#
.SYNOPSIS
    手雷自动抬角 · 高速版（C 代理瞄准）

.DESCRIPTION
    分工：
      PowerShell（本脚本）  选目标、算目标仰角、写 sc_target.txt
      naim.exe（C 程序）    读推送视角、闭环驱动鼠标、检测热键

    分工的原因：
      PowerShell 循环只有 30~50Hz，注入步长大会出现「跳一下停一下」
      C 程序能跑 300~500Hz，单步 1~6px，视觉上完全连续

    必须先启动 naim.exe（本脚本会自动拉起）。

.PARAMETER V0
    投掷初速，默认 1330

.PARAMETER Fuse
    引信秒数，默认 3.0

.PARAMETER LaunchOffset
    出手点相对相机的水平前移，默认 40 单位（约 1 米）

.PARAMETER MaxStepPx
    单次注入最大像素，默认 6（越小越平滑，收敛越慢）

.EXAMPLE
    .\nade-agent.ps1
#>
param(
    [double]$V0 = 1330,
    [double]$G  = 785,
    [double]$Fuse = 3.0,
    [double]$LaunchOffset = 40.0,

    [double]$PxPerDeg = 18.2,
    [double]$MaxStepPx = 30.0,

    [double]$MaxAimOffsetDeg = 35.0,
    [int]$RefreshSec = 8,
    [int]$DurationSec = 0
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')
. (Join-Path $here 'sc-send.ps1')

$TGT = 'C:\ProgramData\sc_target.txt'
$EXE = Join-Path $here 'bin\naim.exe'

# 驱动的自动扫描每次 160 秒独占请求循环，先停掉
Send-Req "glowoff`r`n" | Out-Null
Start-Sleep -Milliseconds 500

if (-not ('AgentKey' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class AgentKey {
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vk);
    public static bool Down(int vk) { return (GetAsyncKeyState(vk) & 0x8000) != 0; }
}
'@
}

Write-Host "===== 手雷自动抬角 · 高速版 =====" -ForegroundColor Cyan
Write-Host ("v0={0}  fuse={1}s  出手偏移={2}u  单步上限={3}px" -f $V0, $Fuse, $LaunchOffset, $MaxStepPx)

# ---------- 启动 C 代理 ----------
$naim = Get-Process naim -EA SilentlyContinue
if (-not $naim) {
    if (-not (Test-Path $EXE)) {
        Write-Host "✗ 找不到 bin\naim.exe，请先运行 build-naim.cmd" -ForegroundColor Red
        return
    }
    Start-Process -FilePath $EXE -ArgumentList @($PxPerDeg.ToString([System.Globalization.CultureInfo]::InvariantCulture),
                                                 $MaxStepPx.ToString([System.Globalization.CultureInfo]::InvariantCulture)) `
                  -WindowStyle Minimized | Out-Null
    Start-Sleep -Milliseconds 600
    Write-Host "  已启动 naim.exe" -ForegroundColor Green
} else {
    Write-Host "  naim.exe 已在运行 PID=$($naim.Id)" -ForegroundColor Green
}

# ---------- 位置与目标 ----------
$mb = Drv-ModuleBase
if ($mb -eq 0) {
    $l = Get-Content $script:DRV_LOG -EA SilentlyContinue | Where-Object { $_ -match 'module=0x([0-9A-F]+)' } | Select-Object -Last 1
    if ($l -match 'module=0x([0-9A-F]+)') { $mb = [Convert]::ToUInt64($Matches[1], 16) }
}
if ($mb -eq 0) { Write-Host "✗ 取不到模块基址（驱动未加载？）" -ForegroundColor Red; return }
Write-Host ("  模块基址: 0x{0:X}" -f $mb)

Write-Host "  刷新假人列表..." -ForegroundColor Yellow
Remove-Item C:\ProgramData\sc_findteam.txt -Force -EA SilentlyContinue
Send-Req "findteam 97`r`n" | Out-Null
Start-Sleep -Seconds 8

function Get-Dummies {
    $list = @()
    $p = 'C:\ProgramData\sc_findteam.txt'
    if (-not (Test-Path $p)) { return ,$list }
    foreach ($l in (Get-Content $p -Encoding UTF8 -EA SilentlyContinue)) {
        if ($l -match 'idx=(\d+).*inst=0x([0-9A-F]+).*hp=(\d+).*pos=\(([-\d.]+),([-\d.]+),([-\d.]+)\)') {
            $hp = [int]$Matches[3]
            if ($hp -le 0 -or $hp -gt 200) { continue }
            $list += [PSCustomObject]@{
                Idx = [int]$Matches[1]; Inst = $Matches[2]
                X = [double]$Matches[4]; Y = [double]$Matches[5]; Z = [double]$Matches[6]
            }
        }
    }
    return ,$list
}

$dummies = Get-Dummies
Write-Host ("  假人: {0} 个" -f $dummies.Count) -ForegroundColor Green

function Norm180([double]$a) {
    while ($a -gt 180)  { $a -= 360 }
    while ($a -lt -180) { $a += 360 }
    return $a
}

function Solve-Nade([double]$camX, [double]$camY, [double]$camZ,
                    [double]$tx, [double]$ty, [double]$tz) {
    $dx = $tx - $camX; $dy = $ty - $camY; $dz = $tz - $camZ
    $D = [math]::Sqrt($dx * $dx + $dy * $dy) - $LaunchOffset
    if ($D -lt 1) { $D = 1 }
    $A = $D / $Fuse
    $B = ($dz + 0.5 * $G * $Fuse * $Fuse) / $Fuse
    $reqV = [math]::Sqrt($A * $A + $B * $B)
    if ($reqV -gt ($V0 + 0.1)) { return $null }
    $base = [math]::Atan2($B, $A) * 180.0 / [math]::PI
    return [PSCustomObject]@{ Pitch = -$base; Dist = $D; Dz = $dz; ReqV = $reqV }
}

Write-Host ""
Write-Host "就绪。准星对准目标 → 按住 Shift+左键 → 松开投掷。" -ForegroundColor Yellow
Write-Host "Ctrl+C 退出。" -ForegroundColor DarkGray
Write-Host ""

$active = $false
$lockedName = ''
$lastRefresh = Get-Date
$startAt = Get-Date
$rounds = 0
$lastCamX = 0.0
$lastCamY = 0.0
$gameMissing = $false

# 重新解析模块基址（游戏重启后模块基址会变）
function Resolve-ModBase {
    $m = Drv-ModuleBase
    if ($m -ne 0) { return $m }
    $l = Get-Content $script:DRV_LOG -EA SilentlyContinue | Where-Object { $_ -match 'module=0x([0-9A-F]+)' } | Select-Object -Last 1
    if ($l -match 'module=0x([0-9A-F]+)') { return [Convert]::ToUInt64($Matches[1], 16) }
    return [uint64]0
}

while ($true) {
    if ($DurationSec -gt 0 -and ((Get-Date) - $startAt).TotalSeconds -ge $DurationSec) {
        Write-Host "`n到时退出" -ForegroundColor DarkGray
        break
    }
    $rounds++

    if (((Get-Date) - $lastRefresh).TotalSeconds -ge $RefreshSec) {
        # 每轮重新解析模块基址（游戏重启后会变）
        $mbNow = Resolve-ModBase
        if ($mbNow -eq 0) {
            if (-not $gameMissing) { Write-Host "  游戏未运行，等待..." -ForegroundColor DarkGray; $gameMissing = $true }
            $dummies = @()
            Start-Sleep -Seconds 1
            continue
        }
        $mb = $mbNow
        if ($gameMissing) { Write-Host "  游戏已就绪，重新扫描假人" -ForegroundColor Green; $gameMissing = $false }

        # 摄像机大幅跳变（换图 / 新开一局）或列表为空 -> 重新扫假人
        $jump = 9999.0
        $ang0 = Drv-Angle
        if ($ang0 -and $ang0.HasCam) {
            $ddx = $ang0.CamX - $lastCamX
            $ddy = $ang0.CamY - $lastCamY
            $jump = [math]::Sqrt($ddx * $ddx + $ddy * $ddy)
            $lastCamX = $ang0.CamX
            $lastCamY = $ang0.CamY
        }
        if ($jump -gt 5000.0 -or $dummies.Count -eq 0) {
            Write-Host ("  重新扫描假人（摄像机跳变 {0:F0}）..." -f $jump) -ForegroundColor Yellow
            Remove-Item C:\ProgramData\sc_findteam.txt -Force -EA SilentlyContinue
            Send-Req "glowoff`r`n" | Out-Null
            Start-Sleep -Milliseconds 400
            Send-Req "findteam 97`r`n" | Out-Null
            Start-Sleep -Seconds 8
        }
        $fresh = Get-Dummies
        if ($fresh.Count -gt 0) { $dummies = $fresh }
        $lastRefresh = Get-Date
    }

    $shift = [AgentKey]::Down(0x10)
    $lmb   = [AgentKey]::Down(0x01)

    if (-not ($shift -and $lmb)) {
        if ($active) {
            Remove-Item $TGT -Force -EA SilentlyContinue
            Write-Host "  松开" -ForegroundColor DarkGray
            $active = $false
        }
        Start-Sleep -Milliseconds 25
        continue
    }

    if (-not $active) {
        $a = Drv-Angle
        if (-not $a -or -not $a.HasCam) {
            Write-Host "  ⚠ 推送无相机坐标（驱动版本旧或未进对局）" -ForegroundColor DarkYellow
            Start-Sleep -Milliseconds 100
            continue
        }

        $best = $null; $bestOff = 1e9
        foreach ($d in $dummies) {
            $s = Solve-Nade $a.CamX $a.CamY $a.CamZ $d.X $d.Y $d.Z
            if (-not $s) { continue }
            $brg = [math]::Atan2(($d.Y - $a.CamY), ($d.X - $a.CamX)) * 180.0 / [math]::PI
            $off = [math]::Abs((Norm180 ($brg - $a.Yaw)))
            if ($off -lt $bestOff) { $bestOff = $off; $best = [PSCustomObject]@{ D = $d; S = $s; Off = $off } }
        }

        if (-not $best -or $best.Off -gt $MaxAimOffsetDeg) {
            Write-Host ("  ⚠ 准星未对准（最近偏差 {0:N0}°）" -f $bestOff) -ForegroundColor DarkYellow
            Start-Sleep -Milliseconds 150
            continue
        }

        $inv = [System.Globalization.CultureInfo]::InvariantCulture
        $txt = [string]::Format($inv, "{0:F4}`n{1:F4}`n{2:F4}`n", $best.S.Pitch, $PxPerDeg, $MaxStepPx)
        [IO.File]::WriteAllText($TGT, $txt)

        $lockedName = ("idx={0} 偏差{1:N0}° {2:N1}m" -f $best.D.Idx, $best.Off, ($best.S.Dist / 39.37))
        Write-Host ("  锁定 {0}  →  目标 pitch {1:N1}°" -f $lockedName, $best.S.Pitch) -ForegroundColor Cyan
        $active = $true
    }

    Start-Sleep -Milliseconds 40
}

Remove-Item $TGT -Force -EA SilentlyContinue
Write-Host ("共 $rounds 轮") -ForegroundColor DarkGray
