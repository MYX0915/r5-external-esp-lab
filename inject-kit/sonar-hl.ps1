<#
.SYNOPSIS
    A 路线：给敌人维持 sonar_detected 状态效果，可选放开全局队伍允许表

.DESCRIPTION
    依据
      从游戏内存提取的脚本源码（docs/apex-script-dump.txt）：
        if ( StatusEffect_HasSeverity( ent, eStatusEffect.sonar_detected )
             && ( viewPlayerEmoting
                  || ent.IsHighlightEnabledForTeam( GetHighlightId(HIGHLIGHT_BLOODHOUND_SONAR),
                                                    viewTarget.GetTeam() ) ) )
        { result.contextId = GetHighlightId( HIGHLIGHT_BLOODHOUND_SONAR ); }

    已实测
      · 实体 +0x0B88 ~ +0x0BA0 是 sonar_detected 的客户端记录
        0B88 激活标志 / 0B8C 严重度 / 0B90 效果 ID / 0B98 1.0
        0B9C 递增时间戳（写旧值会被判过期）/ 0BA0 0.3
      · 引擎覆盖周期 30~50ms，所以必须高频维持
      · 裸发 Drv-Send 可到 400Hz 以上

    HighlightTeamAllowTable
      HighlightSettings 行表 = 128 行 x 0x34，紧跟其后 0x1A00 起是位掩码特征数据
      -AllowAll 会把该区域填 0xFF，放开所有 context 对所有队伍的渲染权限

.PARAMETER Rate
    目标写入频率，默认 200（Hz）

.PARAMETER MaxDist
    距离上限（米），默认 400

.PARAMETER AllowAll
    同时把 HighlightTeamAllowTable 区填 0xFF

.PARAMETER Clear
    只清理：移除敌我全部 sonar 状态效果并退出

.EXAMPLE
    .\sonar-hl.ps1
    .\sonar-hl.ps1 -AllowAll
    .\sonar-hl.ps1 -Clear
#>
param(
    [int]$Rate = 200,
    [int]$MaxDist = 400,
    [switch]$AllowAll,
    [int]$AllowBytes = 0x100,
    [switch]$Probe,
    [switch]$Clear
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

$OFF_SONAR   = 0x0B88          # 状态效果记录起点（长度 0x1C）
$SONAR_LEN   = 0x1C
$OFF_ORIGIN  = 0x7830
$ALLOW_BASE  = 0x1A00          # 行表之后，疑似队伍允许位表

function Get-HlTable {
    if (-not (Test-Path 'C:\ProgramData\hl_tbl.txt')) { return [uint64]0 }
    $t = (Get-Content 'C:\ProgramData\hl_tbl.txt' -Raw -ErrorAction SilentlyContinue).Trim()
    if ($t -match '^[0-9A-Fa-f]+$') { return [Convert]::ToUInt64($t, 16) }
    return [uint64]0
}

# ---------------- 允许表开关 ----------------
$tbl = Get-HlTable
if ($AllowAll) {
    if ($tbl -eq 0) { Write-Host "没有高亮表基址，先跑 hl-locate.cmd" -ForegroundColor Red; return }
    $addr = $tbl + [uint64]$ALLOW_BASE
    if ($AllowBytes -lt 0x10) { $AllowBytes = 0x10 }
    if ($AllowBytes -gt 0x600) { $AllowBytes = 0x600 }
    Write-Host ("放开队伍允许表：0x{0:X} 起 0x{1:X} 字节填 0xFF" -f $addr, $AllowBytes) -ForegroundColor Yellow
    # 备份
    $r = Drv-ReadBatch @(@{ Addr = $addr; Len = $AllowBytes }, @{ Addr = $addr; Len = $AllowBytes })
    $orig = if ($r -is [byte[]]) { $r } elseif ($r -and $null -ne $r[0]) { $r[0] } else { $null }
    if ($orig) {
        [System.IO.File]::WriteAllBytes('C:\ProgramData\allow_backup.bin', $orig)
        Write-Host "  已备份到 C:\ProgramData\allow_backup.bin" -ForegroundColor DarkGray
    }
    $ff = New-Object byte[] $AllowBytes
    for ($i = 0; $i -lt $ff.Length; $i++) { $ff[$i] = 0xFF }
    [void](Drv-WriteBatch @(@{ Addr = $addr; Bytes = $ff }))
    Write-Host "  已写入" -ForegroundColor Green
    Write-Host ""
}

# ---------------- 清理模式 ----------------
if ($Clear) {
    $mb = Drv-ModuleBase
    $all = Game-AllEntities -ModBase $mb -ArrSize 0x200000
    if (-not $all -or $all.Count -eq 0) { Write-Host "实体列表为空" -ForegroundColor Red; return }
    $zero = New-Object byte[] $SONAR_LEN
    $n = 0
    for ($k = 0; $k -lt $all.Count; $k += 40) {
        $end = [Math]::Min($k + 39, $all.Count - 1)
        $ops = @()
        for ($j = $k; $j -le $end; $j++) { $ops += @{ Addr = $all[$j].Inst + $OFF_SONAR; Bytes = $zero } }
        [void](Drv-WriteBatch $ops)
        $n += $ops.Count
    }
    Write-Host ("已清理 {0} 个实体的 sonar 记录" -f $n) -ForegroundColor Green
    return
}

# ---------------- 主流程 ----------------
Write-Host "=== A 路线：sonar_detected 高频维持 ===" -ForegroundColor Cyan
Send-Req "glowoff`r`n" | Out-Null
Start-Sleep -Milliseconds 500

$mb = Drv-ModuleBase
if ($mb -eq 0) { Write-Host "模块基址读取失败" -ForegroundColor Red; return }

Write-Host "等待本地玩家..." -ForegroundColor Yellow
$local = $null
for ($w = 0; $w -lt 120 -and -not $local; $w++) {
    Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
    Send-Req "findlocal`r`n" | Out-Null
    Start-Sleep -Milliseconds 400
    $l = Get-Content 'C:\ProgramData\sc_findlocal.txt' -Encoding UTF8 -ErrorAction SilentlyContinue |
         Where-Object { $_ -match '^idx=' } | Select-Object -First 1
    if ($l -match 'idx=(\d+) inst=0x([0-9A-F]+) ser=(\d+) hp=(\d+) team=(\d+)') {
        $local = [PSCustomObject]@{
            Idx = [int]$Matches[1]; Inst = [Convert]::ToUInt64($Matches[2], 16)
            Serial = [int]$Matches[3]; Hp = [int]$Matches[4]; Team = [int]$Matches[5]
        }
    }
    if (-not $local) { Start-Sleep -Seconds 2 }
}
if (-not $local) { Write-Host "找不到本地玩家" -ForegroundColor Red; return }
Write-Host ("本地玩家 0x{0:X}  team={1}" -f $local.Inst, $local.Team) -ForegroundColor Cyan

$vt = [uint64]0
for ($try = 0; $try -lt 15 -and -not $vt; $try++) {
    $vtm = Game-ReadVtables -Ents @([PSCustomObject]@{ Inst = $local.Inst; Idx = $local.Idx; Serial = $local.Serial })
    if ($vtm -and $null -ne $vtm[$local.Inst]) { $vt = $vtm[$local.Inst] }
    if (-not $vt) { Start-Sleep -Milliseconds 500 }
}
if (-not $vt) { Write-Host "vtable 读取失败" -ForegroundColor Red; return }
Write-Host ("vtable 0x{0:X}" -f $vt) -ForegroundColor DarkGray

Write-Host ""
Write-Host ("频率 {0}Hz   距离上限 {1} 米   按 Ctrl+C 停止" -f $Rate, $MaxDist) -ForegroundColor Green
Write-Host ""

$enemies = @()
$lastRefresh = [datetime]::MinValue
$intervalMs = [Math]::Max(1, [int](1000 / $Rate))
$sent = 0
$sw = [Diagnostics.Stopwatch]::StartNew()

try {
    while ($true) {
        $now = Get-Date

        if (($now - $lastRefresh).TotalSeconds -ge 3) {
            $all = Game-AllEntities -ModBase $mb -ArrSize 0x200000
            if ($all -and $all.Count -gt 0) {
                $players = Game-EntitiesByVtable -Ents $all -Vtable $vt
                if ($players -and $players.Count -gt 0) {
                    $f = Game-ReadFields -Ents $players
                    $o = Game-ReadOrigin -Ents $players
                    $ang = Drv-Angle
                    $tmp = @()
                    if ($f.Count -gt 0) {
                        foreach ($key in $f.Keys) {
                            if ($key -eq $local.Inst) { continue }
                            $e = $f[$key]
                            if ($e.Hp -le 0 -or $e.Hp -gt 300) { continue }
                            if ($e.Team -lt 1 -or $e.Team -gt 60) { continue }
                            if ($e.Team -eq $local.Team) { continue }
                            if ($o.ContainsKey($key) -and $ang.HasCam) {
                                $p = $o[$key]
                                $d = [Math]::Sqrt(($p.X - $ang.CamX) * ($p.X - $ang.CamX) + ($p.Y - $ang.CamY) * ($p.Y - $ang.CamY)) / 39.37
                                if ($d -gt $MaxDist) { continue }
                            }
                            $tmp += $key
                        }
                        $enemies = $tmp
                    }
                }
            }
            $lastRefresh = $now
        }

        if ($enemies.Count -gt 0) {
            # 拼一条 wrm：每个敌人写 7 个 dword（0B88~0BA0）
            $n = $enemies.Count
            $per = 7
            if ($n * $per -gt 128) { $n = 18 }   # 单次最多 128 处，18 x 7 = 126

            # 读一次 0BA0 附近的时间戳占位：用本地计时转浮点（引擎会自己递增，写近似值即可）
            $tsBits = [BitConverter]::ToUInt32([BitConverter]::GetBytes([single]7200.0), 0)

            $cmd = "wrm " + ($n * $per)
            for ($k = 0; $k -lt $n; $k++) {
                $base = $enemies[$k] + $OFF_SONAR
                $cmd += (" {0:X} 01000000" -f ([uint64]$base + 0x00))     # 激活
                $cmd += (" {0:X} 1C95693F" -f ([uint64]$base + 0x04))     # 严重度 0.912
                $cmd += (" {0:X} 99000000" -f ([uint64]$base + 0x08))     # 效果 ID 0x99
                $cmd += (" {0:X} 0000803F" -f ([uint64]$base + 0x0C))     # 1.0
                $cmd += (" {0:X} {1}" -f ([uint64]$base + 0x10), ($tsBits.ToString('X8') -replace '^(.{2})(.{2})(.{2})(.{2})$','$4$3$2$1'))  # 时间戳
                $cmd += (" {0:X} 9A99993E" -f ([uint64]$base + 0x14))     # 0.3
                $cmd += (" {0:X} 01000000" -f ([uint64]$base + 0x18))     # 尾部标志
            }
            $cmd += "`r`n"
            Drv-Send $cmd
            $sent++
        }

        if (($sw.ElapsedMilliseconds % 5000) -lt $intervalMs) {
            Write-Host ("  [{0:HH:mm:ss}] 敌人 {1} 个   发送 {2} 次   约 {3:N0} Hz" -f `
                $now, $enemies.Count, $sent, ($sent / [Math]::Max(0.001, $sw.Elapsed.TotalSeconds))) -ForegroundColor DarkGray
        }

        Start-Sleep -Milliseconds $intervalMs
    }
} finally {
    Write-Host ""
    Write-Host "停止。建议执行 sonar-hl.cmd -Clear 清理实体残留" -ForegroundColor Yellow
}
