<#
.SYNOPSIS
    ReconScan RUI 表捕获 —— 真实对局专用

.DESCRIPTION
    目标：在玩家释放扫描技能（猎犬Q / 希尔等）的 3 秒窗口内，
    抓到 reconScanRUIs 哈希表被创建的证据（字符串对象出现新引用），
    进而定位 SQTable 指针。

    原理：
      Squirrel 表节点的 key 字段保存 SQString 指针。
      表创建前该字符串无人引用；创建后会出现 1~2 处引用。

    关键设计：
      · 启动先发 glowoff，避免驱动自动扫描独占请求循环
      · 启动时清理 worker/aim2，避免抢占请求文件
      · 字符串对象地址自动校验，失效则自动 findstr 重新定位
      · 触发检测：轮询所有玩家实体的 m_highlightTeamBits(0x1E4)，
        任一实体发生变化即认为技能生效
      · 优先扫描字符串所在区域（±64MB），这是最可能命中 SQTable 的范围

.PARAMETER Minutes
    待命时长（分钟），默认 40

.PARAMETER Ranges
    搜索范围 "base:size,..." 按优先级排列
#>
param(
    [int]$Minutes = 40,
    [string]$Ranges = ''
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

$strObjFile = 'C:\ProgramData\rui_str.txt'
$logFile    = 'C:\ProgramData\rui_catch.log'

function Say([string]$m, [string]$c = 'Gray') {
    Write-Host $m -ForegroundColor $c
    Add-Content -Path $logFile -Value ("[{0:HH:mm:ss.fff}] {1}" -f (Get-Date), $m) -Encoding UTF8 -ErrorAction SilentlyContinue
}

Say "===== ReconScan RUI 捕获 =====" 'Cyan'

# ---------- 0) 清理干扰 ----------
Say "清理 worker / aim2（避免抢占请求文件）" 'DarkGray'
$pidFile = 'C:\ProgramData\fx_worker.pid'
if (Test-Path $pidFile) {
    try {
        $op = [int](Get-Content $pidFile -Raw -ErrorAction SilentlyContinue)
        if ($op -gt 0) { Stop-Process -Id $op -Force -ErrorAction SilentlyContinue }
    } catch { }
    Remove-Item $pidFile -Force -ErrorAction SilentlyContinue
}
Get-Process aim2, naim -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch { } }
$me = $PID
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.ProcessId -ne $me -and $_.CommandLine -match 'worker\.ps1|menu\.ps1' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 800

Send-Req "glowoff`r`n" | Out-Null
Start-Sleep -Milliseconds 600

# ---------- 1) 驱动与模块 ----------
$mb = Drv-ModuleBase
if ($mb -eq 0) { Say "模块基址读取失败（驱动未加载或游戏未运行）" 'Red'; return }
Say ("模块基址 0x{0:X}" -f $mb) 'Cyan'

# ---------- 2) 字符串对象 ----------
function Test-StrObj([uint64]$obj) {
    $r = Drv-ReadBatch @(@{ Addr = $obj; Len = 0x20 })
    $b = if ($r -is [byte[]]) { $r } elseif ($r -and $r.Count -gt 0) { $r[0] } else { $null }
    if (-not $b -or $b.Length -lt 0x20) { return $false }
    $ln = [BitConverter]::ToUInt32($b, 0xC)
    $tx = [System.Text.Encoding]::ASCII.GetString($b[0x10..0x1F]) -replace '[^\x20-\x7E]', ''
    return ($ln -eq 13 -and $tx -eq 'reconScanRUIs')
}

$sobj = [uint64]0
if (Test-Path $strObjFile) {
    $t = (Get-Content $strObjFile -Raw -ErrorAction SilentlyContinue).Trim()
    if ($t -match '^[0-9A-Fa-f]+$') { $sobj = [Convert]::ToUInt64($t, 16) }
}
if ($sobj -ne 0 -and (Test-StrObj $sobj)) {
    Say ("字符串对象有效 0x{0:X}" -f $sobj) 'Green'
} else {
    Say "字符串对象失效，执行 findstr 重新定位（约 110 秒）" 'Yellow'
    Remove-Item 'C:\ProgramData\sc_findstr.txt' -Force -ErrorAction SilentlyContinue
    $sendAt = Get-Date
    Send-Req "findstr reconScanRUIs`r`n" | Out-Null

    $chars = [uint64]0
    for ($w = 0; $w -lt 260; $w++) {
        Start-Sleep -Seconds 1
        $fp = 'C:\ProgramData\sc_findstr.txt'
        if (Test-Path $fp) {
            $fi = Get-Item $fp
            if ($fi.LastWriteTime -ge $sendAt) {
                $txt = Get-Content $fp -Encoding UTF8 -ErrorAction SilentlyContinue
                if ($txt -match 'hits=') {
                    foreach ($l in $txt) {
                        if ($l -match 'hit 0x([0-9A-F]+)') { $chars = [Convert]::ToUInt64($Matches[1], 16); break }
                    }
                    break
                }
            }
        }
        if (($w % 30) -eq 0 -and $w -gt 0) { Say ("  findstr {0}s ..." -f $w) 'DarkGray' }
    }

    if ($chars -eq 0) { Say "findstr 未命中，退出" 'Red'; return }
    $sobj = $chars - 0x10
    if (-not (Test-StrObj $sobj)) { Say "定位到的地址校验失败" 'Red'; return }
    Say ("字符串对象 chars=0x{0:X}  obj=0x{1:X}" -f $chars, $sobj) 'Green'
    try {
        Remove-Item $strObjFile -Force -ErrorAction SilentlyContinue
        [System.IO.File]::WriteAllText($strObjFile, $sobj.ToString('X'), (New-Object System.Text.UTF8Encoding($false)))
        Say "字符串对象地址已缓存" 'DarkGray'
    } catch {
        Say ("缓存写入失败（不影响本次运行）：" + $_.Exception.Message) 'DarkYellow'
    }
}
$sobjHex = $sobj.ToString('X')

# ---------- 3) 搜索范围（优先字符串附近） ----------
$rangeList = @()
if ($Ranges) {
    foreach ($r in $Ranges.Split(',')) {
        $p = $r.Split(':')
        $rangeList += [PSCustomObject]@{ Base = $p[0]; Size = [int64]$p[1] }
    }
} else {
    # 正确对齐：清掉低 26 位得到 64MB 块基址
    $blk = $sobj - ($sobj % 67108864)
    $rangeList += [PSCustomObject]@{ Base = ('0x{0:X}' -f $blk); Size = 67108864 }
    if ($blk -ge 67108864) {
        $rangeList += [PSCustomObject]@{ Base = ('0x{0:X}' -f ($blk - 67108864)); Size = 67108864 }
    }
    $rangeList += [PSCustomObject]@{ Base = ('0x{0:X}' -f ($blk + 67108864)); Size = 67108864 }
}
foreach ($rg in $rangeList) { Say ("  搜索范围 {0} +{1}MB" -f $rg.Base, [int]($rg.Size / 1MB)) 'DarkGray' }

function Invoke-Xref([string]$b, [int64]$sz, [string]$v) {
    Remove-Item 'C:\ProgramData\sc_xref.txt' -Force -ErrorAction SilentlyContinue
    Send-Req ("xref {0} {1} 0x{2}`r`n" -f $b, $sz, $v) | Out-Null
    for ($i = 0; $i -lt 120; $i++) {
        Start-Sleep -Milliseconds 50
        if (Test-Path 'C:\ProgramData\sc_xref.txt') {
            $t = Get-Content 'C:\ProgramData\sc_xref.txt' -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
            if ($t -match 'hits=') { break }
        }
    }
    $hits = @()
    foreach ($l in (Get-Content 'C:\ProgramData\sc_xref.txt' -Encoding UTF8 -ErrorAction SilentlyContinue)) {
        if ($l -match 'abs 0x([0-9A-F]+)') { $hits += ('0x' + $Matches[1]) }
    }
    return , $hits
}

# ---------- 4) 本地玩家与玩家列表 ----------
function Get-Local {
    Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
    Send-Req "findlocal`r`n" | Out-Null
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 100
        $f = 'C:\ProgramData\sc_findlocal.txt'
        if (Test-Path $f) {
            $l = Get-Content $f -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^idx=' } | Select-Object -First 1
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

Say "等待进入对局..." 'Yellow'
$local = $null
$waitSec = 0
while (-not $local -and $waitSec -lt 900) {
    $local = Get-Local
    if (-not $local) {
        $waitSec += 4
        if (($waitSec % 40) -eq 0) { Say ("  等待中 {0}s" -f $waitSec) 'DarkGray' }
    }
}
if (-not $local) { Say "15 分钟内未找到本地玩家，退出" 'Red'; return }
Say ("本地玩家 0x{0:X}  team={1}  hp={2}" -f $local.Inst, $local.Team, $local.Hp) 'Cyan'

$vtm = Game-ReadVtables -Ents @([PSCustomObject]@{ Inst = $local.Inst; Idx = $local.Idx; Serial = $local.Serial })
$vt = $vtm[$local.Inst]
if (-not $vt) { Say "vtable 读取失败" 'Red'; return }
Say ("vtable 0x{0:X}" -f $vt) 'DarkGray'

# ---------- 5) 基线 xref ----------
Say "=== 基线 xref（表尚未创建）===" 'Gray'
$baseHits = @()
foreach ($rg in $rangeList) {
    $h = Invoke-Xref $rg.Base $rg.Size $sobjHex
    Say ("  {0}: {1} 处" -f $rg.Base, $h.Count) 'DarkGray'
    $baseHits += $h
}
Say ("基线合计 {0} 处引用" -f $baseHits.Count) 'Gray'

# ---------- 6) 主循环：等技能触发 ----------
Say ""
Say "===== 待命：进对局后看到敌人就按扫描技能键 =====" 'Yellow'
Say ("时长 {0} 分钟" -f $Minutes) 'Yellow'
Say ""

$deadline = (Get-Date).AddMinutes($Minutes)
$enemies = @()
$lastRefresh = [datetime]::MinValue
$prevBits = @{}
$detected = 0
$poll = 0

while ((Get-Date) -lt $deadline) {
    if (((Get-Date) - $lastRefresh).TotalSeconds -gt 3) {
        $all = Game-AllEntities -ModBase $mb -ArrSize 0x100000
        if ($all -and $all.Count -gt 0) {
            $players = Game-EntitiesByVtable -Ents $all -Vtable $vt
            $f = Game-ReadFields -Ents $players
            $enemies = @()
            foreach ($k in $f.Keys) {
                $e = $f[$k]
                if ($e.Hp -le 0 -or $e.Hp -gt 300) { continue }
                if ($e.Team -lt 1 -or $e.Team -gt 60) { continue }   # 排除未初始化实体
                if ($e.Team -eq $local.Team) { continue }
                $enemies += [PSCustomObject]@{ Inst = $k; Hp = $e.Hp }
            }
            if ($enemies.Count -gt 0 -and (($poll % 40) -eq 0)) {
                Say ("敌人 {0} 个" -f $enemies.Count) 'Cyan'
            }
        }
        $lastRefresh = Get-Date
    }

    if ($enemies.Count -eq 0) { Start-Sleep -Milliseconds 300; continue }

    # 同时读 vtable 与 TeamBits：实体可能已被回收，
    # 地址被别的对象复用，必须校验 vtable 才能信这个值
    $ops = @()
    foreach ($e in $enemies) {
        $ops += @{ Addr = $e.Inst;           Len = 8 }   # 偶数下标 = vtable
        $ops += @{ Addr = $e.Inst + 0x1E4;   Len = 4 }   # 奇数下标 = TeamBits
    }
    $r = Drv-ReadBatch $ops
    $poll++

    $changed = $null
    $deadCount = 0
    for ($k = 0; $k -lt $enemies.Count; $k++) {
        $iVt   = $k * 2
        $iBits = $k * 2 + 1
        if ($r -is [byte[]]) { break }
        if ($r.Count -le $iBits -or $null -eq $r[$iVt] -or $null -eq $r[$iBits]) { continue }

        # vtable 校验：不匹配说明实体已回收 / 地址被复用
        $vNow = [BitConverter]::ToUInt64($r[$iVt], 0)
        if ($vNow -ne $vt) { $deadCount++; continue }

        $bits = [BitConverter]::ToUInt32($r[$iBits], 0)
        $key = $enemies[$k].Inst
        if (-not $prevBits.ContainsKey($key)) { $prevBits[$key] = $bits; continue }
        if ($bits -ne $prevBits[$key]) {
            # 只有合理的 bit 位组合才算触发（避免 float 垃圾值）
            $okFrom = ($prevBits[$key] -eq 0 -or $prevBits[$key] -lt 0x100000)
            $okTo   = ($bits -eq 0 -or $bits -lt 0x100000)
            if ($okFrom -and $okTo) {
                $changed = [PSCustomObject]@{ Inst = $key; From = $prevBits[$key]; To = $bits }
            }
            $prevBits[$key] = $bits
            if ($changed) { break }
        }
    }
    if ($deadCount -gt 0 -and (($poll % 200) -eq 0)) {
        Say ("  （{0} 个实体已回收，跳过）" -f $deadCount) 'DarkGray'
    }

    if ($changed) {
        $detected++
        Say ""
        Say ("*** 技能生效 #{0}  实体 0x{1:X}  TeamBits 0x{2:X} -> 0x{3:X} ***" -f $detected, $changed.Inst, $changed.From, $changed.To) 'Green'
        foreach ($rg in $rangeList) {
            $h = Invoke-Xref $rg.Base $rg.Size $sobjHex
            $new = @($h | Where-Object { $baseHits -notcontains $_ })
            Say ("  {0}: {1} 处  新增 {2}" -f $rg.Base, $h.Count, $new.Count) $(if ($new.Count -gt 0) { 'Green' } else { 'Gray' })
            foreach ($hs in $new) {
                Say ("    ★ 新引用 {0}" -f $hs) 'Green'
                $a = [Convert]::ToUInt64(($hs -replace '^0[xX]', ''), 16)
                $dr = Drv-ReadBatch @(@{ Addr = $a - 0x30; Len = 0x80 })
                $db = if ($dr -is [byte[]]) { $dr } elseif ($dr -and $dr.Count -gt 0) { $dr[0] } else { $null }
                if ($db) {
                    for ($i = 0; $i -lt 0x80; $i += 16) {
                        $end = [Math]::Min($i + 15, $db.Length - 1)
                        $hexb = (($db[$i..$end]) | ForEach-Object { '{0:X2}' -f $_ }) -join ' '
                        Say ("      0x{0:X}  {1}" -f ($a - 0x30 + $i), $hexb) 'DarkGray'
                    }
                }
            }
        }
    }

    if (($poll % 3000) -eq 0) { Say ("  ...轮询 {0} 次，敌人 {1}，已捕获 {2}" -f $poll, $enemies.Count, $detected) 'DarkGray' }
    Start-Sleep -Milliseconds 30
}

Say ""
Say ("待命结束：轮询 {0} 次，捕获 {1} 次" -f $poll, $detected) 'Yellow'
Say ("日志 {0}" -f $logFile) 'Yellow'
