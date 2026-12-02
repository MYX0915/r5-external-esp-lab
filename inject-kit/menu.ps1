<#
.SYNOPSIS
    功能菜单宿主 —— 单进程承载所有功能，Insert 键开关面板

.DESCRIPTION
    设计目标：
      · 启动只需两个程序：驱动（启动.cmd）+ 本程序
      · 游戏内按 Insert 显示/隐藏功能面板
      · 面板上的开关即时生效，不需要切换窗口

    实现要点：
      · WinForms 无边框置顶面板，RegisterHotKey 注册 Insert
      · 用 WinForms Timer 驱动自瞄目标选择循环（在本进程内跑，无需另起脚本）
      · 各功能通过写驱动命令 / 启动子进程实现

    面板项目：
      [敌人描边]  glowsys on/off + glowspoof 模式
      [物资描边]  调 apply-loot-preset.ps1
      [自瞄]      启动 bin\aim2.exe + 本进程内目标选择循环
      [手雷辅助]  启动 nade-agent.ps1

.PARAMETER Fov
    自瞄 FOV 锥角（度），默认 12

.PARAMETER Height
    自瞄瞄准点高度偏移，默认 50（约胸部）

.PARAMETER PxPerDeg
    灵敏度，默认 18.2

.EXAMPLE
    .\menu.ps1
    .\menu.ps1 -Fov 8 -Height 58
#>
param(
    [double]$Fov = 12.0,
    [double]$Height = 50.0,
    [double]$PxPerDeg = 18.2
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
if (-not ('KeyState' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class KeyState {
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vKey);
}
'@
}

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

$aimFile   = 'C:\ProgramData\sc_aim.txt'
$aim2Path  = Join-Path $here 'bin\aim2.exe'
$nadePath  = Join-Path $here 'nade-agent.ps1'
$lootPath  = Join-Path $here 'apply-loot-preset.ps1'

# ---------------- 状态 ----------------
$script:AimOn      = $false
$script:GlowOn     = $false
$script:Aim2Proc   = $null
$script:Enemies    = @()
$script:LastRefresh = [datetime]::MinValue
$script:LocalTeam  = 0
$script:LocalInst  = [uint64]0
$script:LocalVt    = [uint64]0
$script:ModBase    = [uint64]0
$script:StatusText = '初始化...'
$script:LastWatch  = [datetime]::MinValue
$script:GlowTeam   = -1
$script:GameUp     = $false

# ---------------- 窗口 ----------------
$form = New-Object System.Windows.Forms.Form
$form.Text = '功能菜单'
$form.FormBorderStyle = 'None'
$form.StartPosition = 'Manual'
$form.Location = New-Object System.Drawing.Point(40, 120)
$form.Size = New-Object System.Drawing.Size(300, 330)
$form.TopMost = $true
$form.BackColor = [System.Drawing.Color]::FromArgb(20, 20, 24)
$form.Opacity = 0.95

$title = New-Object System.Windows.Forms.Label
$title.Text = '功能菜单   [Insert 隐藏]'
$title.ForeColor = [System.Drawing.Color]::FromArgb(90, 200, 255)
$title.Font = New-Object System.Drawing.Font('Consolas', 11, [System.Drawing.FontStyle]::Bold)
$title.Location = New-Object System.Drawing.Point(10, 8)
$title.Size = New-Object System.Drawing.Size(280, 24)
$form.Controls.Add($title)

function New-Toggle {
    param([string]$Text, [int]$Y)
    $cb = New-Object System.Windows.Forms.CheckBox
    $cb.Text = $Text
    $cb.ForeColor = [System.Drawing.Color]::White
    $cb.Font = New-Object System.Drawing.Font('Microsoft YaHei', 10)
    $cb.Location = New-Object System.Drawing.Point(14, $Y)
    $cb.Size = New-Object System.Drawing.Size(270, 26)
    $form.Controls.Add($cb)
    return $cb
}

$cbGlow = New-Toggle -Text '敌人描边（glowsys）' -Y 40
$cbLoot = New-Toggle -Text '物资描边（一次性应用）' -Y 70
$cbAim  = New-Toggle -Text '自瞄（按住鼠标右键）' -Y 100
$cbNade = New-Toggle -Text '手雷辅助（Shift+左键）' -Y 130

$btnClose = New-Object System.Windows.Forms.Button
$btnClose.Text = '关闭程序'
$btnClose.Location = New-Object System.Drawing.Point(14, 165)
$btnClose.Size = New-Object System.Drawing.Size(120, 28)
$btnClose.FlatStyle = 'Flat'
$btnClose.BackColor = [System.Drawing.Color]::FromArgb(120, 40, 40)
$btnClose.ForeColor = [System.Drawing.Color]::White
$form.Controls.Add($btnClose)

$btnMin = New-Object System.Windows.Forms.Button
$btnMin.Text = '隐藏'
$btnMin.Location = New-Object System.Drawing.Point(160, 165)
$btnMin.Size = New-Object System.Drawing.Size(120, 28)
$btnMin.FlatStyle = 'Flat'
$btnMin.BackColor = [System.Drawing.Color]::FromArgb(50, 50, 60)
$btnMin.ForeColor = [System.Drawing.Color]::White
$form.Controls.Add($btnMin)

$status = New-Object System.Windows.Forms.Label
$status.Text = '状态...'
$status.ForeColor = [System.Drawing.Color]::FromArgb(160, 160, 170)
$status.Font = New-Object System.Drawing.Font('Consolas', 8)
$status.Location = New-Object System.Drawing.Point(10, 200)
$status.Size = New-Object System.Drawing.Size(280, 120)
$form.Controls.Add($status)

# ---------------- Insert 热键（轮询方式）----------------

# ---------------- 功能实现 ----------------
function Set-Status([string]$t) {
    $script:StatusText = $t
    $status.Text = $t
}

function Toggle-Glow([bool]$on) {
    if ($on) {
        Send-Req ("glowspoof 1`r`n") | Out-Null
        Start-Sleep -Milliseconds 300
        Send-Req ("glowsys on {0} 300`r`n" -f $script:LocalTeam) | Out-Null
        $script:GlowTeam = $script:LocalTeam
        Set-Status "敌人描边: 开（队伍 $($script:LocalTeam)，300 米）"
    } else {
        Send-Req "glowsys off`r`n" | Out-Null
        Set-Status "敌人描边: 关"
    }
    $script:GlowOn = $on
    $cbGlow.Checked = $on
}

function Resolve-Local {
    # 重新定位本地玩家（游戏重开 / 新开一局都要重跑）
    $mb = Drv-ModuleBase
    if ($mb -eq 0) { return $false }
    $script:ModBase = $mb

    Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
    Send-Req "findlocal`r`n" | Out-Null
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 100
        $f = 'C:\ProgramData\sc_findlocal.txt'
        if (Test-Path $f) {
            $l = Get-Content $f -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^idx=' } | Select-Object -First 1
            if ($l -match 'idx=(\d+) inst=0x([0-9A-F]+) ser=(\d+) hp=(\d+) team=(\d+)') {
                $hp = [int]$Matches[4]
                $team = [int]$Matches[5]
                if ($hp -le 0 -or $team -lt 1 -or $team -gt 60) { continue }
                $inst = [Convert]::ToUInt64($Matches[2],16)
                $vtm = Game-ReadVtables -Ents @([PSCustomObject]@{ Inst=$inst; Idx=[int]$Matches[1]; Serial=[int]$Matches[3] })
                $vt = $vtm[$inst]
                if (-not $vt) { continue }
                $script:LocalInst = $inst
                $script:LocalTeam = $team
                $script:LocalVt = $vt
                return $true
            }
        }
    }
    return $false
}

function Test-LocalValid {
    # 验证当前记录的玩家实例还有效
    if ($script:LocalInst -eq 0 -or $script:LocalVt -eq 0) { return $false }
    $r = Drv-ReadBatch @(
        @{ Addr = $script:LocalInst; Len = 8 },
        @{ Addr = $script:LocalInst + 0x330; Len = 8 }
    )
    if (-not $r) { return $false }
    $vt = [uint64]0; $hp = 0
    if ($r -is [byte[]]) {
        if ($r.Length -lt 8) { return $false }
        $vt = [BitConverter]::ToUInt64($r, 0)
    } else {
        if ($r.Count -lt 2 -or $null -eq $r[0] -or $null -eq $r[1]) { return $false }
        $vt = [BitConverter]::ToUInt64($r[0], 0)
        $hp = [BitConverter]::ToInt32($r[1], 0)
    }
    if ($vt -ne $script:LocalVt) { return $false }
    return $true
}

function Watch-Game {
    # 每 2 秒调一次：检测游戏重开 / 重接管 / 新开一局
    $now = Get-Date
    if (($now - $script:LastWatch).TotalSeconds -lt 2) { return }
    $script:LastWatch = $now

    $mb = Drv-ModuleBase
    if ($mb -eq 0) { $script:GameUp = $false; return }

    $instanceOk = Test-LocalValid
    if (-not $instanceOk) {
        # 实例失效：可能是游戏重开、或刚开一局
        $script:GameUp = $false
        $script:Enemies = @()
        if (Resolve-Local) {
            $script:GameUp = $true
            $script:LastRefresh = [datetime]::MinValue
            Set-Status ("游戏已接管  我方队伍 {0}  vtable 0x{1:X}" -f $script:LocalTeam, $script:LocalVt)
        } else {
            Set-Status '等待游戏进入对局...'
        }
    } else {
        $script:GameUp = $true
    }

    # 队伍号变了（每局都会变）→ 重发 glowsys
    if ($script:GameUp -and $script:GlowOn -and $script:LocalTeam -ne $script:GlowTeam) {
        Send-Req ("glowspoof 1`r`n") | Out-Null
        Start-Sleep -Milliseconds 250
        Send-Req ("glowsys on {0} 300`r`n" -f $script:LocalTeam) | Out-Null
        $script:GlowTeam = $script:LocalTeam
        Set-Status ("敌人描边: 开（队伍 {0}，300 米）" -f $script:LocalTeam)
    }
}

function Refresh-Enemies {
    if (-not $script:GameUp) { return }
    $mb = $script:ModBase
    if ($mb -eq 0 -or $script:LocalVt -eq 0) { return }
    $all = Game-AllEntities -ModBase $mb -ArrSize 0x100000
    if (-not $all -or $all.Count -eq 0) { return }
    $players = Game-EntitiesByVtable -Ents $all -Vtable $script:LocalVt
    if (-not $players -or $players.Count -eq 0) { $script:Enemies = @(); return }
    $f = Game-ReadFields -Ents $players
    $o = Game-ReadOrigin -Ents $players
    $list = @()
    foreach ($k in $f.Keys) {
        $e = $f[$k]
        if ($e.Hp -le 0 -or $e.Hp -gt 300) { continue }
        if ($e.Team -eq $script:LocalTeam) { continue }
        if (-not $o.ContainsKey($k)) { continue }
        $p = $o[$k]
        if ($p.X -eq 0 -and $p.Y -eq 0) { continue }
        $list += [PSCustomObject]@{ Inst=$k; Hp=$e.Hp; Team=$e.Team; X=$p.X; Y=$p.Y; Z=$p.Z }
    }
    $script:Enemies = $list
}

# ---------------- 自瞄循环 ----------------
function Tick-Aim {
    Watch-Game
    if (-not $script:AimOn) { return }
    if (-not $script:GameUp) { Remove-Item $aimFile -Force -ErrorAction SilentlyContinue; return }

    if (((Get-Date) - $script:LastRefresh).TotalSeconds -gt 3) {
        Refresh-Enemies
        $script:LastRefresh = Get-Date
    }

    $ang = Drv-Angle
    if (-not $ang -or -not $ang.HasCam) { return }
    if ($ang.CamX -eq 0 -and $ang.CamY -eq 0) { return }
    if ($script:Enemies.Count -eq 0) {
        Remove-Item $aimFile -Force -ErrorAction SilentlyContinue
        return
    }

    $best = $null; $bestScore = 9999.0
    foreach ($e in $script:Enemies) {
        $dx = $e.X - $ang.CamX
        $dy = $e.Y - $ang.CamY
        $dz = $e.Z + $Height - $ang.CamZ
        $horiz = [math]::Sqrt($dx*$dx + $dy*$dy)
        if ($horiz -lt 1.0) { continue }
        $tYaw   = [math]::Atan2($dy, $dx) * 180.0 / [math]::PI
        $tPitch = -[math]::Atan2($dz, $horiz) * 180.0 / [math]::PI
        $dYaw = $tYaw - $ang.Yaw
        while ($dYaw -gt  180.0) { $dYaw -= 360.0 }
        while ($dYaw -lt -180.0) { $dYaw += 360.0 }
        $dPitch = $tPitch - $ang.Pitch
        $score = [math]::Sqrt($dYaw*$dYaw + $dPitch*$dPitch)
        if ($score -lt $bestScore) {
            $bestScore = $score
            $best = [PSCustomObject]@{ Inst=$e.Inst; Hp=$e.Hp; Pitch=$tPitch; Yaw=$tYaw; Score=$score }
        }
    }

    if ($best -and $best.Score -le $Fov) {
        $content = ("{0:F3}`r`n{1:F3}`r`n{2:F2}`r`n{3:F2}`r`n" -f $best.Pitch, $best.Yaw, $PxPerDeg, 40.0)
        [System.IO.File]::WriteAllText($aimFile, $content, (New-Object System.Text.UTF8Encoding($false)))
        Set-Status ("自瞄: 锁定 0x{0:X}  hp={1}  偏差 {2:F1}°" -f $best.Inst, $best.Hp, $best.Score)
    } else {
        Remove-Item $aimFile -Force -ErrorAction SilentlyContinue
        Set-Status ("自瞄: 视野内无目标（最近 {0:F1}°）" -f $(if ($best) { $best.Score } else { 999 }))
    }
}

# ---------------- 事件 ----------------
$cbGlow.Add_CheckedChanged({ Toggle-Glow $cbGlow.Checked })
$cbLoot.Add_CheckedChanged({
    if ($cbLoot.Checked) {
        Start-Process -FilePath 'powershell' -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',$lootPath) -WindowStyle Hidden
        Set-Status '物资描边: 已应用'
    }
})

$cbAim.Add_CheckedChanged({
    if ($cbAim.Checked) {
        if (-not (Test-Path $aim2Path)) { Set-Status "自瞄: 找不到 $aim2Path"; $cbAim.Checked = $false; return }
        $script:Aim2Proc = Start-Process -FilePath $aim2Path -ArgumentList @(
            $PxPerDeg.ToString(), '40', '0x02', '1'
        ) -WindowStyle Minimized -PassThru
        $script:AimOn = $true
        Set-Status '自瞄: 开（按住鼠标右键）'
    } else {
        $script:AimOn = $false
        Remove-Item $aimFile -Force -ErrorAction SilentlyContinue
        if ($script:Aim2Proc -and -not $script:Aim2Proc.HasExited) { try { $script:Aim2Proc.Kill() } catch {} }
        $script:Aim2Proc = $null
        Set-Status '自瞄: 关'
    }
})

$cbNade.Add_CheckedChanged({
    if ($cbNade.Checked) {
        Start-Process -FilePath 'powershell' -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',$nadePath) -WindowStyle Minimized
        Set-Status '手雷辅助: 已启动（Shift+左键）'
    }
})

$btnClose.Add_Click({
    $script:AimOn = $false
    Remove-Item $aimFile -Force -ErrorAction SilentlyContinue
    if ($script:Aim2Proc -and -not $script:Aim2Proc.HasExited) { try { $script:Aim2Proc.Kill() } catch {} }
    $form.Close()
})

$btnMin.Add_Click({ $form.Hide() })

$form.Add_FormClosing({
    if ($script:Aim2Proc -and -not $script:Aim2Proc.HasExited) { try { $script:Aim2Proc.Kill() } catch {} }
})

# 自瞄循环定时器
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 40
$timer.Add_Tick({ try { Tick-Aim } catch { Set-Status "自瞄异常: $($_.Exception.Message)" } })
$timer.Start()

# 初始化由 Watch-Game 自带，不需要单独的一次性定位定时器

# Insert 键轮询（上升沿触发显示/隐藏）
$script:InsPrev = $false
$insTimer = New-Object System.Windows.Forms.Timer
$insTimer.Interval = 80
$insTimer.Add_Tick({
    $down = ([KeyState]::GetAsyncKeyState(0x2D) -band 0x8000) -ne 0
    if ($down -and -not $script:InsPrev) {
        if ($form.Visible) { $form.Hide() } else { $form.Show(); $form.TopMost = $true }
    }
    $script:InsPrev = $down
})
$insTimer.Start()

[void][System.Windows.Forms.Application]::Run($form)
