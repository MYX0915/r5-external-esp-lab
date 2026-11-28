# readtab.ps1 —— 读取全局高亮表指定行的全部字段
# 用法: .\readtab.ps1 0x132843B0C
param([string]$RowAddr)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null
Set-Location 'E:\Users\MYX\Desktop\test-game\inject-kit'
. .\sc-send.ps1

function GetDw([string]$hexaddr) {
    Send-Req ("p 0x" + $hexaddr + "`r`n") | Out-Null
    Start-Sleep -Milliseconds 450
    $ln = (Get-Content C:\ProgramData\kmaplog.txt | Select-String ("probe 0x" + $hexaddr) | Select-Object -Last 1).Line
    if ($ln -match 'first8=([0-9A-F ]{23})') {
        $bb = $Matches[1].Trim() -split ' '
        $v = [uint64]0
        for ($k = 3; $k -ge 0; $k--) { $v = ($v -shl 8) -bor [Convert]::ToUInt32($bb[$k + 1], 16) }
        return $v
    }
    return $null
}
function ToF32([uint64]$v) {
    $b4 = [BitConverter]::GetBytes([uint32]$v)
    return [BitConverter]::ToSingle($b4, 0)
}

$base = [Convert]::ToUInt64($RowAddr.Replace('0x','').Replace('0X',''), 16)
"row 地址 = 0x" + $base.ToString("X")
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
    @{N='focusedIn';    O=0x24; T='hex'},
    @{N='focusedOut';   O=0x28; T='hex'},
    @{N='flags';        O=0x2C; T='hex'},
    @{N='visibility';   O=0x30; T='hex'}
)
foreach ($f in $fields) {
    $v = GetDw (($base + $f.O).ToString("X"))
    if ($null -eq $v) { "  {0,-14} <读取失败>" -f $f.N; continue }
    if ($f.T -eq 'flt') {
        "  {0,-14} 0x{1:X8}   {2}" -f $f.N, $v, [math]::Round((ToF32 $v), 4)
    } else {
        "  {0,-14} 0x{1:X8}" -f $f.N, $v
    }
}
