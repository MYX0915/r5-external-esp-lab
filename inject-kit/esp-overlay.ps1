<#
.SYNOPSIS
    外部 Overlay ESP：透明置顶窗口，直接绘制敌人方框

.DESCRIPTION
    原理
      不需要视矩阵。用三项数据即可投影：
        · 相机位置（驱动推送，camera_origin +0x1F78）
        · 视角 yaw / pitch（驱动推送）
        · 敌人世界坐标（实体 +0x7830）

      世界转屏幕：
        dYaw   = atan2(dy,dx) - camYaw        （归一化到 ±180）
        dPitch = -atan2(dz,horiz) - camPitch
        screenX = W/2 + tan(dYaw)   * (W/2) / tan(FovH/2)
        screenY = H/2 - tan(dPitch) * (H/2) / tan(FovH/2) / aspect
        方框高度 = (玩家高度 / 距离) * (H/2) / tan(FovV/2)

    Overlay
      WinForms 无边框窗口，TransparencyKey 抠掉背景色
      WS_EX_TRANSPARENT 穿透鼠标，WS_EX_TOPMOST 置顶
      每帧先 Clear 再重绘

.PARAMETER FovH
    水平 FOV（度）。Apex 默认 90（16:9）。画面偏移不准时先调这个。

.PARAMETER Fps
    目标帧率，默认 30

.PARAMETER MaxDist
    最大绘制距离（米），默认 400

.PARAMETER BoxH
    敌人高度（游戏单位），默认 72（约 1.83 米）

.PARAMETER ShowHealth
    是否画血条

.PARAMETER Debug
    左上角打印相机/敌人数量/帧耗时，用于校准

.EXAMPLE
    .\esp-overlay.cmd
    .\esp-overlay.ps1 -FovH 100
    .\esp-overlay.ps1 -FovH 90 -Fps 60 -MaxDist 200
#>
param(
    [double]$FovH = 90.0,
    [int]$Fps = 30,
    [double]$MaxDist = 400.0,
    [double]$BoxH = 72.0,
    [switch]$ShowHealth,
    [switch]$Debug
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

if (-not ('EspWin' -as [type])) {
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class EspWin {
    [StructLayout(LayoutKind.Sequential)]
    public struct RECT { public int Left, Top, Right, Bottom; }
    [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT r);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr after, int x, int y, int cx, int cy, uint flags);
    [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hWnd, int idx);
    [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr hWnd, int idx, int val);
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vk);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
    public const int GWL_EXSTYLE = -20;
    public const int WS_EX_LAYERED = 0x80000;
    public const int WS_EX_TRANSPARENT = 0x20;
    public const int WS_EX_TOOLWINDOW = 0x80;
    public const int WS_EX_NOACTIVATE = 0x08000000;
    public static readonly IntPtr HWND_TOPMOST = new IntPtr(-1);
    public const uint SWP_NOMOVE = 0x2;
    public const uint SWP_NOSIZE = 0x1;
    public const uint SWP_NOACTIVATE = 0x10;
}
'@
}

# ---------- 找游戏窗口 ----------
$proc = Get-Process r5apex_dx12 -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $proc) { Write-Host "游戏未运行" -ForegroundColor Red; return }
$hwnd = $proc.MainWindowHandle
if ($hwnd -eq [IntPtr]::Zero) {
    for ($i = 0; $i -lt 20 -and $hwnd -eq [IntPtr]::Zero; $i++) {
        Start-Sleep -Milliseconds 500
        $proc.Refresh()
        $hwnd = $proc.MainWindowHandle
    }
}
if ($hwnd -eq [IntPtr]::Zero) { Write-Host "拿不到游戏窗口句柄" -ForegroundColor Red; return }

$rc = New-Object EspWin+RECT
[void][EspWin]::GetWindowRect($hwnd, [ref]$rc)
$winW = $rc.Right - $rc.Left
$winH = $rc.Bottom - $rc.Top
Write-Host ("游戏窗口 {0}x{1}  @({2},{3})" -f $winW, $winH, $rc.Left, $rc.Top) -ForegroundColor Cyan

# ---------- 建 overlay ----------
$KEY = [System.Drawing.Color]::FromArgb(1, 2, 3)   # 用作透明键的特殊颜色

$form = New-Object System.Windows.Forms.Form
$form.FormBorderStyle = 'None'
$form.StartPosition = 'Manual'
$form.ShowInTaskbar = $false
$form.TopMost = $true
$form.BackColor = $KEY
$form.TransparencyKey = $KEY
$form.Location = New-Object System.Drawing.Point($rc.Left, $rc.Top)
$form.Size = New-Object System.Drawing.Size($winW, $winH)
$form.SetStyle([System.Windows.Forms.ControlStyles]::OptimizedDoubleBuffer, $true)
$form.SetStyle([System.Windows.Forms.ControlStyles]::AllPaintingInWmPaint, $true)
$form.Show()

# 穿透鼠标 + 不抢焦点
$ex = [EspWin]::GetWindowLong($form.Handle, [EspWin]::GWL_EXSTYLE)
$ex = $ex -bor [EspWin]::WS_EX_LAYERED -bor [EspWin]::WS_EX_TRANSPARENT -bor [EspWin]::WS_EX_TOOLWINDOW -bor [EspWin]::WS_EX_NOACTIVATE
[void][EspWin]::SetWindowLong($form.Handle, [EspWin]::GWL_EXSTYLE, $ex)

[void][EspWin]::SetWindowPos($form.Handle, [EspWin]::HWND_TOPMOST, 0, 0, 0, 0,
    ([EspWin]::SWP_NOMOVE -bor [EspWin]::SWP_NOSIZE -bor [EspWin]::SWP_NOACTIVATE))

$g = [System.Drawing.Graphics]::FromHwnd($form.Handle)

$penEnemy = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(0, 255, 80)), 2
$penFar   = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 200, 0)), 2
$penHp    = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(0, 255, 80)), 3
$penHpLow = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 60, 60)), 3
$brushDbg = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 255))
$fontDbg  = New-Object System.Drawing.Font 'Consolas', 10

Write-Host ""
Write-Host "Overlay 已启动。按 F8 退出。" -ForegroundColor Green
Write-Host ("  FOVh={0}  目标 {1} FPS  最大 {2} 米" -f $FovH, $Fps, $MaxDist) -ForegroundColor Gray
Write-Host ""

# 预计算投影系数（水平与垂直用同一个焦距，垂直按宽高比换算）
$fx = ($winW / 2.0) / [Math]::Tan(($FovH * [Math]::PI / 180.0) / 2.0)
$FovV = 2.0 * [Math]::ATan([Math]::Tan(($FovH * [Math]::PI / 180.0) / 2.0) * ($winH / $winW))
$fy = ($winH / 2.0) / [Math]::Tan($FovV / 2.0)

$mb = Drv-ModuleBase
$vt = [uint64]0
$enemyList = @()
$lastResolve = [DateTime]::MinValue
$interval = [int](1000.0 / $Fps)
$frame = 0
$fpsReal = 0.0
$sw = [Diagnostics.Stopwatch]::StartNew()

try {
    while ($true) {
        if (([EspWin]::GetAsyncKeyState(0x77)) -ne 0) { break }   # F8

        $loopStart = [Diagnostics.Stopwatch]::StartNew()

        # 每 2 秒重新枚举一次实体（处理新出生/死亡）
        if (([DateTime]::Now - $lastResolve).TotalSeconds -gt 2.0) {
            $lastResolve = [DateTime]::Now
            $fl = $null
            Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
            Send-Req "findlocal`r`n" | Out-Null
            Start-Sleep -Milliseconds 120
            $fl = Get-Content 'C:\ProgramData\sc_findlocal.txt' -Encoding UTF8 -ErrorAction SilentlyContinue |
                  Where-Object { $_ -match '^idx=' } | Select-Object -First 1
            if ($fl -match 'idx=(\d+) inst=0x([0-9A-F]+) ser=(\d+) hp=(\d+) team=(\d+)') {
                $li = [Convert]::ToUInt64($Matches[2], 16)
                $lt = [int]$Matches[5]
                if (-not $vt) {
                    $vtm = Game-ReadVtables -Ents @([PSCustomObject]@{ Inst = $li; Idx = [int]$Matches[1]; Serial = [int]$Matches[3] })
                    if ($vtm -and $null -ne $vtm[$li]) { $vt = $vtm[$li] }
                }
                if ($vt) {
                    $all = Game-AllEntities -ModBase $mb -ArrSize 0x200000
                    if ($all -and $all.Count -gt 0) {
                        $pl = Game-EntitiesByVtable -Ents $all -Vtable $vt
                        if ($pl -and $pl.Count -gt 0) {
                            $fld = Game-ReadFields -Ents $pl
                            $tmp = @()
                            foreach ($k in $fld.Keys) {
                                if ($k -eq $li) { continue }
                                $e = $fld[$k]
                                if ($e.Hp -le 0 -or $e.Hp -gt 300) { continue }
                                if ($e.Team -lt 1 -or $e.Team -gt 60) { continue }
                                if ($e.Team -eq $lt) { continue }
                                $tmp += [PSCustomObject]@{ Inst = $k; Team = $e.Team; MaxHp = 100 }
                            }
                            if ($tmp.Count -gt 0) { $enemyList = $tmp }
                        }
                    }
                }
            }
        }

        # 取相机
        $ang = Drv-Angle
        if (-not $ang -or -not $ang.HasCam) {
            $g.Clear($KEY)
            Start-Sleep -Milliseconds $interval
            continue
        }

        # 批量读所有敌人的 hp + 坐标
        $ops = @()
        foreach ($e in $enemyList) {
            $ops += @{ Addr = $e.Inst + 0x330;  Len = 4 }    # m_iHealth
            $ops += @{ Addr = $e.Inst + 0x7830; Len = 12 }   # m_vecAbsOrigin
        }
        $res = @()
        if ($ops.Count -gt 0) {
            for ($k = 0; $k -lt $ops.Count; $k += 120) {
                $end = [Math]::Min($k + 119, $ops.Count - 1)
                $part = Drv-ReadBatch $ops[$k..$end]
                if ($part -and -not ($part -is [byte[]])) { $res += $part }
            }
        }

        $g.Clear($KEY)
        $drawn = 0

        if ($res.Count -ge $enemyList.Count * 2) {
            for ($i = 0; $i -lt $enemyList.Count; $i++) {
                $hpRaw = $res[$i * 2]
                $orRaw = $res[$i * 2 + 1]
                if ($null -eq $hpRaw -or $null -eq $orRaw) { continue }
                if ($hpRaw.Length -lt 4 -or $orRaw.Length -lt 12) { continue }

                $hp = [BitConverter]::ToInt32([byte[]]$hpRaw, 0)
                if ($hp -le 0 -or $hp -gt 300) { continue }
                $ob = [byte[]]$orRaw
                $ex = [BitConverter]::ToSingle($ob, 0)
                $ey = [BitConverter]::ToSingle($ob, 4)
                $ez = [BitConverter]::ToSingle($ob, 8)
                if ($ex -eq 0 -and $ey -eq 0) { continue }

                $dx = $ex - $ang.CamX
                $dy = $ey - $ang.CamY
                $dz = $ez - $ang.CamZ
                $horiz = [Math]::Sqrt($dx * $dx + $dy * $dy)
                if ($horiz -lt 1.0) { continue }
                $dist = [Math]::Sqrt($dx * $dx + $dy * $dy + $dz * $dz)
                $distM = $dist / 39.37
                if ($distM -gt $MaxDist) { continue }

                $tYaw = [Math]::Atan2($dy, $dx) * 180.0 / [Math]::PI
                $tPitch = -[Math]::Atan2($dz, $horiz) * 180.0 / [Math]::PI

                $dYaw = $tYaw - $ang.Yaw
                while ($dYaw -gt 180.0) { $dYaw -= 360.0 }
                while ($dYaw -lt -180.0) { $dYaw += 360.0 }
                $dPitch = $tPitch - $ang.Pitch

                # 屏幕外剔除
                if ([Math]::Abs($dYaw) -gt ($FovH / 2.0 + 10)) { continue }

                $sx = ($winW / 2.0) + [Math]::Tan($dYaw * [Math]::PI / 180.0) * $fx
                $sy = ($winH / 2.0) - [Math]::Tan($dPitch * [Math]::PI / 180.0) * $fy

                # 方框尺寸
                $boxHpx = ($BoxH / $dist) * $fy
                if ($boxHpx -lt 4 -or $boxHpx -gt $winH * 2) { continue }
                $boxWpx = $boxHpx * 0.45

                $x0 = $sx - $boxWpx / 2.0
                $y0 = $sy - $boxHpx / 2.0
                if ($x0 -gt $winW -or ($x0 + $boxWpx) -lt 0) { continue }
                if ($y0 -gt $winH -or ($y0 + $boxHpx) -lt 0) { continue }

                $pen = if ($distM -lt 100) { $penEnemy } else { $penFar }
                $g.DrawRectangle($pen, [single]$x0, [single]$y0, [single]$boxWpx, [single]$boxHpx)

                if ($ShowHealth) {
                    $hpH = $boxHpx * [Math]::Min(1.0, ($hp / 100.0))
                    $ph = if ($hp -gt 40) { $penHp } else { $penHpLow }
                    $g.DrawLine($ph, [single]($x0 - 4), [single]($y0 + $boxHpx), [single]($x0 - 4), [single]($y0 + $boxHpx - $hpH))
                }
                $drawn++
            }
        }

        if ($Debug) {
            $loopStart.Stop()
            $frame++
            if ($sw.Elapsed.TotalSeconds -gt 1.0) {
                $fpsReal = $frame / $sw.Elapsed.TotalSeconds
                $frame = 0
                $sw.Restart()
            }
            $txt = ("fps={0:N0}  enemies={1}  drawn={2}  yaw={3:N1} pitch={4:N1}  cam=({5:N0},{6:N0},{7:N0})  loop={8}ms" -f `
                $fpsReal, $enemyList.Count, $drawn, $ang.Yaw, $ang.Pitch, $ang.CamX, $ang.CamY, $ang.CamZ, $loopStart.ElapsedMilliseconds)
            $g.DrawString($txt, $fontDbg, $brushDbg, 10, 10)
        }

        $el = [int]$interval - [int]$loopStart.ElapsedMilliseconds
        if ($el -gt 0) { Start-Sleep -Milliseconds $el }
    }
} finally {
    $g.Dispose()
    $form.Close()
    $form.Dispose()
    Write-Host "Overlay 已关闭" -ForegroundColor Yellow
}
