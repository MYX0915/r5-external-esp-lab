# apply-glow.ps1 -- 全图应用：敌人橙(row50) / 倒地橙(row50)
# 注意：row 63 / row 70 都没有 postProcess 位，模型描边渲染不出来，只能用 row 50
# 用法: .\apply-glow.ps1 [-EnemyRow 50] [-DownRow 50] [-OurTeam 2]

param(
    [int]$EnemyRow = 50,
    [int]$DownRow  = 50,
    [int]$OurTeam  = 2
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null
Set-Location 'E:\Users\MYX\Desktop\test-game\inject-kit'
. .\sc-send.ps1

function Log($s) { Write-Host $s }
function Hex2([int]$v) { return ('{0:X2}' -f ($v -band 0xFF)) }

# ---- module base ----
$mod = $null
$ml = (Get-Content C:\ProgramData\kmaplog.txt | Select-String 'loop start, module=' | Select-Object -Last 1).Line
if ($ml -match 'module=0x([0-9A-F]+)') { $mod = $Matches[1] }
if (-not $mod) { Log "✗ 拿不到 module base"; exit 1 }

# ---- 本地玩家 inst（从 esp tick 读）----
$selfInst = $null
$tk = (Get-Content C:\ProgramData\kmaplog.txt | Select-String 'esp tick ok=1' | Select-Object -Last 1).Line
if ($tk -match 'inst=(0x[0-9A-F]+)') { $selfInst = [uint64]$Matches[1] }
Log "本地玩家 inst = 0x$($selfInst.ToString('X'))"

# ---- 枚举 ----
$vt = [Convert]::ToUInt64($mod, 16) + [uint64]0x30C1150
Log "vtable = 0x$($vt.ToString('X'))"
Send-Req ("ent 0x" + $vt.ToString("X") + "`r`n") | Out-Null
Start-Sleep -Seconds 8

$ents = Get-Content C:\ProgramData\sc_ents.txt -Encoding UTF8 -EA SilentlyContinue |
        Where-Object { $_ -match '^0x' } | ForEach-Object { ($_ -split ' ')[0] }
Log "C_Player = $($ents.Count) 个"

$enemyCtx = (Hex2 $EnemyRow) + (Hex2 $EnemyRow) + "FF08"
$downCtx  = (Hex2 $DownRow)  + (Hex2 $DownRow)  + "FF08"

$nEnemy = 0; $nDown = 0; $nSkip = 0
foreach ($e in $ents) {
    $ei = [Convert]::ToUInt64($e.Substring(2), 16)
    if ($selfInst -and $ei -eq $selfInst) { continue }

    Send-Req ("hptest " + $e + "`r`n") | Out-Null
    Start-Sleep -Milliseconds 1400
    $txt = Get-Content C:\ProgramData\sc_hp.txt -Encoding UTF8 -EA SilentlyContinue
    $hp = 0; $tm = 0; $bo = 0
    foreach ($l in $txt) {
        if ($l -match 'm_iHealth\s+(\d+)')      { if ($Matches[1].Length -lt 5) { $hp = [int]$Matches[1] } }
        if ($l -match 'm_iTeamNum\s+(\d+)')     { if ($Matches[1].Length -lt 5) { $tm = [int]$Matches[1] } }
        if ($l -match 'm_bleedoutState\s+(\d+)'){ if ($Matches[1].Length -lt 5) { $bo = [int]$Matches[1] } }
    }
    if ($hp -le 0 -or $hp -gt 200)      { $nSkip++; continue }
    if ($tm -lt 1 -or $tm -gt 60)       { $nSkip++; continue }
    if ($tm -eq $OurTeam)               { $nSkip++; continue }   # 队友不碰

    $isDown = ($bo -gt 0 -and $bo -le 8)
    $ctx = if ($isDown) { $downCtx } else { $enemyCtx }
    $row = if ($isDown) { $DownRow } else { $EnemyRow }

    Send-Req ("w 0x" + ($ei + 0x340).ToString("X") + " 02000000`r`n") | Out-Null; Start-Sleep -Milliseconds 260
    Send-Req ("w 0x" + ($ei + 0x2A0).ToString("X") + " " + $ctx + "`r`n") | Out-Null; Start-Sleep -Milliseconds 260
    Send-Req ("w 0x" + ($ei + 0x2A4).ToString("X") + " " + $ctx + "`r`n") | Out-Null; Start-Sleep -Milliseconds 260
    Send-Req ("w 0x" + ($ei + 0x2A8).ToString("X") + " 03000000`r`n") | Out-Null; Start-Sleep -Milliseconds 260
    Send-Req ("w 0x" + ($ei + 0x2AC).ToString("X") + " 0000803F`r`n") | Out-Null; Start-Sleep -Milliseconds 260
    Send-Req ("w 0x" + ($ei + 0x2B4).ToString("X") + " 01000000`r`n") | Out-Null; Start-Sleep -Milliseconds 260

    if ($isDown) {
        $nDown++
        Log ("  倒地 {0}  hp={1,-4} team={2,-3} bleed={3,-2} → row {4} 绿" -f $e, $hp, $tm, $bo, $row)
    } else {
        $nEnemy++
        Log ("  敌人 {0}  hp={1,-4} team={2,-3} → row {3} 橙" -f $e, $hp, $tm, $row)
    }
}

Log ""
Log "=== 完成  敌人 $nEnemy 个 / 倒地 $nDown 个 / 跳过 $nSkip 个 ==="
Log "  敌人 row $EnemyRow  倒地 row $DownRow  队友不碰"
