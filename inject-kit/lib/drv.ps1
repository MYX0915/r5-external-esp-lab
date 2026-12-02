<#
.SYNOPSIS
    驱动原语访问层（用户态）

.DESCRIPTION
    架构说明：
      驱动只提供三个原语，永不改动：
        ① rdm  批量读   —— 一次往返读多段内存
        ② wrm  批量写   —— 一次往返写多处
        ③ ang  高频推送 —— 每 8ms 主动写视角+相机，无需请求

      所有游戏逻辑放在用户态脚本里，改逻辑只需重启脚本，不需要重启系统。

    用法：
      . .\lib\drv.ps1

      # 批量读
      $r = Drv-ReadBatch @{ Addr = 0x7FF7D0B315D8; Len = 0x200000 },
                          @{ Addr = 0x134646060;   Len = 0x400 }
      # $r[0] 是第一段数据 (byte[])

      # 批量写
      Drv-WriteBatch @{ Addr = 0x1346462A0; Bytes = [byte[]](0x32,0,0,0) }

      # 高频视角
      $a = Drv-Angle
      # $a.Pitch / $a.Yaw / $a.CamX / $a.CamY / $a.CamZ / $a.Nonce
#>

$script:DRV_LOG   = 'C:\ProgramData\kmaplog.txt'
$script:DRV_ANG   = 'C:\ProgramData\sc_ang.bin'
$script:DRV_RD    = 'C:\ProgramData\sc_rd.bin'
$script:DRV_REQ_T = 'C:\ProgramData\sc_req.tmp'
$script:DRV_REQ_D = 'C:\ProgramData\sc_req.txt'

if (-not ('DrvNative' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class DrvNative {
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    public static extern bool MoveFileEx(string src, string dst, uint flags);
    public static bool Go(string s, string d) { return MoveFileEx(s, d, 0x1 | 0x8); }
}
'@ -ErrorAction SilentlyContinue
}

# ---------------- 底层：发送请求（不等 ACK，最快路径）----------------
function Drv-Send([string]$text) {
    [IO.File]::WriteAllText($script:DRV_REQ_T, $text)
    [DrvNative]::Go($script:DRV_REQ_T, $script:DRV_REQ_D) | Out-Null
}

# ---------------- 底层：等待日志出现指定标记 ----------------
function Drv-WaitLog([string]$pattern, [int]$timeoutMs = 5000) {
    $pos = 0
    try { $pos = (Get-Item $script:DRV_LOG).Length } catch { $pos = 0 }
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ($sw.ElapsedMilliseconds -lt $timeoutMs) {
        Start-Sleep -Milliseconds 2
        try {
            $fs = [System.IO.File]::Open($script:DRV_LOG, 'Open', 'Read', 'ReadWrite')
            try {
                $len = $fs.Length
                if ($len -gt $pos) {
                    [void]$fs.Seek($pos, 'Begin')
                    $n = [int]($len - $pos)
                    $b = New-Object byte[] $n
                    [void]$fs.Read($b, 0, $n)
                    $pos = $len
                    $chunk = [System.Text.Encoding]::UTF8.GetString($b)
                    if ($chunk -match $pattern) { return $true }
                }
            } finally { $fs.Dispose() }
        } catch { }
    }
    return $false
}

# ---------------- 原语 1：批量读 ----------------
# 参数：@(@{Addr=0x...; Len=0x...}, ...)
# 返回：byte[][]  （每段一个数组，读取失败的段为 $null）
function Drv-ReadBatch {
    param(
        [Parameter(Mandatory = $true)][array]$Ops,
        [int]$TimeoutMs = 8000
    )

    if ($Ops.Count -gt 128) { throw "一次最多 128 段" }

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append("rdm " + $Ops.Count)
    foreach ($op in $Ops) {
        $a = [uint64]$op.Addr
        $l = [int]$op.Len
        if ($l -le 0) { $l = 4 }
        [void]$sb.Append((" {0:X} {1}" -f $a, $l))
    }
    [void]$sb.Append("`r`n")

    Remove-Item $script:DRV_RD -Force -EA SilentlyContinue
    Drv-Send $sb.ToString()

    # 等文件出现且完整
    $deadline = (Get-Date).AddMilliseconds($TimeoutMs)
    $data = $null
    while ((Get-Date) -lt $deadline) {
        Start-Sleep -Milliseconds 3
        try {
            if (Test-Path $script:DRV_RD) {
                $fs = [System.IO.File]::Open($script:DRV_RD, 'Open', 'Read', 'ReadWrite')
                try {
                    $len = $fs.Length
                    if ($len -ge 8) {
                        $b = New-Object byte[] $len
                        [void]$fs.Read($b, 0, $len)
                        $data = $b
                        break
                    }
                } finally { $fs.Dispose() }
            }
        } catch { }
    }

    if (-not $data) { return ,@() }

    $magic = [BitConverter]::ToUInt32($data, 0)
    if ($magic -ne 0x31304452) { return ,@() }   # 'RD01'
    $n = [BitConverter]::ToUInt32($data, 4)

    $results = @()
    $pos = 8
    for ($i = 0; $i -lt $n; $i++) {
        if ($pos + 4 -gt $data.Length) { $results += $null; continue }
        $segLen = [BitConverter]::ToUInt32($data, $pos)
        $pos += 4
        if ($segLen -eq 0 -or $pos + $segLen -gt $data.Length) {
            $results += $null
        } else {
            $seg = New-Object byte[] $segLen
            [Array]::Copy($data, $pos, $seg, 0, $segLen)
            $results += ,$seg
        }
        $pos += $segLen
    }
    return ,$results
}

# ---------------- 便捷：读单个数值 ----------------
function Drv-ReadU32([uint64]$Addr) {
    $r = Drv-ReadBatch @(@{ Addr = $Addr; Len = 4 })
    if ($r.Count -eq 0 -or $null -eq $r[0]) { return $null }
    return [BitConverter]::ToUInt32($r[0], 0)
}

function Drv-ReadU64([uint64]$Addr) {
    $r = Drv-ReadBatch @(@{ Addr = $Addr; Len = 8 })
    if ($r.Count -eq 0 -or $null -eq $r[0]) { return $null }
    return [BitConverter]::ToUInt64($r[0], 0)
}

function Drv-ReadF32([uint64]$Addr) {
    $r = Drv-ReadBatch @(@{ Addr = $Addr; Len = 4 })
    if ($r.Count -eq 0 -or $null -eq $r[0]) { return $null }
    return [BitConverter]::ToSingle($r[0], 0)
}

# ---------------- 原语 2：批量写 ----------------
# 参数：@(@{Addr=0x...; Bytes=[byte[]]...}, ...)
function Drv-WriteBatch {
    param(
        [Parameter(Mandatory = $true)][array]$Ops,
        [int]$TimeoutMs = 5000
    )

    if ($Ops.Count -gt 128) { throw "一次最多 128 处" }

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append("wrm " + $Ops.Count)
    foreach ($op in $Ops) {
        $a = [uint64]$op.Addr
        $bytes = [byte[]]$op.Bytes
        $hex = ($bytes | ForEach-Object { $_.ToString('X2') }) -join ''
        [void]$sb.Append((" {0:X} {1}" -f $a, $hex))
    }
    [void]$sb.Append("`r`n")

    Drv-Send $sb.ToString()
    return (Drv-WaitLog 'wrm done' $TimeoutMs)
}

function Drv-WriteU32([uint64]$Addr, [uint32]$Value) {
    return Drv-WriteBatch @(@{ Addr = $Addr; Bytes = [BitConverter]::GetBytes($Value) })
}

function Drv-WriteBytes([uint64]$Addr, [byte[]]$Bytes) {
    return Drv-WriteBatch @(@{ Addr = $Addr; Bytes = $Bytes })
}

# ---------------- 原语 3：高频视角推送 ----------------
# 驱动每 8ms 更新一次，这里只读文件（约 0.3ms）
function Drv-Angle {
    for ($t = 0; $t -lt 3; $t++) {
        try {
            $fs = [System.IO.File]::Open($script:DRV_ANG, 'Open', 'Read', 'ReadWrite')
            try {
                $b = New-Object byte[] 24
                $got = $fs.Read($b, 0, 24)
            } finally { $fs.Dispose() }
            if ($got -lt 12) { continue }
            $o = [PSCustomObject]@{
                Nonce  = [BitConverter]::ToUInt32($b, 0)
                Pitch  = [BitConverter]::ToSingle($b, 4)
                Yaw    = [BitConverter]::ToSingle($b, 8)
                CamX   = 0.0; CamY = 0.0; CamZ = 0.0
                HasCam = $false
                Valid  = $true
            }
            if ($got -ge 24) {
                $o.CamX = [BitConverter]::ToSingle($b, 12)
                $o.CamY = [BitConverter]::ToSingle($b, 16)
                $o.CamZ = [BitConverter]::ToSingle($b, 20)
                # 相机在原点说明推送线程还没拿到本地玩家实例
                $o.HasCam = -not ($o.CamX -eq 0.0 -and $o.CamY -eq 0.0 -and $o.CamZ -eq 0.0)
            }
            return $o
        } catch {
            Start-Sleep -Milliseconds 1
        }
    }
    return $null
}

# ---------------- 辅助：从日志取模块基址 ----------------
function Drv-ModuleBase {
    # 日志会被 esp tick / glowrow 刷满，-Tail 600 常常取不到 module 行
    # 改为整文件正则取「最后一个」匹配，并缓存
    if ($script:MB_CACHE -and $script:MB_CACHE -ne 0) { return [uint64]$script:MB_CACHE }
    if (-not (Test-Path $script:DRV_LOG)) { return [uint64]0 }

    $txt = [System.IO.File]::ReadAllText($script:DRV_LOG, [System.Text.Encoding]::UTF8)
    $ms = [regex]::Matches($txt, 'module=0x([0-9A-Fa-f]+)')
    if ($ms.Count -eq 0) { return [uint64]0 }

    $v = [Convert]::ToUInt64($ms[$ms.Count - 1].Groups[1].Value, 16)
    $script:MB_CACHE = $v
    return $v
}

function Drv-ModuleBaseReset { $script:MB_CACHE = [uint64]0 }

# ---------------- 辅助：驱动是否在线 ----------------
function Drv-Alive {
    if (-not (Test-Path $script:DRV_LOG)) { return $false }
    $age = ((Get-Date) - (Get-Item $script:DRV_LOG).LastWriteTime).TotalSeconds
    return ($age -lt 20)
}

Write-Host "[drv] 原语层已加载：Drv-ReadBatch / Drv-WriteBatch / Drv-Angle" -ForegroundColor DarkGray
