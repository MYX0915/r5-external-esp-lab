# ============================================================================
#  quickcheck.ps1 —— 基线内存样本采集（只做结构观测，不做渲染验证）
#
#  ⚠️ 四层证据链（严格递进，不可跳级）
#      L1 字节读取正确   驱动复制了指定数量的字节，NTSTATUS 成功，无 PARTIAL_COPY
#      L2 结构解释正确   偏移对应布局、float/u32 基础类型解析无误
#      L3 字段语义证明   单一变量对照实验：只改此字段，观测可复现的行为变化
#      L4 渲染因果证明   排除其它变量，确认是该字段直接导致轮廓变化
#
#  ★ 本脚本只产出 L1 + L2 的证据
#  ★ L3 / L4 必须靠对照实验，本脚本不能给结论
#  ★ 相关性 ≠ 因果；读出字节 ≠ 结构解释正确；字段存在 ≠ 引擎消费此字段
# ============================================================================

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

Hdr "四层证据链（每轮必读）"
Li "L1 字节读取正确   ← 本脚本可产出"
Li "L2 结构解释正确   ← 本脚本可产出"
Li "L3 字段语义证明   ← 需单一变量对照实验"
Li "L4 渲染因果证明   ← 需排除其它变量的对照实验"
Li "相关性 ≠ 因果 / 读到字节 ≠ 解释正确 / 字段存在 ≠ 引擎消费"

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
if ($insts.Count -eq 0) {
    Li "✗ 未枚举到假人。可能原因（按概率）："
    Li "   1. 不在训练场 / 假人未加载"
    Li "   2. 假人类 RVA 0x30E9330 已随游戏更新漂移"
    Li "   3. EntityList RVA 0x6B515D8 已漂移"
    Li ""
    Li "  先确认场景：进训练场后重跑"
    Li "  若仍为 0 → 偏移需要重新导出"
    exit 1
}
$target = $insts[0]
Li "测试实体: $target"
if (Test-Path C:\ProgramData\sc_feed.bin) {
    $fb = [System.IO.File]::ReadAllBytes("C:\ProgramData\sc_feed.bin")
    if ($fb.Length -ge 16) {
        $ok = [BitConverter]::ToUInt32($fb, 4)
        $inst = [BitConverter]::ToUInt64($fb, 8)
        Li ("feed: ok={0} inst=0x{1:X}" -f $ok, $inst)
        if ($ok -eq 0) { Li "  ⚠ feed ok=0 → 本地玩家句柄或实体数组 RVA 可能失效" }
    }
}

# ---------------------------------------------------------------- 1
Hdr "① glowdump 50 —— 完整 0x34 行"
Send-Req "glowdump 50`r`n" | Out-Null
Start-Sleep -Seconds 2
""
Get-Content C:\ProgramData\kmaplog.txt | Select-String 'glowdump row=|^  [0-9A-F]{2} |functionBits=|color=|param1=|nearFade=|flags=' |
    Select-Object -Last 12 | ForEach-Object { Li ($_.Line -replace '\[mdump\] ', '') }

Li ""
Li "★ 本段只产出 L2 证据，不下结论："
Li "   param1 匹配 (0.5,600,1000) → 强相关性，不能单独定论"
Li "   呈 0~1 浮点形态          → 无法区分归一化参数与 RGB，不能推翻 param1 假设"
Li "   唯一能定论的方式：固定其余字段，只改 param1，观察轮廓/衰减变化（L3）"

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
