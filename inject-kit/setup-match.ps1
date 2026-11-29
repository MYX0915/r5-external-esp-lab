# setup-match.ps1 —— 开局一条龙（绕过旧驱动的 findlocal bug）
#
# 用法:
#   .\setup-match.ps1                   识别玩家 + 定位表，输出准备就绪
#   .\setup-match.ps1 -TestRow 70       对若干敌人应用「伪装+指定行」
#
param(
    [int]$TestRow = 0,
    [int]$Count = 3,
    [string]$OurTeam = "2"
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null
Set-Location 'E:\Users\MYX\Desktop\test-game\inject-kit'
. .\sc-send.ps1

function Log($s) { Write-Host $s }

# ---------- 1) findlocal 并挑出正确候选 ----------
Log "=== findlocal ==="
Send-Req "findlocal`r`n" | Out-Null
Start-Sleep -Seconds 6

$cands = @()
foreach ($l in (Get-Content C:\ProgramData\sc_findlocal.txt -Encoding UTF8 -EA SilentlyContinue)) {
    if ($l -match '^idx=(\d+) inst=(0x[0-9A-F]+) ser=(\d+) hp=(-?\d+) team=(-?\d+)') {
        $cands += [pscustomobject]@{
            Idx = [int]$Matches[1]; Inst = $Matches[2]; Ser = [int]$Matches[3]
            Hp = [int]$Matches[4]; Team = [int]$Matches[5]
        }
    }
}
Log "  候选 $($cands.Count) 个"
foreach ($c in $cands) {
    $tag = if ($c.Hp -gt 0 -and $c.Team -ge 1 -and $c.Team -le 60) { ' ★ 采纳' } else { '   （垃圾）' }
    Log ("    idx={0,-6} ser={1,-6} hp={2,-4} team={3,-3}{4}" -f $c.Idx, $c.Ser, $c.Hp, $c.Team, $tag)
}

$best = $cands | Where-Object { $_.Hp -gt 0 -and $_.Team -ge 1 -and $_.Team -le 60 } | Select-Object -First 1
if (-not $best) { Log "  ✗ 没有合法候选，可能还没落地"; exit 1 }

Send-Req ("setlocal " + $best.Idx + " " + $best.Ser + "`r`n") | Out-Null
Start-Sleep -Seconds 3
$tick = (Get-Content C:\ProgramData\kmaplog.txt | Select-String 'esp tick' | Select-Object -Last 1).Line
Log "  setlocal idx=$($best.Idx) ser=$($best.Ser)"
Log "  $tick"
if ($tick -notmatch 'ok=1') { Log "  ⚠ ESP 未就绪" }

# ---------- 2) 表基址 ----------
Log ""
Log "=== 表基址 ==="
$tbLine = (Get-Content C:\ProgramData\kmaplog.txt | Select-String '采纳表基址|新表基址' | Select-Object -Last 1).Line
$tb = $null
if ($tbLine -match '0x([0-9A-F]{6,})') { $tb = $Matches[1] }

$mod = $null
$ml = (Get-Content C:\ProgramData\kmaplog.txt | Select-String 'loop start, module=' | Select-Object -Last 1).Line
if ($ml -match 'module=0x([0-9A-F]+)') { $mod = $Matches[1] }

function TestTab($hexAddr) {
    if (-not $hexAddr) { return $false }
    $u = [Convert]::ToUInt64($hexAddr, 16)
    $a = ($u + [uint64](50 * 52)).ToString("X")
    Send-Req ("p 0x" + $a + "`r`n") | Out-Null
    Start-Sleep -Milliseconds 800
    $ln = (Get-Content C:\ProgramData\kmaplog.txt | Select-String ("probe 0x" + $a) | Select-Object -Last 1).Line
    return ($ln -match '0F 67 40 C0')
}

if ($tb -and (TestTab $tb)) {
    Log "  缓存有效 tabbase=0x$tb"
    Send-Req "tabbase 0x$tb`r`n" | Out-Null
    Start-Sleep -Seconds 2
} else {
    Log "  缓存失效，扫描中（约 100 秒）..."
    Send-Req "scan32 0xC040670F`r`n" | Out-Null
    for ($i = 0; $i -lt 50; $i++) {
        Start-Sleep -Seconds 3
        if (Test-Path C:\ProgramData\sc_scan32.txt) { Start-Sleep -Seconds 1; break }
        if (($i % 10) -eq 0) { Log "    ...$(($i+1)*3) 秒" }
    }
    $tb = ((Get-Content C:\ProgramData\kmaplog.txt | Select-String '采纳表基址' | Select-Object -Last 1).Line -replace '.*0x', '')
    if ($tb) { Log "  新表基址 = 0x$tb" } else { Log "  ✗ 扫描失败"; exit 1 }
}

if (-not $mod) { Log "  ✗ 拿不到 module base"; exit 1 }

# ---------- 3) 可选：对敌人应用测试行 ----------
if ($TestRow -gt 0) {
    Log ""
    Log "=== 应用测试：伪装 team=$OurTeam + contexts=$TestRow ==="
    $vt = [Convert]::ToUInt64($mod, 16) + [uint64]0x30C1150
    Send-Req ("ent 0x" + $vt.ToString("X") + "`r`n") | Out-Null
    Start-Sleep -Seconds 4
    $ents = Get-Content C:\ProgramData\sc_ents.txt -Encoding UTF8 -EA SilentlyContinue |
            Where-Object { $_ -match '^0x' } | ForEach-Object { ($_ -split ' ')[0] }
    Log "  C_Player 共 $($ents.Count) 个"

    $rowHex = '{0:X2}' -f $TestRow
    $ctxBytes = "$rowHex$rowHex" + "FF08"
    $done = 0
    foreach ($e in $ents) {
        if ($done -ge $Count) { break }
        if ($e -eq $best.Inst) { continue }
        $ei = [Convert]::ToUInt64($e.Substring(2), 16)
        Send-Req ("hptest " + $e + "`r`n") | Out-Null
        Start-Sleep -Milliseconds 900
        $txt = Get-Content C:\ProgramData\sc_hp.txt -Encoding UTF8 -EA SilentlyContinue
        $hp = 0; $tm = 0
        foreach ($l in $txt) {
            if ($l -match 'm_iHealth\s+(\d+)' -and $Matches[1].Length -lt 5) { $hp = [int]$Matches[1] }
            if ($l -match 'm_iTeamNum\s+(\d+)' -and $Matches[1].Length -lt 5) { $tm = [int]$Matches[1] }
        }
        if ($hp -le 0 -or $hp -gt 200) { continue }
        if ($tm -eq [int]$OurTeam) { continue }   # 队友不碰

        Send-Req ("w 0x" + ($ei + 0x340).ToString("X") + " 02000000`r`n") | Out-Null; Start-Sleep -Milliseconds 250
        Send-Req ("w 0x" + ($ei + 0x2A0).ToString("X") + " " + $ctxBytes + "`r`n") | Out-Null; Start-Sleep -Milliseconds 250
        Send-Req ("w 0x" + ($ei + 0x2A4).ToString("X") + " " + $ctxBytes + "`r`n") | Out-Null; Start-Sleep -Milliseconds 250
        Send-Req ("w 0x" + ($ei + 0x2A8).ToString("X") + " 03000000`r`n") | Out-Null; Start-Sleep -Milliseconds 250
        Send-Req ("w 0x" + ($ei + 0x2AC).ToString("X") + " 0000803F`r`n") | Out-Null; Start-Sleep -Milliseconds 250
        Send-Req ("w 0x" + ($ei + 0x2B4).ToString("X") + " 01000000`r`n") | Out-Null; Start-Sleep -Milliseconds 250

        Log ("  {0}  hp={1,-4} 原team={2,-3} → 伪装team={3} + row {4}" -f $e, $hp, $tm, $OurTeam, $TestRow)
        $done++
    }
    Log "  已处理 $done 个"
}

Log ""
Log "=== 就绪 ==="
Log "  本地玩家 idx=$($best.Idx) ser=$($best.Ser) team=$($best.Team)"
Log "  表基址   0x$tb"
Log "  模块基址 0x$mod"
