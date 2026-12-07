# probe-tail.ps1 -- 快速发命令并只取日志尾部新增行（不整文件读 44MB 日志）
# 用法: . .\probe-tail.ps1 ; Probe-One 0x1A0809CE0 0x18
$script:LOG = 'C:\ProgramData\kmaplog.txt'

function Get-LogTail([int]$bytes = 16384) {
    $fs = [IO.File]::Open($script:LOG, 'Open', 'Read', 'ReadWrite')
    try {
        $len = $fs.Length
        $start = [Math]::Max(0, $len - $bytes)
        $fs.Seek($start, 'Begin') | Out-Null
        $buf = New-Object byte[] ($len - $start)
        $fs.Read($buf, 0, $buf.Length) | Out-Null
        return [Text.Encoding]::UTF8.GetString($buf)
    } finally { $fs.Dispose() }
}

function Send-Cmd([string]$cmd) {
    . (Join-Path $PSScriptRoot 'sc-send.ps1')
    Send-Req ($cmd + "`r`n") | Out-Null
}

function Probe-Mem([uint64]$addr) {
    Send-Cmd ("p 0x{0:X}" -f $addr)
    Start-Sleep -Milliseconds 320
    $tail = Get-LogTail 8192
    $m = [regex]::Matches($tail, 'probe 0x[0-9A-Fa-f]+ status=0x[0-9A-Fa-f]+ got=. first8=([0-9A-Fa-f ]+)')
    if ($m.Count -eq 0) { return $null }
    return ($m[$m.Count - 1].Groups[1].Value.Trim())
}

function HexToFloats([string]$hex) {
    if (-not $hex) { return @() }
    $bytes = $hex -split ' ' | ForEach-Object { [Convert]::ToByte($_, 16) }
    $out = @()
    for ($i = 0; $i + 4 -le $bytes.Length; $i += 4) {
        $out += [BitConverter]::ToSingle($bytes, $i)
    }
    return $out
}
