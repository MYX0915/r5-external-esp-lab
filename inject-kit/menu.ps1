<#
.SYNOPSIS
    功能菜单面板 —— 只负责 UI，逻辑全部交给 worker.ps1

.DESCRIPTION
    设计要点：
      · UI 线程绝不做任何内存读取，避免面板卡死、Insert 失灵
      · 勾选框只写开关文件 C:\ProgramData\fx_flags.txt
      · worker.ps1 独立进程读开关文件干活
      · Insert 用 80ms 轮询，上升沿切换显示/隐藏

.PARAMETER Fov
    传给 worker 的自瞄 FOV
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
$flagFile   = 'C:\ProgramData\fx_flags.txt'
$statusFile = 'C:\ProgramData\fx_status.txt'
$workerPath = Join-Path $here 'worker.ps1'

# ---------- 开关文件 ----------
function Read-Flags {
    $f = [ordered]@{ glow = 0; aim = 0; nade = 0; lootseq = 0 }
    if (Test-Path $flagFile) {
        foreach ($l in (Get-Content $flagFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
            if ($l -match '^\s*(\w+)\s*=\s*(-?\d+)') {
                $k = $Matches[1]
                if ($f.Contains($k)) { $f[$k] = [int]$Matches[2] }
            }
        }
    }
    return $f
}

function Write-Flags($f) {
    $lines = @()
    foreach ($k in $f.Keys) { $lines += ("{0}={1}" -f $k, $f[$k]) }
    [System.IO.File]::WriteAllText($flagFile, ($lines -join "`r`n") + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
}

if (-not (Test-Path $flagFile)) { Write-Flags @{ glow = 0; aim = 0; nade = 0; lootseq = 0 } }

# ---------- 启动 worker ----------
$pidFile = 'C:\ProgramData\fx_worker.pid'
$needStart = $true
if (Test-Path $pidFile) {
    $oldPid = 0
    try { $oldPid = [int](Get-Content $pidFile -Raw -ErrorAction SilentlyContinue) } catch { }
    if ($oldPid -gt 0) {
        $alive = Get-Process -Id $oldPid -ErrorAction SilentlyContinue
        if ($alive -and $alive.ProcessName -eq 'powershell') { $needStart = $false }
    }
}
$worker = $null
if ($needStart) {
    $worker = Start-Process -FilePath 'powershell' -ArgumentList @(
        '-NoProfile','-ExecutionPolicy','Bypass','-File',$workerPath,
        '-Fov',$Fov, '-Height',$Height, '-PxPerDeg',$PxPerDeg
    ) -WindowStyle Minimized -PassThru
    Start-Sleep -Milliseconds 600
}

# ---------- 窗口 ----------
$form = New-Object System.Windows.Forms.Form
$form.Text = '功能菜单'
$form.FormBorderStyle = 'None'
$form.StartPosition = 'Manual'
$form.Location = New-Object System.Drawing.Point(40, 120)
$form.Size = New-Object System.Drawing.Size(300, 300)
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
    param([string]$Text, [int]$Y, [bool]$Checked)
    $cb = New-Object System.Windows.Forms.CheckBox
    $cb.Text = $Text
    $cb.ForeColor = [System.Drawing.Color]::White
    $cb.Font = New-Object System.Drawing.Font('Microsoft YaHei', 10)
    $cb.Location = New-Object System.Drawing.Point(14, $Y)
    $cb.Size = New-Object System.Drawing.Size(270, 26)
    $cb.Checked = $Checked
    $form.Controls.Add($cb)
    return $cb
}

$cur = Read-Flags
$cbGlow = New-Toggle -Text '敌人描边（glowsys）' -Y 40  -Checked ($cur.glow -eq 1)
$cbLoot = New-Toggle -Text '物资描边（一次性）' -Y 70  -Checked $false
$cbAim  = New-Toggle -Text '自瞄（按住鼠标右键）' -Y 100 -Checked ($cur.aim -eq 1)
$cbNade = New-Toggle -Text '手雷辅助（Shift+左键）' -Y 130 -Checked ($cur.nade -eq 1)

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
$status.Text = '启动中...'
$status.ForeColor = [System.Drawing.Color]::FromArgb(160, 160, 170)
$status.Font = New-Object System.Drawing.Font('Consolas', 8)
$status.Location = New-Object System.Drawing.Point(10, 200)
$status.Size = New-Object System.Drawing.Size(280, 90)
$form.Controls.Add($status)

# ---------- 勾选事件：只写开关文件 ----------
$cbGlow.Add_CheckedChanged({
    $f = Read-Flags; $f.glow = if ($cbGlow.Checked) { 1 } else { 0 }; Write-Flags $f
})
$cbLoot.Add_CheckedChanged({
    if ($cbLoot.Checked) {
        $f = Read-Flags; $f.lootseq = [int]$f.lootseq + 1; Write-Flags $f
        $cbLoot.Checked = $false
    }
})
$cbAim.Add_CheckedChanged({
    $f = Read-Flags; $f.aim = if ($cbAim.Checked) { 1 } else { 0 }; Write-Flags $f
})
$cbNade.Add_CheckedChanged({
    $f = Read-Flags; $f.nade = if ($cbNade.Checked) { 1 } else { 0 }; Write-Flags $f
})

$btnClose.Add_Click({
    $f = Read-Flags; $f.glow = 0; $f.aim = 0; $f.nade = 0; Write-Flags $f
    Start-Sleep -Milliseconds 300
    if (Test-Path $pidFile) {
        try {
            $op = [int](Get-Content $pidFile -Raw -ErrorAction SilentlyContinue)
            if ($op -gt 0) { Stop-Process -Id $op -Force -ErrorAction SilentlyContinue }
        } catch { }
        Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
    }
    $form.Close()
})
$btnMin.Add_Click({ $form.Hide() })

# ---------- Insert 轮询 ----------
$script:InsPrev = $false

# ---------- 状态刷新（轻量：只读一个小文本文件）----------
$statusTimer = New-Object System.Windows.Forms.Timer
$statusTimer.Interval = 400
$statusTimer.Add_Tick({
    # Insert
    $down = ([KeyState]::GetAsyncKeyState(0x2D) -band 0x8000) -ne 0
    if ($down -and -not $script:InsPrev) {
        if ($form.Visible) { $form.Hide() } else { $form.Show(); $form.TopMost = $true }
    }
    $script:InsPrev = $down

    # 状态文本
    try {
        if (Test-Path $statusFile) {
            $t = [System.IO.File]::ReadAllText($statusFile, [System.Text.Encoding]::UTF8)
            if ($t -and $t -ne $status.Text) { $status.Text = $t }
        }
    } catch { }
})
$statusTimer.Start()

Write-Host "功能菜单已启动。按 Insert 显示/隐藏面板。" -ForegroundColor Cyan
[void][System.Windows.Forms.Application]::Run($form)

# 面板关闭后清理 worker
if (Test-Path $pidFile) {
    try {
        $op2 = [int](Get-Content $pidFile -Raw -ErrorAction SilentlyContinue)
        if ($op2 -gt 0) { Stop-Process -Id $op2 -Force -ErrorAction SilentlyContinue }
    } catch { }
    Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
}
