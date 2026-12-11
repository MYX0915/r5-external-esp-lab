# 把 start-all.ps1 里的映射方式从 kdmapper 换成 KDU
# 原始片段（第 45~63 行左右）：
#   if (-not $mapped) {
#       ...
#       & $kdmapper $driver | Out-Null
#       ...
#   }
# 新逻辑：优先 KDU（可指定 provider），失败再回落 kdmapper。

import io
import re

p = r"E:\Users\MYX\Desktop\test-game\inject-kit\start-all.ps1"
s = io.open(p, encoding="utf-8-sig").read()

# 1) 变量区：新增 kdu 路径与 provider
old_var = "$kdmapper = 'E:\\Users\\MYX\\Desktop\\test-game\\kdmapper\\x64\\Release\\kdmapper_Release.exe'"
new_var = (
    "$kdmapper = 'E:\\Users\\MYX\\Desktop\\test-game\\kdmapper\\x64\\Release\\kdmapper_Release.exe'\n"
    "# KDU（Kernel Driver Utility, hfiref0x/KDU v1.5.0）替换 kdmapper 作为首选映射器。\n"
    "# provider 号按本机 Windows 版本不同而不同，先跑一次：  bin\\kdu.exe -list  查看可用项，\n"
    "# 然后把编号写进 bin\\kdu_prv.txt（只写数字）。未配置时默认 6。\n"
    "$kdu     = Join-Path $root 'bin\\kdu.exe'\n"
    "$kduPrvF = Join-Path $root 'bin\\kdu_prv.txt'\n"
    "$kduPrv  = 6\n"
    "if (Test-Path $kduPrvF) {\n"
    "    $t = (Get-Content $kduPrvF -ErrorAction SilentlyContinue | Select-Object -First 1)\n"
    "    if ($t -match '^\\s*(\\d+)\\s*$') { $kduPrv = [int]$Matches[1] }\n"
    "}"
)
assert s.count(old_var) == 1, s.count(old_var)
s = s.replace(old_var, new_var)

# 2) 映射块：KDU 优先，kdmapper 兜底
start = s.find("if (-not $mapped) {")
end = s.find("# 2) 配置 overlay")
assert 0 < start < end
new_block = """if (-not $mapped) {
    Write-Host "映射驱动中..." -ForegroundColor Yellow
    if (Get-Process r5apex_dx12 -ErrorAction SilentlyContinue) {
        Write-Host "  注意：游戏正在运行，映射可能失败" -ForegroundColor Yellow
    }
    Remove-Item $kmaplog -ErrorAction SilentlyContinue

    $ok = $false

    # --- 首选：KDU ---
    if (Test-Path $kdu) {
        Write-Host "  使用 KDU（provider $kduPrv）..." -ForegroundColor Cyan
        & $kdu -prv $kduPrv -map $driver 2>&1 | ForEach-Object { "    $_" }
        Start-Sleep -Seconds 3
        $e1 = 0
        if (Test-Path $kmaplog) {
            $e1 = (Get-Content $kmaplog | Select-String '=== entry ===').Count
        }
        if ($e1 -ge 1) { $ok = $true }
        else {
            Write-Host "  KDU 未成功（provider $kduPrv 可能不适用），尝试其它常见 provider..." -ForegroundColor Yellow
            foreach ($prv in 11, 14, 26, 30, 33, 55, 62, 65) {
                if ($prv -eq $kduPrv) { continue }
                Remove-Item $kmaplog -ErrorAction SilentlyContinue
                Write-Host "    试 provider $prv" -ForegroundColor DarkGray
                & $kdu -prv $prv -map $driver 2>&1 | Out-Null
                Start-Sleep -Seconds 2
                $e2 = 0
                if (Test-Path $kmaplog) {
                    $e2 = (Get-Content $kmaplog | Select-String '=== entry ===').Count
                }
                if ($e2 -ge 1) {
                    Write-Host "    provider $prv 成功，已写入 bin\\kdu_prv.txt" -ForegroundColor Green
                    Set-Content -Path $kduPrvF -Value $prv -Encoding ASCII
                    $ok = $true
                    break
                }
            }
        }
    } else {
        Write-Host "  未找到 bin\\kdu.exe（KDU），改用 kdmapper" -ForegroundColor Yellow
    }

    # --- 兜底：kdmapper ---
    if (-not $ok) {
        if (Test-Path $kdmapper) {
            Write-Host "  使用 kdmapper 兜底..." -ForegroundColor Cyan
            Remove-Item $kmaplog -ErrorAction SilentlyContinue
            & $kdmapper $driver | Out-Null
            Start-Sleep -Seconds 3
        } else {
            Write-Host "  找不到 kdmapper，也无法使用 KDU" -ForegroundColor Red
        }
    }

    $entries = 0
    if (Test-Path $kmaplog) {
        $entries = (Get-Content $kmaplog | Select-String '=== entry ===').Count
    }
    if ($entries -eq 1) {
        Write-Host "  映射成功（单实例）" -ForegroundColor Green
    } elseif ($entries -gt 1) {
        Write-Host "  警告：$entries 个实例，请重启电脑" -ForegroundColor Red
    } else {
        Write-Host "  映射失败：确认游戏未运行、EAAntiCheatService 已停止" -ForegroundColor Red
    }
}

"""
s = s[:start] + new_block + s[end:]

io.open(p, "w", encoding="utf-8-sig", newline="").write(s)
print("start-all.ps1 updated")
