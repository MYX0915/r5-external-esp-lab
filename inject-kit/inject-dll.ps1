<#
.SYNOPSIS
    通过内核驱动把 DLL 注入游戏进程（LoadLibraryA shellcode 方式）

.DESCRIPTION
    流程
      ① 驱动 peb 命令 → 取目标进程 PEB 地址
      ② 用 rdm 遍历 PEB->Ldr->InLoadOrderModuleList 找到 kernel32.dll 基址
      ③ 解析 kernel32 导出表 → LoadLibraryA 地址
      ④ 构造位置无关 shellcode：
            sub  rsp, 0x28
            lea  rcx, [rip+disp32]      ; 指向同一块内存里的 DLL 路径
            mov  rax, LoadLibraryA
            call rax
            add  rsp, 0x28
            ret
            "C:\...\esp.dll", 0
      ⑤ 驱动 inject 命令 → 分配 RWX、写入、创建线程执行

    为什么用 LoadLibraryA 而不是手动映射
      手动映射需要处理重定位、导入表、TLS、异常目录，代码量大几倍
      先用最简方式验证链路通不通，通了再考虑升级

.PARAMETER DllPath
    要注入的 DLL 完整路径

.PARAMETER Wait
    注入后等待多少秒再读日志

.EXAMPLE
    .\inject-dll.ps1 -DllPath "E:\...\bin\esp.dll"
#>
param(
    [string]$DllPath = '',
    [int]$Wait = 4
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')

if (-not $DllPath) { $DllPath = Join-Path $here 'bin\esp.dll' }
if (-not (Test-Path $DllPath)) { Write-Host "DLL 不存在: $DllPath" -ForegroundColor Red; return }
$DllPath = (Resolve-Path $DllPath).Path
Write-Host "DLL: $DllPath  ($([math]::Round((Get-Item $DllPath).Length/1KB,0)) KB)" -ForegroundColor Cyan

$LOG = 'C:\ProgramData\kmaplog.txt'

function Read-LogSince([int64]$from) {
    if (-not (Test-Path $LOG)) { return '' }
    $fs = [System.IO.File]::Open($LOG, 'Open', 'Read', 'ReadWrite')
    try {
        $len = $fs.Length
        if ($len -le $from) { return '' }
        [void]$fs.Seek($from, 'Begin')
        $n = [int]($len - $from)
        $b = New-Object byte[] $n
        [void]$fs.Read($b, 0, $n)
        return [System.Text.Encoding]::UTF8.GetString($b)
    } finally { $fs.Dispose() }
}
function Log-Size { if (Test-Path $LOG) { (Get-Item $LOG).Length } else { 0 } }

function Rd-Bytes([uint64]$addr, [int]$len) {
    $r = Drv-ReadBatch @(@{ Addr = $addr; Len = $len }, @{ Addr = $addr; Len = $len })
    if ($r -is [byte[]] -and $r.Length -ge $len) { return , ([byte[]]$r) }
    if ($r -and $null -ne $r[0] -and $r[0].Length -ge $len) { return , ([byte[]]$r[0]) }
    return $null
}
function Rd-U64([uint64]$a) { $b = Rd-Bytes $a 8; if ($b) { return [BitConverter]::ToUInt64($b, 0) } else { return [uint64]0 } }
function Rd-U32([uint64]$a) { $b = Rd-Bytes $a 4; if ($b) { return [BitConverter]::ToUInt32($b, 0) } else { return [uint32]0 } }
function Rd-U16([uint64]$a) { $b = Rd-Bytes $a 2; if ($b) { return [BitConverter]::ToUInt16($b, 0) } else { return [uint16]0 } }

# ---------------- 1) 取 PEB ----------------
Write-Host "`n[1] 请求 PEB 地址..." -ForegroundColor Yellow
$mark = Log-Size
Send-Req "peb`r`n" | Out-Null
Start-Sleep -Milliseconds 900
$txt = Read-LogSince $mark
$peb = [uint64]0
if ($txt -match 'peb=0x([0-9A-Fa-f]+)') { $peb = [Convert]::ToUInt64($Matches[1], 16) }
if ($peb -eq 0) {
    Write-Host "  拿不到 PEB。日志：" -ForegroundColor Red
    $txt -split "`r?`n" | Where-Object { $_ } | Select-Object -Last 5 | ForEach-Object { "    $_" }
    Write-Host "  确认驱动是新版（含 peb/inject 命令），当前加载的可能是旧版" -ForegroundColor Yellow
    return
}
Write-Host ("  PEB = 0x{0:X}" -f $peb) -ForegroundColor Green

# ---------------- 2) 遍历 Ldr 找 kernel32 ----------------
Write-Host "[2] 遍历模块列表..." -ForegroundColor Yellow
$ldr = Rd-U64 ($peb + 0x18)
if ($ldr -eq 0) { Write-Host "  PEB->Ldr 为空" -ForegroundColor Red; return }
$head = $ldr + 0x10
$cur = Rd-U64 $head
$k32 = [uint64]0
$found = @()
$guard = 0
while ($cur -ne 0 -and $cur -ne $head -and $guard -lt 300) {
    $guard++
    $dllBase = Rd-U64 ($cur + 0x30)
    $nameLen = Rd-U16 ($cur + 0x58)
    $nameBuf = Rd-U64 ($cur + 0x60)
    if ($nameLen -gt 0 -and $nameLen -lt 512 -and $nameBuf -ne 0) {
        $nb = Rd-Bytes $nameBuf $nameLen
        if ($nb) {
            $nm = [System.Text.Encoding]::Unicode.GetString($nb)
            $found += $nm
            if ($nm -ieq 'kernel32.dll' -and $k32 -eq 0) { $k32 = $dllBase }
        }
    }
    $cur = Rd-U64 $cur
}
Write-Host ("  枚举到 {0} 个模块，前 6 个: {1}" -f $found.Count, (($found | Select-Object -First 6) -join ', ')) -ForegroundColor Gray
if ($k32 -eq 0) { Write-Host "  没找到 kernel32.dll" -ForegroundColor Red; return }
Write-Host ("  kernel32 = 0x{0:X}" -f $k32) -ForegroundColor Green

# ---------------- 3) 解析导出表找 LoadLibraryA ----------------
Write-Host "[3] 解析 kernel32 导出表..." -ForegroundColor Yellow
$e_lfanew = Rd-U32 ($k32 + 0x3C)
$exportRva = Rd-U32 ($k32 + $e_lfanew + 0x18 + 0x70)
if ($exportRva -eq 0) { Write-Host "  导出目录为空" -ForegroundColor Red; return }
$exp = $k32 + $exportRva
$numNames = Rd-U32 ($exp + 0x18)
$addrFuncs = $k32 + (Rd-U32 ($exp + 0x1C))
$addrNames = $k32 + (Rd-U32 ($exp + 0x20))
$addrOrds  = $k32 + (Rd-U32 ($exp + 0x24))
Write-Host ("  导出函数名数量 {0}" -f $numNames) -ForegroundColor Gray

$lla = [uint64]0
for ($i = 0; $i -lt $numNames -and $lla -eq 0; $i++) {
    $nRva = Rd-U32 ($addrNames + $i * 4)
    if ($nRva -eq 0) { continue }
    $nb = Rd-Bytes ($k32 + $nRva) 32
    if (-not $nb) { continue }
    $zero = [Array]::IndexOf($nb, [byte]0)
    if ($zero -lt 0) { $zero = $nb.Length }
    if ($zero -eq 0) { continue }
    $nm = [System.Text.Encoding]::ASCII.GetString($nb, 0, $zero)
    if ($nm -eq 'LoadLibraryA') {
        $ord = Rd-U16 ($addrOrds + $i * 2)
        $fRva = Rd-U32 ($addrFuncs + $ord * 4)
        $lla = $k32 + $fRva
    }
}
if ($lla -eq 0) { Write-Host "  没找到 LoadLibraryA" -ForegroundColor Red; return }
Write-Host ("  LoadLibraryA = 0x{0:X}" -f $lla) -ForegroundColor Green

# ---------------- 4) 构造 shellcode ----------------
Write-Host "[4] 构造 shellcode..." -ForegroundColor Yellow
$pathBytes = [System.Text.Encoding]::ASCII.GetBytes($DllPath + [char]0)
$sc = New-Object System.Collections.Generic.List[byte]

# sub rsp, 0x28
$sc.AddRange([byte[]](0x48, 0x83, 0xEC, 0x28))
# lea rcx, [rip+disp32]   ; disp32 = pathOffset - (4+7)
$pathOffset = 4 + 7 + 10 + 2 + 4 + 1     # = 28 = 0x1C
$disp = $pathOffset - 11
$sc.AddRange([byte[]](0x48, 0x8D, 0x0D))
$sc.AddRange([BitConverter]::GetBytes([int32]$disp))
# mov rax, LoadLibraryA
$sc.AddRange([byte[]](0x48, 0xB8))
$sc.AddRange([BitConverter]::GetBytes([uint64]$lla))
# call rax
$sc.AddRange([byte[]](0xFF, 0xD0))
# add rsp, 0x28
$sc.AddRange([byte[]](0x48, 0x83, 0xC4, 0x28))
# ret
$sc.Add(0xC3)
# path
$sc.AddRange($pathBytes)

$hex = (($sc) | ForEach-Object { '{0:X2}' -f $_ }) -join ''
Write-Host ("  shellcode {0} 字节，路径偏移 0x{1:X}" -f $sc.Count, $pathOffset) -ForegroundColor Gray
Write-Host ("  前 28 字节: {0}" -f (($hex.Substring(0,56) -split '(.{2})' | Where-Object { $_ }) -join ' ')) -ForegroundColor DarkGray

# ---------------- 5) 注入（ACG 兼容：LoadLibraryA 当线程入口）----------------
Write-Host "[5] 注入..." -ForegroundColor Yellow
Write-Host ("  方式: RtlCreateUserThread(StartAddress=LoadLibraryA, StartParameter=路径)")
Write-Host ("  Apex 开了 ACG，不能分配可执行内存，所以不写 shellcode，直接让 LoadLibraryA 当入口")

$llaHex  = ('{0:X}' -f $lla)
$pathHex = (($pathBytes) | ForEach-Object { '{0:X2}' -f $_ }) -join ''
Write-Host ("  LoadLibraryA = 0x{0:X}   路径 {1} 字节" -f $lla, $pathBytes.Length) -ForegroundColor Gray

$mark2 = Log-Size
Send-Req ("injlla " + $llaHex + " " + $pathHex + "`r`n") | Out-Null
Start-Sleep -Seconds $Wait
$txt2 = Read-LogSince $mark2
$ok = $false

foreach ($ln in ($txt2 -split "`r?`n")) {
    if ($ln -match '\[injlla\]') {
        Write-Host "  $ln" -ForegroundColor Gray
        if ($ln -match 'stA=0x([0-9A-Fa-f]+) stT=0x([0-9A-Fa-f]+)') {
            $stA = [Convert]::ToUInt32($Matches[1], 16)
            $stT = [Convert]::ToUInt32($Matches[2], 16)
            Write-Host ""
            if ($stA -eq 0 -and $stT -eq 0) {
                Write-Host "  ✅ 注入成功" -ForegroundColor Green
                $ok = $true
            } elseif ($stA -ne 0) {
                Write-Host ("  ⚠ 分配失败 0x{0:X}" -f $stA) -ForegroundColor Yellow
                if ($stA -eq 0xC000000D) { Write-Host "    参数无效：可能 ACG 连 RW 也限制了，或进程受限" -ForegroundColor Gray }
                if ($stA -eq 0xC0000022) { Write-Host "    拒绝访问：进程受保护" -ForegroundColor Gray }
            } else {
                Write-Host ("  ⚠ 建线程失败 0x{0:X}" -f $stT) -ForegroundColor Yellow
                if ($stT -eq 0xC0000001) { Write-Host "    STATUS_UNSUCCESSFUL：线程创建被拦截（EAC 的线程回调）" -ForegroundColor Gray }
                if ($stT -eq 0xC0000022) { Write-Host "    拒绝访问" -ForegroundColor Gray }
            }
        }
    }
}

if ($ok) {
    Write-Host ""
    Write-Host "  DLL 已加载，Present hook 应已挂上" -ForegroundColor Green
    Write-Host "  回到游戏画面看方框；重启游戏即可卸载" -ForegroundColor Gray
} elseif (-not ($txt2 -match '\[injlla\]')) {
    Write-Host "  日志里没有 injlla 结果——驱动还是旧版（135168 那版没有 injlla）" -ForegroundColor Yellow
    Write-Host "  需要：关游戏 -> 重新映射 135680 版驱动 -> 再开游戏" -ForegroundColor Yellow
}