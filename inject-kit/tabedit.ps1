# tabedit.ps1 —— 全局高亮表行编辑（带自动备份）
#
# 用法:
#   .\tabedit.ps1 -Base 0x1328430E4 -Row 28 -Action dump     读该行全部字段
#   .\tabedit.ps1 -Base 0x1328430E4 -Row 28 -Action green    备份 + 改绿色
#   .\tabedit.ps1 -Base 0x1328430E4 -Row 28 -Action red      备份 + 改红色
#   .\tabedit.ps1 -Action restore                            还原上次备份
#   .\tabedit.ps1 -Action info                               查看备份状态
#
# 表基址用 scan32 得到，每次启动游戏都会变
#   表基址 = 命中地址 - 50 * 0x34  （注意 0x34 = 52 十进制）

param(
    [string]$Base = "",
    [int]$Row = -1,
    [ValidateSet('dump','green','red','blue','cyan','restore','info')]
    [string]$Action = 'dump'
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null
Set-Location 'E:\Users\MYX\Desktop\test-game\inject-kit'
. .\sc-send.ps1

function GetDw([string]$hexaddr) {
    Send-Req ("p 0x" + $hexaddr + "`r`n") | Out-Null
    Start-Sleep -Milliseconds 420
    $ln = (Get-Content C:\ProgramData\kmaplog.txt | Select-String ("probe 0x" + $hexaddr) | Select-Object -Last 1).Line
    if ($ln -match 'first8=([0-9A-F ]{23})') {
        $bb = $Matches[1].Trim() -split ' '
        $v = [uint64]0
        for ($k = 3; $k -ge 0; $k--) { $v = ($v -shl 8) -bor [Convert]::ToUInt32($bb[$k + 1], 16) }
        return $v
    }
    return $null
}
function SendW([string]$hexaddr, [string]$hexbytes) {
    Send-Req ("w 0x" + $hexaddr + " " + $hexbytes + "`r`n") | Out-Null
    Start-Sleep -Milliseconds 350
}
function ToF32([uint64]$v) {
    return [BitConverter]::ToSingle([BitConverter]::GetBytes([uint32]$v), 0)
}

if ($Action -eq 'restore') {
    Send-Req "restore`r`n" | Out-Null
    Start-Sleep -Seconds 1
    Get-Content C:\ProgramData\kmaplog.txt | Select-String 'restore' | Select-Object -Last 1 | ForEach-Object { "  " + $_.Line }
    exit
}
if ($Action -eq 'info') {
    Send-Req "bakinfo`r`n" | Out-Null
    Start-Sleep -Seconds 1
    Get-Content C:\ProgramData\sc_backup.txt -Encoding UTF8 -EA SilentlyContinue | ForEach-Object { "  $_" }
    exit
}

if (-not $Base -or $Row -lt 0) {
    "用法: .\tabedit.ps1 -Base 0x<表基址> -Row <行号> -Action <dump|green|red|blue|cyan>"
    exit 1
}

$baseU = [Convert]::ToUInt64($Base.Replace('0x',''), 16)
$rowU = $baseU + [uint64]($Row * 52)    # 0x34 = 52
"表基址 = 0x$($baseU.ToString('X'))"
"行 $Row  = 0x$($rowU.ToString('X'))"
""

$fields = @(
    @{N='functionBits'; O=0x00; T='hex'},
    @{N='color.R';      O=0x04; T='flt'},
    @{N='color.G';      O=0x08; T='flt'},
    @{N='color.B';      O=0x0C; T='flt'},
    @{N='param1[0]';    O=0x10; T='flt'},
    @{N='param1[1]';    O=0x14; T='flt'},
    @{N='param1[2]';    O=0x18; T='flt'},
    @{N='nearFade';     O=0x1C; T='flt'},
    @{N='farFade';      O=0x20; T='flt'},
    @{N='flags';        O=0x2C; T='hex'},
    @{N='visibility';   O=0x30; T='hex'}
)

if ($Action -eq 'dump') {
    foreach ($f in $fields) {
        $v = GetDw (($rowU + $f.O).ToString("X"))
        if ($null -eq $v) { "  {0,-14} <读取失败>" -f $f.N; continue }
        if ($f.T -eq 'flt') { "  {0,-14} 0x{1:X8}   {2}" -f $f.N, $v, [math]::Round((ToF32 $v), 4) }
        else                { "  {0,-14} 0x{1:X8}" -f $f.N, $v }
    }
    exit
}

# 备份 + 改色
$colors = @{
    'green' = '00000000' + '0000803F' + '00000000'   # (0,1,0)
    'red'   = '0000803F' + '00000000' + '00000000'   # (1,0,0)
    'blue'  = '00000000' + '00000000' + '0000803F'   # (0,0,1)
    'cyan'  = '00000000' + '0000803F' + '0000803F'   # (0,1,1)
}
"=== 备份 row $Row 原始 52 字节 ==="
Send-Req ("bak 0x" + $rowU.ToString("X") + " 52`r`n") | Out-Null
Start-Sleep -Seconds 1
Get-Content C:\ProgramData\kmaplog.txt | Select-String 'bak ok|bak:' | Select-Object -Last 1 | ForEach-Object { "  " + $_.Line }
"=== 改色为 $Action ==="
SendW (($rowU + 0x04).ToString("X")) $colors[$Action]
Send-Req ("w 0x" + ($rowU + 0x04).ToString("X") + " " + $colors[$Action] + "`r`n") | Out-Null
Start-Sleep -Milliseconds 600
Get-Content C:\ProgramData\kmaplog.txt | Select-String 'w 0x' | Select-Object -Last 1 | ForEach-Object { "  " + $_.Line }
"=== 回读 ==="
foreach ($o in @(0x04,0x08,0x0C)) {
    $v = GetDw (($rowU + $o).ToString("X"))
    if ($null -ne $v) { "  +0x{0:X2}  {1}" -f $o, [math]::Round((ToF32 $v), 4) }
}
""
"还原命令: .\tabedit.ps1 -Action restore"
