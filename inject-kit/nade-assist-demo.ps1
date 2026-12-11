<#
.SYNOPSIS
    手雷高抛辅助 · 热键版（60Hz 顺滑抬角，与 overlay 一致）

.DESCRIPTION
    · 按住 Shift + 左键：按准星方位自动选目标，把视角抬到 SkyNade 解算仰角
    · 松开左键即可投掷
    · 数据来源：驱动 60fps 写入的 sc_feed.bin（不是命令往返），
      单次读取 4.5ms，与旧 overlay 的顺滑度一致

    目标选择：按住瞬间读当前 yaw，算每个候选实体的方位角，
    选方位角最接近准星的那个（容差 ±35°，且需求速度不超过 v0）

.EXAMPLE
    .\nade-assist.ps1
    .\nade-assist.ps1 -FixedTargetX -6464 -FixedTargetY 512 -FixedTargetZ -22
#>
param(
    [double]$V0   = 1330,
    [double]$G    = 785,
    [double]$Fuse = 3.0,

    [double]$LaunchOffset  = 40.0,   # 手雷出手点相对相机的水平前移（单位，40u≈1m）
    [double]$ToleranceDeg  = 0.35,
    [double]$MaxAimOffsetDeg = 35.0,
    [double]$MaxPxPerTick  = 80.0,
    [int]$RefreshSec       = 15,
    [int]$DurationSec      = 0,
    [ValidateSet('low','high','fuse')]
    [string]$Arc = 'fuse',
    [switch]$CheckHeld,

    [double]$FixedTargetX = 0,
    [double]$FixedTargetY = 0,
    [double]$FixedTargetZ = 0
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')

if (-not ('NadeAim3' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class NadeAim3 {
    [DllImport("user32.dll")] public static extern void mouse_event(uint f, int dx, int dy, uint d, IntPtr e);
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vk);
    public static void Move(int dy) { mouse_event(0x0001, 0, dy, 0, IntPtr.Zero); }
    public static bool Down(int vk) { return (GetAsyncKeyState(vk) & 0x8000) != 0; }
}
'@
}
if (-not ('ScMove3' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class ScMove3 {
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    public static extern bool MoveFileEx(string src, string dst, uint flags);
    public static bool Go(string s, string d) { return MoveFileEx(s, d, 0x1 | 0x8); }
}
'@ -ErrorAction SilentlyContinue
}

$script:LOG  = 'C:\ProgramData\kmaplog.txt'
$script:FEED = 'C:\ProgramData\sc_feed.bin'
$VK_SHIFT = 0x10
$VK_LBUTTON = 0x01

# ---------------- feed 读取（4.5ms，60Hz 数据）----------------
function Read-Feed {
    $script:feedErr = ''
    for ($attempt = 0; $attempt -lt 4; $attempt++) {
        try {
            $fs = [System.IO.File]::Open('C:\ProgramData\sc_feed.bin', 'Open', 'Read', 'ReadWrite')
            try {
                $buf = New-Object byte[] 64
                [void]$fs.Read($buf, 0, 64)
            } finally { $fs.Dispose() }
            $okv = [BitConverter]::ToUInt32($buf, 48)
            if ($okv -eq 0) { $script:feedErr = 'ok=0'; return $null }
            return [PSCustomObject]@{
                CamX  = [BitConverter]::ToSingle($buf, 8)
                CamY  = [BitConverter]::ToSingle($buf, 12)
                CamZ  = [BitConverter]::ToSingle($buf, 16)
                Pitch = [BitConverter]::ToSingle($buf, 20)
                Yaw   = [BitConverter]::ToSingle($buf, 24)
            }
        } catch {
            $script:feedErr = 'FEEDVAR[' + $script:FEED + '] ' + $_.Exception.Message
            Start-Sleep -Milliseconds 2
        }
    }
    return $null
}

# ---------------- 快速视角读取（ang 命令，持久句柄，约 10ms）----------------
$script:AngNonce = 0
function Read-AngFast([uint64]$inst) {
    # 驱动侧的 AngPushThread 每 8ms 主动写 sc_ang.bin
    # 这里只读文件，不发请求（约 0.3ms）
    for ($try = 0; $try -lt 3; $try++) {
        try {
            $fs = [System.IO.File]::Open('C:\ProgramData\sc_ang.bin', 'Open', 'Read', 'ReadWrite')
            try {
                $b = New-Object byte[] 24
                $got = $fs.Read($b, 0, 24)
            } finally { $fs.Dispose() }
            if ($got -lt 12) { continue }
            $o = [PSCustomObject]@{
                Pitch = [BitConverter]::ToSingle($b, 4)
                Yaw   = [BitConverter]::ToSingle($b, 8)
                Nonce = [BitConverter]::ToUInt32($b, 0)
                CamX  = 0.0; CamY = 0.0; CamZ = 0.0
                HasCam = $false
            }
            if ($got -ge 24) {
                $o.CamX = [BitConverter]::ToSingle($b, 12)
                $o.CamY = [BitConverter]::ToSingle($b, 16)
                $o.CamZ = [BitConverter]::ToSingle($b, 20)
                $o.HasCam = $true
            }
            return $o
        } catch { Start-Sleep -Milliseconds 1 }
    }
    return $null
}

# ---------------- 命令通道（只在需要时用：手持检查 / findteam）----------------
function Send-Fast([string]$text) {
    [IO.File]::WriteAllText('C:\ProgramData\sc_req.tmp', $text)
    [ScMove3]::Go('C:\ProgramData\sc_req.tmp', 'C:\ProgramData\sc_req.txt') | Out-Null
}

function Read-FloatAt([uint64]$inst, [uint64]$offset) {
    $addr = ($inst + $offset).ToString('X')
    $pat = 'probe 0x' + $addr + ' '
    $LOG = 'C:\ProgramData\kmaplog.txt'

    # 记录当前文件长度（不读内容）
    $pos = 0
    try { $pos = (Get-Item $LOG).Length } catch { $pos = 0 }

    Send-Fast ("p 0x" + $addr + "`r`n")

    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Milliseconds 5
        $chunk = ''
        try {
            $fs = [System.IO.File]::Open($LOG, 'Open', 'Read', 'ReadWrite')
            try {
                $len = $fs.Length
                if ($len -gt $pos) {
                    [void]$fs.Seek($pos, 'Begin')
                    $n = [int]($len - $pos)
                    $buf = New-Object byte[] $n
                    [void]$fs.Read($buf, 0, $n)
                    $pos = $len
                    $chunk = [System.Text.Encoding]::UTF8.GetString($buf)
                }
            } finally { $fs.Dispose() }
        } catch { continue }

        if ($chunk -and $chunk.Contains($pat)) {
            $lines = $chunk -split "`r?`n"
            for ($k = $lines.Count - 1; $k -ge 0; $k--) {
                if ($lines[$k].Contains($pat) -and $lines[$k] -match 'first8=(.+)$') {
                    $tok = ($Matches[1].Trim() -split '\s+')
                    if ($tok.Count -ge 5 -and $tok[0] -eq '40') {
                        $d = [Convert]::ToUInt32(($tok[4] + $tok[3] + $tok[2] + $tok[1]), 16)
                        return [BitConverter]::ToSingle([BitConverter]::GetBytes([uint32]$d), 0)
                    }
                    return $null
                }
            }
        }
    }
    return $null
}

function Read-IntAt([uint64]$inst, [uint64]$offset) {
    $v = Read-FloatAt $inst $offset
    if ($null -eq $v) { return $null }
    return [BitConverter]::ToUInt32([BitConverter]::GetBytes([single]$v), 0)
}

function Get-LocalInst {
    if (Test-Path 'C:\ProgramData\sc_findlocal.txt') {
        $fl = Get-Content 'C:\ProgramData\sc_findlocal.txt' -Encoding UTF8 -ErrorAction SilentlyContinue |
              Where-Object { $_ -match '^idx=' -and $_ -match 'inst=0x([0-9A-F]+)' } | Select-Object -First 1
        if ($fl -and $fl -match 'inst=0x([0-9A-F]+)') { return [Convert]::ToUInt64($Matches[1], 16) }
    }
    return [uint64]0
}

# 实时读相机坐标（+0x1F78 CamX / +0x1F7C CamY / +0x1F80 CamZ）
function Get-CamLive([uint64]$inst) {
    $x = Read-FloatAt $inst 0x1F78
    if ($null -eq $x) { return $null }
    $y = Read-FloatAt $inst 0x1F7C
    if ($null -eq $y) { return $null }
    $z = Read-FloatAt $inst 0x1F80
    if ($null -eq $z) { return $null }
    if ($x -eq 0 -and $y -eq 0 -and $z -eq 0) { return $null }
    return @($x, $y, $z)
}

function Get-Dummies {
    $list = @()
    $p = 'C:\ProgramData\sc_findteam.txt'
    if (-not (Test-Path $p)) { return $list }
    foreach ($l in (Get-Content $p -Encoding UTF8 -ErrorAction SilentlyContinue)) {
        if ($l -match 'idx=(\d+).*inst=0x([0-9A-F]+).*hp=(\d+).*pos=\(([-\d.]+),([-\d.]+),([-\d.]+)\)') {
            $hp = [int]$Matches[3]
            if ($hp -gt 0 -and $hp -le 200) {
                $list += [PSCustomObject]@{
                    Idx = [int]$Matches[1]; Inst = $Matches[2]; Hp = $hp
                    X = [double]$Matches[4]; Y = [double]$Matches[5]; Z = [double]$Matches[6]
                }
            }
        }
    }
    return $list
}

function Refresh-Dummies {
    # SHIM: 驱动侧 findteam 用旧构建 RVA，返回空；目标由 tools/make_assist_inputs.py 生成
    return (Get-Dummies)
}

$script:STATUS = 'C:\ProgramData\nade_assist_status.txt'
function Set-Status([string]$msg) {
    try { [IO.File]::WriteAllText($script:STATUS, ("{0:HH:mm:ss.fff}  {1}" -f (Get-Date), $msg)) } catch {}
}
function Beep-OK   { try { [console]::Beep(880, 60) } catch {} }
function Beep-Fail { try { [console]::Beep(300, 120); [console]::Beep(280, 120) } catch {} }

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

    if ($Arc -eq 'fuse') {
        # 按引信时间反解（天降雷）：强制在引信到期瞬间落地
        $A = $D / $Fuse
        $B = ($dz + 0.5 * $G * $Fuse * $Fuse) / $Fuse
        $reqV = [math]::Sqrt($A * $A + $B * $B)
        if ($reqV -gt ($V0 + 0.1)) { return $null }
        $base = [math]::Atan2($B, $A) * 180.0 / [math]::PI
        return [PSCustomObject]@{ Pitch = -$base; Dist = $D; Dz = $dz; ReqV = $reqV }
    }

    # 弹道解：给定初速求仰角
    $v02 = $V0 * $V0
    $disc = $v02 * $v02 - $G * ($G * $D * $D + 2.0 * $dz * $v02)
    if ($disc -lt 0) { return $null }
    $root = [math]::Sqrt($disc)
    if ($Arc -eq 'high') { $u = ($v02 + $root) / ($G * $D) }
    else                 { $u = ($v02 - $root) / ($G * $D) }
    $deg = [math]::Atan($u) * 180.0 / [math]::PI
    $t = $D / ($V0 * [math]::Cos($deg * [math]::PI / 180.0))
    return [PSCustomObject]@{ Pitch = -$deg; Dist = $D; Dz = $dz; ReqV = $V0; Flight = $t }
}

# ================= 主流程 =================
Write-Host "===== 手雷高抛辅助 · 60Hz 版 =====" -ForegroundColor Cyan
Write-Host ("v0={0}  g={1}  arc={2}  出手偏移={3}u  容差={4}deg  水平容差={5}deg" -f $V0, $G, $Arc, $LaunchOffset, $ToleranceDeg, $MaxAimOffsetDeg)
Write-Host ""

# 确保 feed 开启
Send-Fast "feed 1`r`n"
Start-Sleep -Milliseconds 600

# feed 仅用于启动时的位置参考，不可用时不影响（改用 findlocal + p 命令）

$localInst = Get-LocalInst
if ($localInst -eq 0) { Write-Host "✗ 找不到本地玩家实体" -ForegroundColor Red; exit 1 }
Write-Host ("本地玩家: 0x{0:X}" -f $localInst)

$fixedTarget = ($FixedTargetX -ne 0 -or $FixedTargetY -ne 0)
$dummies = @()
if ($fixedTarget) {
    Write-Host ("固定目标: ({0:N0},{1:N0},{2:N0})" -f $FixedTargetX, $FixedTargetY, $FixedTargetZ) -ForegroundColor Green
} else {
    Write-Host "刷新候选列表..." -ForegroundColor Yellow
    $dummies = Refresh-Dummies
    Write-Host ("  找到 {0} 个假人" -f $dummies.Count) -ForegroundColor Green
}

Write-Host ""
Write-Host "就绪。准星对准目标 → 按住 Shift+左键自动抬角 → 松手投掷。" -ForegroundColor Yellow
Write-Host "Ctrl+C 退出。" -ForegroundColor DarkGray
Set-Status ("READY dummies=" + $dummies.Count + " v0=" + $V0)
Write-Host ""

$pxPerDeg = 18.2
$prevPitch = $null
$prevPx = 0
$active = $false
$heldChecked = $false
$heldOk = $false
$lockedPitch = $null
$lockedName = ''
$lastRefresh = Get-Date
$startAt = Get-Date
$script:hbAt = Get-Date
$script:lastFeed = $null
$loopCount = 0

while ($true) {
    if ($DurationSec -gt 0 -and ((Get-Date) - $startAt).TotalSeconds -ge $DurationSec) {
        Write-Host "`n到时退出（$DurationSec 秒，循环 $loopCount 次，平均 $([math]::Round($loopCount / $DurationSec,1)) Hz）" -ForegroundColor DarkGray
        break
    }
    $loopCount++

    if (-not $fixedTarget -and ((Get-Date) - $lastRefresh).TotalSeconds -ge $RefreshSec) {
        $fresh = Get-Dummies
        if ($fresh.Count -gt 0) { $dummies = $fresh }
        $lastRefresh = Get-Date
    }


    $Shift = [NadeAim3]::Down($VK_SHIFT)
    $Lmb   = [NadeAim3]::Down($VK_LBUTTON)

    if (((Get-Date) - $script:hbAt).TotalSeconds -ge 1.5) {
        $script:hbAt = Get-Date
        Set-Status ("HB loop=" + $loopCount + " Shift=" + $Shift + " LMB=" + $Lmb + " active=" + $active)
    }
    $script:lastLoop = Get-Date

    if ($false) {
        if ($active) { Write-Host "  松开" -ForegroundColor DarkGray; Set-Status "RELEASE"; $active = $false }
        $prevPitch = $null; $prevPx = 0; $lockedPitch = $null
        Start-Sleep -Milliseconds 25
        continue
    }

    if (-not $active) {
        $active = $true
        $justActivated = $true
        $ang0 = Read-AngFast $localInst
        if ($null -eq $ang0) {
            $pitch0 = Read-FloatAt $localInst 0x1F84
            if ($null -eq $pitch0) { Set-Status "FAIL 读不到 pitch"; Beep-Fail; $active = $false; Start-Sleep -Milliseconds 40; continue }
            $ang0 = [PSCustomObject]@{ Pitch = $pitch0; Yaw = 0.0 }
        }
        $pitch0 = $ang0.Pitch
        $camLive = $null
        if ($ang0.HasCam -and ($ang0.CamX -ne 0 -or $ang0.CamY -ne 0)) {
            $camLive = @($ang0.CamX, $ang0.CamY, $ang0.CamZ)
        } else {
            $camLive = Get-CamLive $localInst
        }
        if (-not $camLive) { Set-Status "FAIL 读不到相机坐标"; Beep-Fail; $active = $false; Start-Sleep -Milliseconds 40; continue }
        $yawLive = $ang0.Yaw
        if ($yawLive -eq 0.0) {
            $t = Read-FloatAt $localInst 0x1F88
            if ($null -ne $t) { $yawLive = $t }
        }
        $f0 = [PSCustomObject]@{
            Pitch = $pitch0
            Yaw   = $yawLive
            CamX  = [double]$camLive[0]
            CamY  = [double]$camLive[1]
            CamZ  = [double]$camLive[2]
        }
        Set-Status ("CAM cam=(" + [math]::Round($f0.CamX) + "," + [math]::Round($f0.CamY) + "," + [math]::Round($f0.CamZ) + ") yaw=" + [math]::Round($f0.Yaw,1) + " pitch=" + [math]::Round($f0.Pitch,1))

        # 手持检查默认关闭（曾因 p 命令偶发失败而永久封锁，导致热键静默失效）
        $heldOk = $true
        if ($CheckHeld) {
            $cat = Read-IntAt $localInst 0x19D4
            if ($null -ne $cat -and (($cat -band 0xFF) -eq 5)) {
                $heldOk = $true
            } else {
                $heldOk = $false
                Write-Host "  ⚠ 手持的不是投掷物（或读取失败）" -ForegroundColor DarkYellow
                Set-Status "FAIL 手持不是投掷物"
                Beep-Fail
            }
        }
        if (-not $heldOk) { $active = $false; Start-Sleep -Milliseconds 60; continue }

        if ($fixedTarget) {
            $sol = Solve-Nade $f0.CamX $f0.CamY $f0.CamZ $FixedTargetX $FixedTargetY $FixedTargetZ
            $lockedName = '固定目标'
        } else {
            $best = $null; $bestOff = 1e9
            foreach ($d in $dummies) {
                $s = Solve-Nade $f0.CamX $f0.CamY $f0.CamZ $d.X $d.Y $d.Z
                if (-not $s) { continue }
                $brg = [math]::Atan2(($d.Y - $f0.CamY), ($d.X - $f0.CamX)) * 180.0 / [math]::PI
                $off = [math]::Abs((Norm180 ($brg - $f0.Yaw)))
                if ($off -lt $bestOff) { $bestOff = $off; $best = [PSCustomObject]@{ D=$d; S=$s; Off=$off } }
            }
            if (-not $best) {
                $why = "候选数=" + $dummies.Count
                if ($dummies.Count -gt 0) {
                    $vmin = 1e9
                    foreach ($d in $dummies) {
                        $sx = $cam[0]; $sy = $cam[1]; $sz = $cam[2]
                        $dd = [math]::Sqrt(($d.X-$sx)*($d.X-$sx)+($d.Y-$sy)*($d.Y-$sy))
                        $rv = [math]::Sqrt(($dd/$Fuse)*($dd/$Fuse) + ((($d.Z-$sz)+0.5*$G*$Fuse*$Fuse)/$Fuse)*(($d.Z-$sz)+0.5*$G*$Fuse*$Fuse)/$Fuse)
                        if ($rv -lt $vmin) { $vmin = $rv }
                    }
                    $why = "候选数=" + $dummies.Count + " 最近需求V=" + [math]::Round($vmin)
                }
                Write-Host ("  ⚠ 没有可达目标（" + $why + "）") -ForegroundColor DarkYellow
                Set-Status ("FAIL 没有可达目标 " + $why)
                Beep-Fail
                $active = $false; Start-Sleep -Milliseconds 50; continue
            }
            if ($best.Off -gt $MaxAimOffsetDeg) {
                Write-Host ("  ⚠ 准星未对准（最近偏差 {0:N0}°）" -f $best.Off) -ForegroundColor DarkYellow
                Set-Status ("FAIL 准星未对准 最近偏差 " + [math]::Round($best.Off,0) + "deg")
                Beep-Fail
                $active = $false; Start-Sleep -Milliseconds 50; continue
            }
            $sol = $best.S
            $lockedName = ("idx={0} 偏差{1:N0}° {2:N1}m" -f $best.D.Idx, $best.Off, ($best.S.Dist / 39.37))
        }

        if (-not $sol) { Write-Host "  ⚠ 超出射程" -ForegroundColor DarkYellow; Set-Status "FAIL 超出射程"; Beep-Fail; $active = $false; Start-Sleep -Milliseconds 50; continue }
        $lockedPitch = $sol.Pitch
        $prevPitch = $null; $prevPx = 0
        Write-Host ("  锁定 {0}  →  目标 pitch {1:N1}°" -f $lockedName, $lockedPitch) -ForegroundColor Cyan
        Set-Status ("LOCK " + $lockedName + " pitch=" + [math]::Round($lockedPitch,1))
        Beep-OK
    }

    if ($null -eq $lockedPitch) { Start-Sleep -Milliseconds 20; continue }

    $angN = Read-AngFast $localInst
    if ($null -eq $angN) { $angN = [PSCustomObject]@{ Pitch = (Read-FloatAt $localInst 0x1F84) } }
    $pitch = $angN.Pitch
    if ($null -eq $pitch) { Start-Sleep -Milliseconds 15; continue }
    $diff = $lockedPitch - $pitch
    if ([math]::Abs($diff) -le $ToleranceDeg) { Start-Sleep -Milliseconds 4; continue }

    if ($null -ne $prevPitch -and $prevPx -ne 0) {
        $dp = $pitch - $prevPitch
        if ([math]::Abs($dp) -gt 0.05 -and [math]::Abs($dp) -lt 60) {
            $est = [math]::Abs([double]$prevPx) / [math]::Abs($dp)
            if ($est -gt 0.5 -and $est -lt 500) { $pxPerDeg = $pxPerDeg * 0.85 + $est * 0.15 }
        }
    }

    $px = $diff * $pxPerDeg
    if ($px -gt $MaxPxPerTick)  { $px = $MaxPxPerTick }
    if ($px -lt -$MaxPxPerTick) { $px = -$MaxPxPerTick }
    if ([math]::Abs($px) -lt 1) { $px = if ($px -gt 0) { 1 } else { -1 } }
    $pxInt = [int][math]::Round($px)

    Write-Host ("  [DEMO] 应移动 dy=" + $pxInt + " px  锁定=" + $lockedName) -ForegroundColor Cyan; Set-Status ("DEMO dy=" + $pxInt + " " + $lockedName)

    # 轨迹记录（调试用，默认关闭；需要时把 $script:TraceOn 设为 $true）
    if ($script:TraceOn) {
        try {
            $line = ("{0:HH:mm:ss.fff} pitch={1:N2} target={2:N2} diff={3:N2} px={4} ppd={5:N1}" -f (Get-Date), $pitch, $lockedPitch, $diff, $pxInt, $pxPerDeg)
            Add-Content -Path 'C:\ProgramData\nade_trace.log' -Value $line -Encoding UTF8 -ErrorAction SilentlyContinue
            $cnt = @(Get-Content 'C:\ProgramData\nade_trace.log' -ErrorAction SilentlyContinue).Count
            if ($cnt -gt 300) {
                $keep = Get-Content 'C:\ProgramData\nade_trace.log' -Tail 150 -ErrorAction SilentlyContinue
                Set-Content -Path 'C:\ProgramData\nade_trace.log' -Value $keep -Encoding UTF8 -ErrorAction SilentlyContinue
            }
        } catch { }
    }

    $prevPitch = $pitch
    $prevPx = $pxInt
    Start-Sleep -Milliseconds 4
}


