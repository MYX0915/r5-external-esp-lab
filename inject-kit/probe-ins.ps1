<#
.SYNOPSIS
    按键探针：检测 GetAsyncKeyState 能否读到指定按键

.DESCRIPTION
    与菜单无关的独立测试。轮询一组按键，任何按下都写入日志。
    用于确认「Insert 读不到」到底是按键问题还是菜单逻辑问题。
#>
param(
    [int]$Seconds = 25
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

Add-Type -AssemblyName System.Windows.Forms
if (-not ('KeyStateProbe' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class KeyStateProbe {
    [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int vKey);
}
'@
}

$log = 'C:\ProgramData\fx_probe.log'
[System.IO.File]::WriteAllText($log, "probe start $((Get-Date).ToString('HH:mm:ss'))`r`n")

# 待测按键：Insert / Home / End / Delete / F9 / F10 / 鼠标右键
$keys = @(
    @{Vk=0x2D; Name='INSERT'},
    @{Vk=0x24; Name='HOME'},
    @{Vk=0x23; Name='END'},
    @{Vk=0x2E; Name='DELETE'},
    @{Vk=0x78; Name='F9'},
    @{Vk=0x79; Name='F10'},
    @{Vk=0x02; Name='RMOUSE'}
)

Write-Host "===== 按键探针启动 =====" -ForegroundColor Cyan
Write-Host "请依次按：Insert、Home、End、Delete、F9、F10、鼠标右键" -ForegroundColor Yellow
Write-Host "（每个按一下即可，$Seconds 秒内有效）" -ForegroundColor Yellow
Write-Host ""

$prev = @{}
foreach ($k in $keys) { $prev[$k.Vk] = $false }
$sw = [Diagnostics.Stopwatch]::StartNew()

while ($sw.Elapsed.TotalSeconds -lt $Seconds) {
    foreach ($k in $keys) {
        $down = ([KeyStateProbe]::GetAsyncKeyState($k.Vk) -band 0x8000) -ne 0
        if ($down -and -not $prev[$k.Vk]) {
            $line = "$((Get-Date).ToString('HH:mm:ss.fff'))  DOWN  $($k.Name)  0x$($k.Vk.ToString('X2'))"
            Write-Host "  $line" -ForegroundColor Green
            Add-Content -Path $log -Value $line -Encoding UTF8
        }
        $prev[$k.Vk] = $down
    }
    Start-Sleep -Milliseconds 25
}

$sw.Stop()
Write-Host ""
Write-Host "===== 探针结束 =====" -ForegroundColor Cyan
$content = Get-Content $log -Encoding UTF8 -ErrorAction SilentlyContinue
Write-Host "日志 ($log) 共 $($content.Count) 行"
$content | ForEach-Object { Write-Host "  $_" }
