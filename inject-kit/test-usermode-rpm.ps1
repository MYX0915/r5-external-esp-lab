<#
.SYNOPSIS
    用户态读取能力测试：验证 OpenProcess / ReadProcessMemory 是否可用

.DESCRIPTION
    用于判定「能否绕过内核驱动，用纯用户态读取 Apex 内存」。

    测试内容：
      1. OpenProcess 获取 PROCESS_VM_READ 句柄
      2. ReadProcessMemory 读模块基址
      3. ReadProcessMemory 读已知数据

    结果判读：
      OpenProcess 失败 (错误 5)  → EAC 剥离句柄，必须用内核驱动
      OpenProcess 成功但读取失败 → 页保护问题，可能部分可读
      全部成功                   → 可以改用纯用户态，无需重复重启

.EXAMPLE
    .\test-usermode-rpm.ps1
#>
param(
    [string]$ProcName = 'r5apex_dx12'
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class UMRead {
    [DllImport("kernel32.dll", SetLastError=true)]
    public static extern IntPtr OpenProcess(uint access, bool inherit, int pid);

    [DllImport("kernel32.dll", SetLastError=true)]
    public static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, int size, out IntPtr read);

    [DllImport("kernel32.dll", SetLastError=true)]
    public static extern bool CloseHandle(IntPtr h);

    public static int LastError() { return Marshal.GetLastWin32Error(); }
}
'@ -ErrorAction SilentlyContinue

$PROCESS_VM_READ = 0x0010
$PROCESS_QUERY_INFORMATION = 0x0400
$PROCESS_QUERY_LIMITED_INFORMATION = 0x1000

Write-Host "===== 用户态读取能力测试 =====" -ForegroundColor Cyan
Write-Host ""

$p = Get-Process $ProcName -ErrorAction SilentlyContinue
if (-not $p) {
    Write-Host "✗ 游戏进程 $ProcName 未运行" -ForegroundColor Red
    return
}
Write-Host ("进程: {0}  PID={1}" -f $p.ProcessName, $p.Id)
Write-Host ("模块基址(托管视角): 0x{0:X}" -f $p.MainModule.BaseAddress.ToInt64())
Write-Host ""

# ---------- 1. OpenProcess ----------
Write-Host "[1] OpenProcess(PROCESS_VM_READ)" -ForegroundColor Yellow
$h = [UMRead]::OpenProcess(($PROCESS_VM_READ -bor $PROCESS_QUERY_LIMITED_INFORMATION), $false, $p.Id)
if ($h -eq [IntPtr]::Zero) {
    $err = [UMRead]::LastError()
    Write-Host ("    ✗ 失败  错误码 {0}" -f $err) -ForegroundColor Red
    switch ($err) {
        5  { Write-Host "       → ERROR_ACCESS_DENIED：EAC 剥离了句柄权限" -ForegroundColor Red
             Write-Host "       → 必须使用内核驱动读取" -ForegroundColor Red }
        87 { Write-Host "       → ERROR_INVALID_PARAMETER" }
        default { Write-Host "       → 未知错误" }
    }
    Write-Host ""
    Write-Host "结论：用户态不可用" -ForegroundColor Red
    return
}
Write-Host ("    ✓ 成功  句柄=0x{0:X}" -f $h.ToInt64()) -ForegroundColor Green

# ---------- 2. 读模块头 ----------
Write-Host ""
Write-Host "[2] ReadProcessMemory 读模块头（MZ）" -ForegroundColor Yellow
$buf = New-Object byte[] 64
$read = [IntPtr]::Zero
$ok = [UMRead]::ReadProcessMemory($h, $p.MainModule.BaseAddress, $buf, 64, [ref]$read)
if ($ok) {
    $sig = [System.Text.Encoding]::ASCII.GetString($buf, 0, 2)
    Write-Host ("    ✓ 成功  读到 {0} 字节  签名='{1}'" -f $read.ToInt64(), $sig) -ForegroundColor Green
} else {
    $err = [UMRead]::LastError()
    Write-Host ("    ✗ 失败  错误码 {0}" -f $err) -ForegroundColor Red
    if ($err -eq 299) { Write-Host "       → ERROR_PARTIAL_COPY：页不可读或进程受保护" -ForegroundColor Red }
}

# ---------- 3. 读驱动日志里的实体数组（如果存在）----------
Write-Host ""
Write-Host "[3] 读实体数组（需要驱动提供过地址）" -ForegroundColor Yellow
$arrAddr = $null
$fl = 'C:\ProgramData\sc_findlocal.txt'
if (Test-Path $fl) {
    $line = Get-Content $fl -Encoding UTF8 | Where-Object { $_ -match 'arr=0x([0-9A-F]+)' } | Select-Object -First 1
    if ($line -match 'arr=0x([0-9A-F]+)') { $arrAddr = [Convert]::ToInt64($Matches[1], 16) }
}
if ($arrAddr) {
    Write-Host ("    实体数组地址: 0x{0:X}" -f $arrAddr)
    $buf2 = New-Object byte[] 32
    $read2 = [IntPtr]::Zero
    $ok2 = [UMRead]::ReadProcessMemory($h, [IntPtr]$arrAddr, $buf2, 32, [ref]$read2)
    if ($ok2) {
        $first = [BitConverter]::ToUInt64($buf2, 0)
        Write-Host ("    ✓ 成功  第一个实体实例 = 0x{0:X}" -f $first) -ForegroundColor Green
    } else {
        Write-Host ("    ✗ 失败  错误码 {0}" -f [UMRead]::LastError()) -ForegroundColor Red
    }
} else {
    Write-Host "    跳过（没有 findlocal 输出）" -ForegroundColor DarkGray
}

[void][UMRead]::CloseHandle($h)

Write-Host ""
Write-Host "===== 结论 =====" -ForegroundColor Cyan
Write-Host "如果 [1] 成功且 [2] 成功 → 用户态可读，逻辑可全部搬到用户态"
Write-Host "如果 [1] 失败 → 必须保留内核驱动"
Write-Host ""
Write-Host "注意：即使用户态可读，内核驱动仍需保留用于写入（RPM 只有读权限）"
Write-Host "      以及驱动独有的能力（无句柄、绕过页保护）"
