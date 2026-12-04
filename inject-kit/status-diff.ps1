<#
.SYNOPSIS
    状态效果区差分：找猎犬 Q（sonar_detected）导致翻转的位

.DESCRIPTION
    背景
      从游戏内存提取的脚本源码（docs/apex-script-dump.txt）显示：
        if ( StatusEffect_HasSeverity( ent, eStatusEffect.sonar_detected ) && ... )
        { result.contextId = GetHighlightId( HIGHLIGHT_BLOODHOUND_SONAR ); }
      即"实体身上有 sonar_detected 状态效果"才是高亮的前置条件。

      状态效果相关偏移：
        m_currentFramePlayer           = 0x2128
        statusEffectsTimedPlayerCUR    = 0x2130
        statusEffectsEndlessPlayerCUR  = 0x2220
        m_statusEffectsTimedPlayerNV   = 0x27b0
        m_statusEffectsEndlessPlayerNV = 0x28a0

    做法
      连续采集目标实体一块内存，逐 dword 对比首帧，列出发生过变化的偏移。
      在采集期间按下扫描技能，翻转的 dword 就是 sonar_detected 的载体。

.PARAMETER Inst
    目标实体，默认读 C:\ProgramData\diff_dummy.txt
    （由 findteam 流程写入，也可用参数直接指定）

.PARAMETER Base
    起始偏移，默认 0x2700（NV 区）

.PARAMETER Size
    采集字节数，默认 0x300

.PARAMETER Frames
    帧数，默认 40

.PARAMETER IntervalMs
    帧间隔，默认 300ms

.EXAMPLE
    .\status-diff.ps1
    .\status-diff.ps1 -Base 0x2100 -Size 0x400
#>
param(
    [string]$Inst = '',
    [int]$Base = 0x2700,
    [int]$Size = 0x300,
    [int]$Frames = 40,
    [int]$IntervalMs = 300
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'sc-send.ps1')

if (-not $Inst) {
    if (Test-Path 'C:\ProgramData\diff_dummy.txt') {
        $Inst = (Get-Content 'C:\ProgramData\diff_dummy.txt' -Raw -ErrorAction SilentlyContinue).Trim()
    }
}
if (-not $Inst) {
    Write-Host "没有目标实体。先跑一次 findteam：" -ForegroundColor Yellow
    Write-Host "  Send-Req 'findteam 97'" -ForegroundColor DarkGray
    return
}
$t = [Convert]::ToUInt64(($Inst -replace '^0[xX]', ''), 16)

Write-Host ("目标 0x{0:X}   区域 +0x{1:X} ~ +0x{2:X}   {3} 帧 x {4}ms" -f `
    $t, $Base, ($Base + $Size), $Frames, $IntervalMs) -ForegroundColor Cyan
Write-Host ""
Write-Host "==========================================================" -ForegroundColor Yellow
Write-Host "  采集期间请按一次【猎犬 Q】（或任何扫描技能）" -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Yellow

$frames = New-Object System.Collections.ArrayList
for ($i = 0; $i -lt $Frames; $i++) {
    $r = Drv-ReadBatch @(@{ Addr = $t + $Base; Len = $Size }, @{ Addr = $t + $Base; Len = $Size })
    if ($r -is [byte[]] -and $r.Length -ge $Size) { [void]$frames.Add([byte[]]$r) }
    elseif ($r -and $r.Count -gt 0 -and $null -ne $r[0] -and $r[0].Length -ge $Size) { [void]$frames.Add([byte[]]$r[0]) }
    Start-Sleep -Milliseconds $IntervalMs
}

$n = $frames.Count
Write-Host ("有效帧 {0}" -f $n) -ForegroundColor Green
if ($n -lt 8) { Write-Host "有效帧太少，实体可能已失效" -ForegroundColor Red; return }

$nOff = [int]($Size / 4)
$u = New-Object 'object[]' $n
for ($k = 0; $k -lt $n; $k++) {
    $a = New-Object 'uint32[]' $nOff
    [System.Buffer]::BlockCopy([byte[]]$frames[$k], 0, $a, 0, $Size)
    $u[$k] = $a
}

$rows = New-Object System.Collections.ArrayList
for ($o = 0; $o -lt $nOff; $o++) {
    $v0 = $u[0][$o]
    $diff = 0
    $lastV = $v0
    for ($k = 1; $k -lt $n; $k++) {
        if ($u[$k][$o] -ne $v0) { $diff++; $lastV = $u[$k][$o] }
    }
    if ($diff -gt 0) {
        [void]$rows.Add([PSCustomObject]@{ Off = $Base + $o * 4; Diff = $diff; V0 = $v0; V1 = $lastV })
    }
}

Write-Host ""
Write-Host ("=== 变化过的 dword：{0} 个 ===" -f $rows.Count) -ForegroundColor Cyan
if ($rows.Count -eq 0) {
    Write-Host "0 处变化。可能原因：" -ForegroundColor Yellow
    Write-Host "  · 采集期间没按技能" -ForegroundColor DarkGray
    Write-Host "  · 这块区域不对，换 -Base 0x2100 / -Base 0x2700 / -Base 0x2800 再试" -ForegroundColor DarkGray
    Write-Host "  · 选中的假人不在扫描范围内" -ForegroundColor DarkGray
    return
}

$sorted = $rows | Sort-Object -Property Diff -Descending
$sorted | Select-Object -First 40 | ForEach-Object {
    $a = [int]$_.V0; $b = [int]$_.V1
    $fa = [BitConverter]::ToSingle([BitConverter]::GetBytes($a), 0)
    $fb = [BitConverter]::ToSingle([BitConverter]::GetBytes($b), 0)
    Write-Host ("  +0x{0:X4}  变 {1,3} 次   0x{2:X8} -> 0x{3:X8}   [{4:N3} -> {5:N3}]" -f `
        $_.Off, $_.Diff, $_.V0, $_.V1, $fa, $fb)
}

$sorted | ForEach-Object { "+0x{0:X4} diff={1} 0x{2:X8} 0x{3:X8}" -f $_.Off, $_.Diff, $_.V0, $_.V1 } |
    Set-Content 'C:\ProgramData\status_diff.txt' -Encoding UTF8
Write-Host ""
Write-Host "完整结果：C:\ProgramData\status_diff.txt" -ForegroundColor Green
