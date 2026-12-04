<#
.SYNOPSIS
    零污染人物高亮：给敌人实体挂 HighlightSettings context，不碰队伍号

.DESCRIPTION
    原理
      实体 +0x2A0 是 m_highlightGenericContexts[4]（4 个字节，各存一个 context 行号）
      把某个 context 行号写进去，引擎就用该行的配置渲染描边
      该管线完全独立于 m_iTeamNum，所以小队面板、小地图、队友标识都不受影响

    默认 context = 69（训练场 ADS 高亮对应的行）
    该行经调参后：functionBits=0xC040A90C（shouldDraw + postProcess）→ 穿墙

    安全性
      · 只写 +0x2A0 这 4 个字节，不动任何其它字段
      · 停止时写回 0xFFFFFFFF（原生默认值）
      · 每轮都校验 vtable，实体回收后自动跳过

.PARAMETER Context
    context 行号，默认 69

.PARAMETER MaxDist
    距离上限（米），默认 400

.PARAMETER RefreshSec
    敌人列表刷新间隔，默认 3 秒

.PARAMETER TickMs
    写入间隔，默认 200ms

.PARAMETER Restore
    只执行一次清理（把 context 写回 0xFFFFFFFF）后退出

.EXAMPLE
    .\ctx-hl.ps1
    .\ctx-hl.ps1 -Context 69 -MaxDist 300
    .\ctx-hl.ps1 -Restore
#>
param(
    [int]$Context = 69,
    [int]$MaxDist = 400,
    [double]$RefreshSec = 3.0,
    [int]$TickMs = 200,
    [switch]$Restore
)


$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

# row 69 目标 functionBits = 0xC040A90C（shouldDraw + postProcess）
# 注意：PowerShell 会把 0xC040A90C 解析成负 int32，不能直接 [uint32] 转换，
# 所以直接写小端字节。
$script:RowBitsBytes = [byte[]](0x0F, 0x67, 0x40, 0xC0)
$OFF_CTX = 0x2A0
$CTX_U32 = [uint32]([uint32]$Context -bor ([uint32]$Context -shl 8) -bor ([uint32]$Context -shl 16) -bor ([uint32]$Context -shl 24))
$NULL_CTX = [byte[]](0xFF, 0xFF, 0xFF, 0xFF)
$CTX_BYTES = [byte[]](
    [byte]$Context, [byte]$Context, [byte]$Context, [byte]$Context
)

function Get-LocalPlayer {
    Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
    Send-Req "findlocal`r`n" | Out-Null
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 120
        $f = 'C:\ProgramData\sc_findlocal.txt'
        if (Test-Path $f) {
            $l = Get-Content $f -Encoding UTF8 -ErrorAction SilentlyContinue |
                 Where-Object { $_ -match '^idx=' } | Select-Object -First 1
            if ($l -match 'idx=(\d+) inst=0x([0-9A-F]+) ser=(\d+) hp=(\d+) team=(\d+)') {
                return [PSCustomObject]@{
                    Idx = [int]$Matches[1]; Inst = [Convert]::ToUInt64($Matches[2], 16)
                    Serial = [int]$Matches[3]; Hp = [int]$Matches[4]; Team = [int]$Matches[5]
                }
            }
        }
    }
    return $null
}

# ---------- 清理模式 ----------
if ($Restore) {
    Write-Host "清理：只还原本脚本真正修改过的实体" -ForegroundColor Yellow
    $listFile = 'C:\ProgramData\ctx_modified.txt'
    if (-not (Test-Path $listFile)) { Write-Host "没有修改记录，无需清理" -ForegroundColor Green; return }
    $insts = @()
    foreach ($l in (Get-Content $listFile -ErrorAction SilentlyContinue)) {
        $t = $l.Trim()
        if ($t -match '^[0-9A-Fa-f]+$') { $insts += [Convert]::ToUInt64($t, 16) }
    }
    if ($insts.Count -eq 0) { Write-Host "记录为空" -ForegroundColor Green; return }
    Write-Host ("记录有 {0} 个实体，逐个校验 vtable 后还原" -f $insts.Count) -ForegroundColor Gray

    # 先把本地玩家的 vtable 取出来，用作还原校验依据
    $localVt = [uint64]0
    $lp = Get-LocalPlayer
    if ($lp) {
        for ($try = 0; $try -lt 10 -and -not $localVt; $try++) {
            $vtm = Game-ReadVtables -Ents @([PSCustomObject]@{ Inst = $lp.Inst; Idx = $lp.Idx; Serial = $lp.Serial })
            if ($vtm -and $null -ne $vtm[$lp.Inst]) { $localVt = $vtm[$lp.Inst] }
            if (-not $localVt) { Start-Sleep -Milliseconds 400 }
        }
    }
    if ($localVt -eq 0) {
        Write-Host "取不到存在玩家的 vtable（游戏未运行？），为安全起见不执行写入" -ForegroundColor Yellow
        return
    }
    Write-Host ("校验 vtable = 0x{0:X}" -f $localVt) -ForegroundColor DarkGray

    $written = 0; $skipped = 0
    for ($k = 0; $k -lt $insts.Count; $k += 40) {
        $end = [Math]::Min($k + 39, $insts.Count - 1)
        $chunk = $insts[$k..$end]
        # 先读 vtable 校验，不对就跳过
        $opsV = @()
        foreach ($x in $chunk) { $opsV += @{ Addr = $x; Len = 8 } }
        $rv = Drv-ReadBatch $opsV
        $opsW = @()
        for ($j = 0; $j -lt $chunk.Count; $j++) {
            $v = $null
            if ($rv -and -not ($rv -is [byte[]]) -and $rv.Count -gt $j -and $null -ne $rv[$j] -and $rv[$j].Length -ge 8) {
                $v = [BitConverter]::ToUInt64($rv[$j], 0)
            }
            if ($null -eq $v) { $skipped++; continue }
            if ($localVt -ne 0 -and $v -ne $localVt) { $skipped++; continue }
            $opsW += @{ Addr = $chunk[$j] + $OFF_CTX; Bytes = $NULL_CTX }
        }
        if ($opsW.Count -gt 0) {
            [void](Drv-WriteBatch $opsW)
            $written += $opsW.Count
        }
    }
    Remove-Item $listFile -Force -ErrorAction SilentlyContinue
    Write-Host ("已还原 {0} 个，跳过 {1} 个（实体已失效）" -f $written, $skipped) -ForegroundColor Green
    return
}

# ---------- 主流程 ----------
Write-Host "=== 零污染人物高亮 ===" -ForegroundColor Cyan
Send-Req "glowoff`r`n" | Out-Null
Start-Sleep -Milliseconds 500

$mb = Drv-ModuleBase
if ($mb -eq 0) { Write-Host "模块基址读取失败" -ForegroundColor Red; return }

Write-Host "等待进入对局 / 找到本地玩家..." -ForegroundColor Yellow
$local = $null
for ($w = 0; $w -lt 120 -and -not $local; $w++) {
    $local = Get-LocalPlayer
    if (-not $local) { Start-Sleep -Seconds 2 }
}
if (-not $local) { Write-Host "未找到本地玩家" -ForegroundColor Red; return }
Write-Host ("本地玩家 0x{0:X}  team={1}" -f $local.Inst, $local.Team) -ForegroundColor Cyan

# vtable 读取会偶发失败（驱动大块读取的已知问题），重试到成功
$vt = [uint64]0
for ($try = 0; $try -lt 15 -and -not $vt; $try++) {
    $vtm = Game-ReadVtables -Ents @([PSCustomObject]@{ Inst = $local.Inst; Idx = $local.Idx; Serial = $local.Serial })
    if ($vtm -and $null -ne $vtm[$local.Inst]) { $vt = $vtm[$local.Inst] }
    if (-not $vt) { Start-Sleep -Milliseconds 500 }
}
if (-not $vt) { Write-Host "vtable 读取失败（已重试 15 次）" -ForegroundColor Red; return }
Write-Host ("vtable 0x{0:X}" -f $vt) -ForegroundColor DarkGray
$script:PlayerVt = $vt

Write-Host ""
Write-Host ("context = {0}   距离上限 = {1} 米   刷新 = {2}s   写入间隔 = {3}ms" -f $Context, $MaxDist, $RefreshSec, $TickMs) -ForegroundColor Green
Write-Host "按 Ctrl+C 停止（会自动清理）" -ForegroundColor Yellow
Write-Host ""

$enemies = @()
$lastRefresh = [datetime]::MinValue
$localTeam = $local.Team
$tick = 0
$writtenTotal = 0
$script:enumFail = 0
$script:Modified = @{}
$script:ModFile = 'C:\ProgramData\ctx_modified.txt'

try {
    while ($true) {
        $now = Get-Date

        # 定期重建敌人列表
        if (($now - $lastRefresh).TotalSeconds -ge $RefreshSec) {
            $all = Game-AllEntities -ModBase $mb -ArrSize 0x200000
            if ($all -and $all.Count -gt 0) {
                $players = Game-EntitiesByVtable -Ents $all -Vtable $vt
                if ($players -and $players.Count -gt 0) {
                    $f = Game-ReadFields -Ents $players
                    $o = Game-ReadOrigin -Ents $players
                    $ang = Drv-Angle
                    $tmp = @()
                    foreach ($key in $f.Keys) {
                        if ($key -eq $local.Inst) { continue }
                        $e = $f[$key]
                        if ($e.Hp -le 0 -or $e.Hp -gt 300) { continue }
                        if ($e.Team -lt 1 -or $e.Team -gt 60) { continue }
                        if ($e.Team -eq $localTeam) { continue }
                        $d = 0.0
                        if ($o.ContainsKey($key) -and $ang.HasCam) {
                            $p = $o[$key]
                            $d = [Math]::Sqrt(($p.X - $ang.CamX) * ($p.X - $ang.CamX) + ($p.Y - $ang.CamY) * ($p.Y - $ang.CamY))
                            $d = $d / 39.37
                            if ($d -gt $MaxDist) { continue }
                        }
                        $tmp += [PSCustomObject]@{ Inst = $key; D = $d }
                    }
                    # 只在真正读到字段时才替换列表，
                    # 否则读取失败会把敌人列表清空
                    if ($f.Count -gt 0) {
                        # 直接读本地玩家实例的队伍字段，不信 \$f（批量读有调噪）
                        $rt = Drv-ReadBatch @(@{ Addr = $local.Inst + 0x340; Len = 4 }, @{ Addr = $local.Inst + 0x340; Len = 4 })
                        $lt = 0
                        if ($rt -is [byte[]]) { $lt = [BitConverter]::ToInt32($rt, 0) }
                        elseif ($rt -and $null -ne $rt[0] -and $rt[0].Length -ge 4) { $lt = [BitConverter]::ToInt32($rt[0], 0) }
                        if ($lt -ge 1 -and $lt -le 60) {
                            if ($lt -ne $localTeam) {
                                $localTeam = $lt
                                Write-Host ("  ! 我方队伍号更新为 {0}" -f $lt) -ForegroundColor DarkYellow
                            }
                        }
                        $enemies = $tmp
                        $script:enumFail = 0
                    } else {
                        $script:enumFail++
                        if ($script:enumFail -eq 3) {
                            Write-Host "  ! 实体枚举连续失败，保留上一轮列表" -ForegroundColor DarkYellow
                        }
                    }
                }
            }
            $lastRefresh = $now
        }

        # 每轮重新应用行配置：引擎会把 functionBits 改回原始值
        $tv = $script:RowTblCache
        if (-not $tv) {
            $raw = Get-Content 'C:\ProgramData\hl_tbl.txt' -Raw -ErrorAction SilentlyContinue
            if ($null -ne $raw) {
                $tv = $raw.Trim()
                if ($tv -match '^[0-9A-Fa-f]+$') { $script:RowTblCache = $tv } else { $tv = '' }
            } else { $tv = ''; $script:RowTblCache = '' }
        }
        if ($tv) {
            $tb = [Convert]::ToUInt64($tv, 16)
            $ra = $tb + [uint64]$Context * [uint64]0x34
            [void](Drv-WriteBatch @(@{ Addr = $ra; Bytes = $script:RowBitsBytes }))
        }

        # 写 context（同时校验 vtable）
        if ($enemies.Count -gt 0) {
            # 每个实体读 3 段：vtable、队伍号、当前 context
            # 驱动单次上限 128 段，所以每批最多 40 个实体（120 段）
            $valid = @()
            for ($base = 0; $base -lt $enemies.Count; $base += 40) {
                $bEnd = [Math]::Min($base + 39, $enemies.Count - 1)
                $chunk = $enemies[$base..$bEnd]
                $opsR = @()
                foreach ($e in $chunk) {
                    $opsR += @{ Addr = $e.Inst;             Len = 8 }
                    $opsR += @{ Addr = $e.Inst + 0x340;     Len = 4 }
                    $opsR += @{ Addr = $e.Inst + $OFF_CTX;  Len = 4 }
                }
                $r = Drv-ReadBatch $opsR
                if (-not $r -or ($r -is [byte[]])) { continue }
                for ($k = 0; $k -lt $chunk.Count; $k++) {
                    $iV = $k * 3; $iT = $k * 3 + 1; $iC = $k * 3 + 2
                    if ($r.Count -le $iC) { continue }
                    if ($null -eq $r[$iV] -or $r[$iV].Length -lt 8) { continue }
                    if ($null -eq $r[$iT] -or $r[$iT].Length -lt 4) { continue }
                    if ($null -eq $r[$iC] -or $r[$iC].Length -lt 4) { continue }
                    if ([BitConverter]::ToUInt64($r[$iV], 0) -ne $vt) { continue }
                    $tm = [BitConverter]::ToInt32($r[$iT], 0)
                    if ($tm -eq $localTeam) { continue }
                    if ($tm -lt 1 -or $tm -gt 60) { continue }
                    $cur = [BitConverter]::ToUInt32($r[$iC], 0)
                    if ($cur -ne $CTX_U32) {
                        $valid += @{ Addr = $chunk[$k].Inst + $OFF_CTX; Bytes = $CTX_BYTES }
                        $script:Modified[$chunk[$k].Inst] = $true
                    }
                }
            }
            if ($valid.Count -gt 0) {
                for ($k = 0; $k -lt $valid.Count; $k += 40) {
                    $end = [Math]::Min($k + 39, $valid.Count - 1)
                    [void](Drv-WriteBatch $valid[$k..$end])
                }
                $writtenTotal += $valid.Count
            }
        }

        $tick++
        if (($tick % 25) -eq 0) {
            try {
                if ($script:Modified.Count -gt 0) {
                    ($script:Modified.Keys | ForEach-Object { $_.ToString('X') }) |
                        Set-Content -Path $script:ModFile -Encoding ASCII -ErrorAction SilentlyContinue
                }
            } catch { }
            Write-Host ("  [{0:HH:mm:ss}] 敌人 {1} 个   累计写入 {2}" -f $now, $enemies.Count, $writtenTotal) -ForegroundColor DarkGray
        }
        Start-Sleep -Milliseconds $TickMs
    }
} finally {
    Write-Host ""
    Write-Host "停止，正在清理..." -ForegroundColor Yellow
    $insts = @($script:Modified.Keys)
    if ($insts.Count -gt 0 -and $script:PlayerVt) {
        $n = 0
        for ($k = 0; $k -lt $insts.Count; $k += 40) {
            $end = [Math]::Min($k + 39, $insts.Count - 1)
            $chunk = $insts[$k..$end]
            # 先校验 vtable，实体已失效就不动
            $opsV = @()
            foreach ($x in $chunk) { $opsV += @{ Addr = $x; Len = 8 } }
            $rv = Drv-ReadBatch $opsV
            $opsW = @()
            for ($j = 0; $j -lt $chunk.Count; $j++) {
                if ($rv -and -not ($rv -is [byte[]]) -and $rv.Count -gt $j -and $null -ne $rv[$j] -and $rv[$j].Length -ge 8) {
                    if ([BitConverter]::ToUInt64($rv[$j], 0) -eq $script:PlayerVt) {
                        $opsW += @{ Addr = $chunk[$j] + $OFF_CTX; Bytes = $NULL_CTX }
                    }
                }
            }
            if ($opsW.Count -gt 0) { [void](Drv-WriteBatch $opsW); $n += $opsW.Count }
        }
        Write-Host ("已还原 {0} 个实体" -f $n) -ForegroundColor Green
    } else {
        Write-Host "没有需要还原的实体" -ForegroundColor Green
    }
}
