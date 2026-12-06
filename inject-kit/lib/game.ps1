<#
.SYNOPSIS
    游戏逻辑层（纯用户态，依赖 lib\drv.ps1 的三个原语）

.DESCRIPTION
    架构：
      驱动只做 rdm / wrm / ang 三个原语
      实体枚举、本地玩家判定、字段读取全部在这里用原语拼出来

      改这里的逻辑只需要重启脚本，不需要重启系统。

    用法：
      . .\lib\drv.ps1
      . .\lib\game.ps1

      $mb = Drv-ModuleBase
      $ents = Game-AllEntities $mb            # 一次 rdm 读完 2MB 实体数组
      $local = Game-FindLocal $mb             # 本地玩家
      $info = Game-ReadPlayers $ents          # 批量读每个实体的血量/队伍
#>

$script:G_RVA_ENTITY_ARRAY = 0x6B515D8   # 相对模块基址
$script:G_ARR_SIZE         = 0x200000    # 65536 槽 × 0x20
$script:G_ENT_STRIDE       = 0x20

$script:G_OFF = @{
    Instance    = 0x00    # 槽内：实例指针 (u64)
    Serial      = 0x08    # 槽内：序列号 (u32)

    Health      = 0x330   # 实体：m_iHealth
    MaxHealth   = 0x470   # 实体：m_iMaxHealth
    Shield      = 0x18C   # 实体：m_shieldHealth
    ShieldMax   = 0x190   # 实体：m_shieldHealthMax
    Team        = 0x340   # 实体：m_iTeamNum
    LifeState   = 0x698   # 实体：m_lifeState
    Camera      = 0x1F78  # 实体：camera_origin (3 float)
    Angles      = 0x1F84  # 实体：pitch / yaw (2 float)
    Origin      = 0x7830  # 实体：origin (3 float)，其他玩家用这个
    Origin2     = 0x376C  # 实体：本地玩家专用坐标
    Origin3     = 0x7830  # 实体：坐标候选 2
    Pos         = 0x170   # 实体：m_vecAbsOrigin (3 float)

    # 高亮设置块 [DT_HighlightSettings]
    HlContexts  = 0x2A0
    HlFocused   = 0x2A8
    HlFade      = 0x2AC
    HlParity    = 0x2B4
    HlTeamIndex = 0x1D4
    HlTeamBits  = 0x1E4
}

# ---------------- 枚举所有非空实体槽 ----------------
# 返回：@(@{Idx; Inst; Serial}, ...)
function Game-AllEntities {
    param(
        [Parameter(Mandatory = $true)][uint64]$ModBase,
        [int]$ArrSize = 0
    )

    if ($ArrSize -le 0) { $ArrSize = $script:G_ARR_SIZE }
    $arrVa = $ModBase + $script:G_RVA_ENTITY_ARRAY
    $stride = $script:G_ENT_STRIDE

    # 分块读取：单次大块读只要有一页不可用就整体失败，
    # 改为 64KB 分块，单块失败跳过，其余照常
    $list = New-Object System.Collections.ArrayList
    $chunk = 0x10000
    $badChunks = 0
    for ($off = 0; $off -lt $ArrSize; $off += $chunk) {
        $len = [Math]::Min($chunk, $ArrSize - $off)
        if ($len -lt $stride) { break }
        $r = Drv-ReadBatch @(@{ Addr = $arrVa + $off; Len = $len },
                             @{ Addr = $arrVa + $off; Len = 4 })
        $buf = $null
        if ($r -is [byte[]]) { $buf = $r }
        elseif ($r -and $r.Count -gt 0) { $buf = $r[0] }
        if ($null -eq $buf -or $buf.Length -lt $stride) { $badChunks++; continue }

        $slots = [int]($buf.Length / $stride)
        for ($j = 0; $j -lt $slots; $j++) {
            $o = $j * $stride
            $inst = [BitConverter]::ToUInt64($buf, $o)
            if ($inst -eq 0) { continue }
            if ($inst -lt 0x10000 -or ($inst -shr 47) -ne 0) { continue }
            $ser = [BitConverter]::ToUInt32($buf, $o + 8)
            [void]$list.Add([PSCustomObject]@{ Idx = [int](($off + $o) / $stride); Inst = $inst; Serial = $ser })
        }
    }
    return ,$list.ToArray()
}

# ---------------- 批量读实体字段 ----------------
# 返回：@{ Inst = @{Hp; HpMax; Sh; ShMax; Team; Life; Cam; Ang; Org} }
function Game-ReadFields {
    param(
        [Parameter(Mandatory = $false)][array]$Ents = @(),
        [switch]$WithPos
    )

    if (-not $Ents -or $Ents.Count -eq 0) { return @{} }

    # 每个实体读一段连续区域：0x18C..0x190(sh) + 0x330..0x340(hp/team) 不连续
    # 用两段批量读：一段覆盖 sh 区，一段覆盖 hp/team 区
    $ops = @()
    foreach ($e in $Ents) {
        # 段1: 0x18C..0x194  sh / shMax
        $ops += @{ Addr = ($e.Inst + $script:G_OFF.Shield);  Len = 0x8 }
        # 段2: 0x330..0x474  覆盖 hp(0x330) / team(0x340) / hpMax(0x470)
        $ops += @{ Addr = ($e.Inst + $script:G_OFF.Health);  Len = 0x144 }
        if ($WithPos) {
            $ops += @{ Addr = ($e.Inst + $script:G_OFF.Camera); Len = 0x14 } # cam + pitch/yaw
        }
    }
    if ($ops.Count -gt 64) {
        # 分批，每次最多 60 段
        $result = @{}
        $i = 0
        while ($i -lt $Ents.Count) {
            $chunk = $Ents[$i..([Math]::Min($i + 19, $Ents.Count - 1))]
            $sub = Game-ReadFields -Ents $chunk -WithPos:$WithPos
            foreach ($k in $sub.Keys) { $result[$k] = $sub[$k] }
            $i += 20
        }
        return $result
    }

    $r = Drv-ReadBatch $ops
    $result = @{}
    $p = 0
    foreach ($e in $Ents) {
        $o = [PSCustomObject]@{
            Inst = $e.Inst; Idx = $e.Idx; Serial = $e.Serial
            Hp = -1; HpMax = -1; Sh = -1; ShMax = -1; Team = -1
            CamX = 0.0; CamY = 0.0; CamZ = 0.0; Pitch = 0.0; Yaw = 0.0
        }
        if ($p -lt $r.Count -and $null -ne $r[$p] -and $r[$p].Length -ge 8) {
            $o.Sh = [BitConverter]::ToInt32($r[$p], 0)
            $o.ShMax = [BitConverter]::ToInt32($r[$p], 4)
        }
        $p++
        if ($p -lt $r.Count -and $null -ne $r[$p] -and $r[$p].Length -ge 0x144) {
            $blk = $r[$p]
            $o.Hp    = [BitConverter]::ToInt32($blk, 0x00)              # 0x330
            $o.Team  = [BitConverter]::ToInt32($blk, 0x10)              # 0x340
            $o.HpMax = [BitConverter]::ToInt32($blk, 0x470 - 0x330)     # 0x470
        }
        $p++
        if ($WithPos) {
            if ($p -lt $r.Count -and $null -ne $r[$p] -and $r[$p].Length -ge 20) {
                $o.CamX = [BitConverter]::ToSingle($r[$p], 0)
                $o.CamY = [BitConverter]::ToSingle($r[$p], 4)
                $o.CamZ = [BitConverter]::ToSingle($r[$p], 8)
                $o.Pitch = [BitConverter]::ToSingle($r[$p], 12)
                $o.Yaw = [BitConverter]::ToSingle($r[$p], 16)
            }
            $p++
        }
        $result[[uint64]$e.Inst] = $o
    }
    return $result
}

# ---------------- 本地玩家判定 ----------------
# 启发式：camera 与 origin 的 dz 在 20~120 之间，且 team 在 1~60，且 hp>0
function Game-FindLocal {
    param(
        [Parameter(Mandatory = $true)][uint64]$ModBase,
        [int]$MaxCandidates = 40
    )

    $ents = Game-AllEntities -ModBase $ModBase
    if ($ents.Count -eq 0) { return $null }

    $cand = @()
    foreach ($e in $ents) {
        if ($cand.Count -ge $MaxCandidates) { break }
        $cand += $e
    }

    $fields = Game-ReadFields -Ents $cand -WithPos
    foreach ($k in $fields.Keys) {
        $f = $fields[$k]
        if ($f.Hp -le 0 -or $f.Hp -gt 200) { continue }
        if ($f.Team -lt 1 -or $f.Team -gt 60) { continue }
        if ([Math]::Abs($f.CamX) -lt 1 -and [Math]::Abs($f.CamY) -lt 1) { continue }
        return $f
    }
    return $null
}

# ---------------- 读实体坐标（origin）----------------
function Game-ReadOrigin {
    param([Parameter(Mandatory = $true)][array]$Ents)

    if (-not $Ents -or $Ents.Count -eq 0) { return @{} }
    # 三个候选偏移，与驱动的 ReadEntPos 保持一致
    $candOff = @(0x7830)   # 只用这个：其他玩家的 m_vecAbsOrigin，其它偏移会返回垃圾值
    $res = @{}
    $i = 0
    while ($i -lt $Ents.Count) {
        $end = [Math]::Min($i + 39, $Ents.Count - 1)   # 40 个实体 × 3 段 = 120 段
        $chunk = $Ents[$i..$end]
        $ops = @()
        foreach ($e in $chunk) {
            foreach ($off in $candOff) { $ops += @{ Addr = ($e.Inst + $off); Len = 12 } }
        }
        $r = Drv-ReadBatch $ops
        for ($k = 0; $k -lt $chunk.Count; $k++) {
            $pick = $null
            for ($c = 0; $c -lt $candOff.Count; $c++) {
                $idx = $k * $candOff.Count + $c
                if ($idx -ge $r.Count -or $null -eq $r[$idx]) { continue }
                if ($r[$idx].Length -lt 12) { continue }
                $x = [BitConverter]::ToSingle($r[$idx], 0)
                $y = [BitConverter]::ToSingle($r[$idx], 4)
                $z = [BitConverter]::ToSingle($r[$idx], 8)
                if ([double]::IsNaN($x) -or [double]::IsNaN($y) -or [double]::IsNaN($z)) { continue }
                # 拒绝 (0,0,0) 与未生成
                if ([Math]::Abs($x) -lt 1.0 -and [Math]::Abs($y) -lt 1.0 -and [Math]::Abs($z) -lt 1.0) { continue }
                if ([Math]::Abs($x) -gt 60000 -or [Math]::Abs($y) -gt 60000 -or [Math]::Abs($z) -gt 60000) { continue }
                if ([Math]::Abs($x) -lt 100 -and [Math]::Abs($y) -lt 100 -and [Math]::Abs($z) -lt 100) { continue }
                if ([Math]::Abs($y) -lt 0.5) { continue }   # y 恰好为 0 是退化值
                $pick = [PSCustomObject]@{ X = $x; Y = $y; Z = $z }
                break
            }
            if ($pick) { $res[[uint64]$chunk[$k].Inst] = $pick }
        }
        $i += 40
    }
    return $res
}

# ---------------- 距离换算 ----------------
# Apex 引擎单位 → 米
function Game-UnitToMeter([double]$u) { return $u / 39.37 }

Write-Host "[game] 游戏逻辑层已加载：Game-AllEntities / Game-ReadFields / Game-FindLocal" -ForegroundColor DarkGray

# ---------------- 批量读 vtable 并按类过滤 ----------------
# 返回：@{ Inst = Vtable }
function Game-ReadVtables {
    param([Parameter(Mandatory = $false)][array]$Ents = @())

    $res = @{}
    if ($Ents.Count -eq 0) { return $res }

    $i = 0
    while ($i -lt $Ents.Count) {
        $end = [Math]::Min($i + 119, $Ents.Count - 1)
        $chunk = $Ents[$i..$end]
        $ops = @()
        foreach ($e in $chunk) { $ops += @{ Addr = $e.Inst; Len = 8 } }
        $r = Drv-ReadBatch $ops
        for ($k = 0; $k -lt $chunk.Count -and $k -lt $r.Count; $k++) {
            if ($null -eq $r[$k] -or $r[$k].Length -lt 8) { continue }
            $res[[uint64]$chunk[$k].Inst] = [BitConverter]::ToUInt64($r[$k], 0)
        }
        $i += 120
    }
    return $res
}

# ---------------- 找出与指定 vtable 相同的实体 ----------------
function Game-EntitiesByVtable {
    param(
        [Parameter(Mandatory = $true)][array]$Ents,
        [Parameter(Mandatory = $true)][uint64]$Vtable
    )

    $vts = Game-ReadVtables -Ents $Ents
    $out = @()
    foreach ($e in $Ents) {
        $v = $vts[[uint64]$e.Inst]
        if ($null -ne $v -and $v -eq $Vtable) { $out += $e }
    }
    return ,$out
}

# ================= 带缓存的实体管理器 =================
# 全量扫描慢（约 1.8s），但实体列表变化很慢
# 缓存策略：首次全扫，之后每 $RescanSec 秒才重新全扫一次
# 中间只刷新已知实体的字段（快）

$script:EM = @{
    Ents     = @()
    Players  = @()
    Instance = @{}       # Inst -> 字段快照
    LastScan = [datetime]::MinValue
    PlayerVt = [uint64]0
}

function Game-ManagerReset {
    $script:EM.Ents = @()
    $script:EM.Players = @()
    $script:EM.Instance = @{}
    $script:EM.LastScan = [datetime]::MinValue
    $script:EM.PlayerVt = [uint64]0
}

# 全量重建（慢，约 1.8s）
function Game-ManagerScan {
    param(
        [Parameter(Mandatory = $true)][uint64]$ModBase,
        [int]$ArrSize = 0x100000
    )

    $sw = [Diagnostics.Stopwatch]::StartNew()
    $ents = Game-AllEntities -ModBase $ModBase -ArrSize $ArrSize
    $script:EM.Ents = $ents

    # 本地玩家：优先用已知 idx
    $local = $null
    $loc = Game-FindLocal -ModBase $ModBase
    if ($loc) { $local = $loc }

    if ($local) {
        $vt = Game-ReadVtables -Ents @([PSCustomObject]@{ Inst = $local.Inst; Idx = $local.Idx; Serial = $local.Serial })
        $script:EM.PlayerVt = $vt[[uint64]$local.Inst]
    }

    if ($script:EM.PlayerVt -ne 0) {
        $script:EM.Players = Game-EntitiesByVtable -Ents $ents -Vtable $script:EM.PlayerVt
    } else {
        $script:EM.Players = @()
    }

    $script:EM.LastScan = Get-Date
    $sw.Stop()
    return [PSCustomObject]@{
        ElapsedMs = $sw.ElapsedMilliseconds
        Total     = $ents.Count
        Players   = $script:EM.Players.Count
        Local     = $local
    }
}

# 快速刷新已知实体字段（快，约 40~120ms）
function Game-ManagerRefresh {
    param([switch]$WithPos)

    if (-not $script:EM.Players -or $script:EM.Players.Count -eq 0) { return @{} }

    $fields = Game-ReadFields -Ents $script:EM.Players -WithPos:$WithPos
    foreach ($k in $fields.Keys) { $script:EM.Instance[$k] = $fields[$k] }
    return $fields
}

# 判断是否需要重新全扫
function Game-NeedRescan([int]$RescanSec = 30) {
    if ($script:EM.Ents.Count -eq 0) { return $true }
    return (((Get-Date) - $script:EM.LastScan).TotalSeconds -ge $RescanSec)
}
