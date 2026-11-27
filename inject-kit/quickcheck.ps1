# quickcheck.ps1 —— 首轮证据采集（glowdump 50 + glowfields <entity>）
#
# 用法（管理员 PowerShell，游戏已进入训练场）:
#   .\quickcheck.ps1
#
# 注意：glowfields 必须带实体地址，不能单跑。本脚本自动枚举假人取第一个。

$ErrorActionPreference = 'Stop'
$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$root = "E:\Users\MYX\Desktop\test-game\inject-kit"
Set-Location $root
. .\sc-send.ps1

function Hdr($t) { "`n" + ("=" * 62); "  $t"; ("=" * 62) }
function Li($t) { "  $t" }

Hdr "前置检查"
$entries = 0
if (Test-Path C:\ProgramData\kmaplog.txt) {
    $entries = (Get-Content C:\ProgramData\kmaplog.txt | Select-String '=== entry ===').Count
}
Li "驱动实例: $entries"
if ($entries -eq 0) { Li "✗ 驱动未加载"; exit 1 }

if (-not (Get-Process r5apex_dx12 -ErrorAction SilentlyContinue)) { Li "✗ Apex 未运行"; exit 1 }

$modLine = (Get-Content C:\ProgramData\kmaplog.txt | Select-String 'esp loop start' | Select-Object -Last 1).Line
if (-not $modLine) { Li "✗ 驱动未 attach"; exit 1 }
$mod = [Convert]::ToUInt64(("0x" + ($modLine -replace '.*module=0x', '')), 16)
Li ("模块基址: 0x{0:X}" -f $mod)

# 枚举假人
Send-Req ("ent 0x{0:X}`r`n" -f ($mod + 0x30E9330)) | Out-Null
Start-Sleep -Seconds 2
$insts = @()
if (Test-Path C:\ProgramData\sc_ents.txt) {
    $insts = (Get-Content C:\ProgramData\sc_ents.txt) | Where-Object { $_ -match '^0x' } |
        ForEach-Object { ($_ -split ' ')[0] }
}
Li "假人数量: $($insts.Count)"
if ($insts.Count -eq 0) { Li "✗ 不在训练场或假人未加载"; exit 1 }
$target = $insts[0]
Li "测试实体: $target"

# ---------------------------------------------------------------- 1
Hdr "① glowdump 50 —— 完整 0x34 行"
Send-Req "glowdump 50`r`n" | Out-Null
Start-Sleep -Seconds 2
""
Get-Content C:\ProgramData\kmaplog.txt | Select-String 'glowdump row=|^  [0-9A-F]{2} |functionBits=|color=|param1=|nearFade=|flags=' |
    Select-Object -Last 12 | ForEach-Object { Li ($_.Line -replace '\[mdump\] ', '') }

Li ""
Li "★ 关键判据：param1 是不是 (0.5, 600, 1000) 或 (1, 3000, 8000) 这类参数？"
Li "   是 → 确认 void_vision_* 系列，0x10~0x18 不能当颜色写"
Li "   不是（像 RGB 0~1）→ 假设推翻，需重新解释"

# ---------------------------------------------------------------- 2
Hdr "② glowfields $target —— 队伍字段 + 字段宽度"
Send-Req ("glowfields {0}`r`n" -f $target) | Out-Null
Start-Sleep -Seconds 2
""
if (Test-Path C:\ProgramData\sc_glowfields.txt) {
    Get-Content C:\ProgramData\sc_glowfields.txt | ForEach-Object { Li $_ }
} else { Li "✗ 无输出" }

# ---------------------------------------------------------------- 3
Hdr "③ 读取链路可靠性"
Li "glowfind 的 read_fail 计数（应为 0 或很小）"
Send-Req "glowfind`r`n" | Out-Null
Start-Sleep -Seconds 2
Get-Content C:\ProgramData\kmaplog.txt | Select-String 'glowfind' | Select-Object -Last 4 | ForEach-Object { Li $_.Line }

Hdr "采集完成"
@"
  请把以上输出完整贴回。

  重点看三处：
    1. param1 三元组的数值
    2. glowfields 里 0x1D4 / 0x1E4 的原生值
    3. glowfind 的 read_fail 与 free_rows
"@
