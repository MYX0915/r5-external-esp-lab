<#
.SYNOPSIS
    真实对局待命：自动捕捉扫描技能触发，立刻定位 SQTable 节点

.DESCRIPTION
    靶场的 Dummy 会被脚本层的 IsPlayer() 过滤掉，
    所以 reconScanRUIs 表只在「真实对局 + 真实玩家」时才会被创建。

    本脚本用于真实对局：
      1. 自动定位本地玩家与其敌人
      2. 高频批量轮询所有敌人的 m_highlightTeamBits(0x1E4)
      3. 任意敌人 TeamBits 发生变化（= 扫描生效）时立即 xref
         搜索 reconScanRUIs 字符串对象的引用
      4. 命中则自动 dump 内存并落盘

    使用者只需要：在对局中看到敌人时按一次扫描技能键。

.PARAMETER StrObj
    reconScanRUIs 字符串对象基址（chars - 0x10）。
    留空则从文件 C:\ProgramData\rui_str_obj.txt 读取。
    若文件不存在或失效，脚本会提示先跑 findstr。

.PARAMETER Ranges
    搜索区域 "base:size,..." 默认三段各 64MB

.PARAMETER PollMs
    轮询间隔，默认 30ms

.PARAMETER Minutes
    待命时长（分钟），默认 25

.EXAMPLE
    .\rui-standby.ps1
    .\rui-standby.ps1 -StrObj 0x14905BD4 -Minutes 20
#>
param(
    [string]$StrObj = '',
    [string]$Ranges = '0x14000000:67108864,0x11000000:67108864,0x18000000:67108864',
    [int]$PollMs = 30,
    [int]$Minutes = 25,
    [string]$Vtable = ''
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

$strObjFile = 'C:\ProgramData\rui_str_obj.txt'
$logFile = 'C:\ProgramData\rui_standby.log'

# 驱动的自动扫描（scan32）每次耗时约 160 秒且会独占 req 循环，
# 导致 rdm 全部超时。这里先停掉，需要描边时再手动 glowsys on。
Send-Req "glowoff`r`n" | Out-Null
Start-Sleep -Milliseconds 800

function Say([string]$msg, [string]$color = 'Gray') {
    Write-Host $msg -ForegroundColor $color
    $ts = (Get-Date).ToString('HH:mm:ss.fff')
    Add-Content -Path $logFile -Value ("[$ts] $msg") -Encoding UTF8 -ErrorAction SilentlyContinue
}

# ---------- 1) 确定字符串对象地址 ----------
if (-not $StrObj) {
    if (Test-Path $strObjFile) {
        $StrObj = (Get-Content $strObjFile -Raw -Encoding UTF8).Trim()
    }
}
if (-not $StrObj) {
    Say "ERROR: 未提供 -StrObj，且 $strObjFile 不存在" 'Red'
    Say "请先执行: Send-Req 'findstr reconScanRUIs'  然后把 chars-0x10 写入该文件" 'Yellow'
    return
}
$sobj = [Convert]::ToUInt64(($StrObj -replace '^0[xX]',''), 16)
$sobjHex = $sobj.ToString('X')

# 验证字符串对象
$vr = Drv-ReadBatch @(@{ Addr = $sobj; Len = 0x20 })
$vb = if ($vr -is [byte[]]) { $vr } elseif ($vr -and $vr.Count -gt 0) { $vr[0] } else { $null }
$valid = $false
if ($vb -and $vb.Length -ge 0x20) {
    $ln = [BitConverter]::ToUInt32($vb, 0xC)
    $tx = [System.Text.Encoding]::ASCII.GetString($vb[0x10..0x1F]) -replace '[^\x20-\x7E]',''
    if ($ln -eq 13 -and $tx -eq 'reconScanRUIs') { $valid = $true }
}
Say ("string obj = 0x{0:X}  valid={1}" -f $sobj, $valid) $(if ($valid) { 'Green' } else { 'Red' })

if (-not $valid) {
    Say "地址失效，自动执行 findstr 重新定位（约 110 秒）..." 'Yellow'
    Remove-Item 'C:\ProgramData\sc_findstr.txt' -Force -ErrorAction SilentlyContinue
    $sendTime = Get-Date
    Send-Req "findstr reconScanRUIs`r`n" | Out-Null

    $found = $null
    for ($w = 0; $w -lt 260; $w++) {
        Start-Sleep -Seconds 1
        if (Test-Path 'C:\ProgramData\sc_findstr.txt') {
            $fi = Get-Item 'C:\ProgramData\sc_findstr.txt'
            if ($fi.LastWriteTime -ge $sendTime) {
                $t = Get-Content $fi.FullName -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
                if ($t -match 'hits=') {
                    foreach ($l in (Get-Content $fi.FullName -Encoding UTF8 -ErrorAction SilentlyContinue)) {
                        if ($l -match 'hit 0x([0-9A-F]+)') { $found = [Convert]::ToUInt64($Matches[1],16); break }
                    }
                    break
                }
            }
        }
        if (($w % 30) -eq 0 -and $w -gt 0) { Say ("  findstr {0}s ..." -f $w) 'DarkGray' }
    }

    if (-not $found) {
        Say "findstr 未命中，无法继续" 'Red'
        return
    }

    $sobj = $found - 0x10
    $sobjHex = $sobj.ToString('X')

    # 校验
    $vr2 = Drv-ReadBatch @(@{ Addr = $sobj; Len = 0x20 })
    $vb2 = if ($vr2 -is [byte[]]) { $vr2 } elseif ($vr2 -and $vr2.Count -gt 0) { $vr2[0] } else { $null }
    if ($vb2 -and $vb2.Length -ge 0x20) {
        $ln2 = [BitConverter]::ToUInt32($vb2, 0xC)
        $tx2 = [System.Text.Encoding]::ASCII.GetString($vb2[0x10..0x1F]) -replace '[^\x20-\x7E]',''
        if ($ln2 -eq 13 -and $tx2 -eq 'reconScanRUIs') {
            Say ("重新定位成功: chars=0x{0:X}  obj=0x{1:X}" -f $found, $sobj) 'Green'
            $sobj.ToString('X') | Set-Content $strObjFile -Encoding UTF8
        } else {
            Say "重新定位到的地址校验失败" 'Red'
            return
        }
    } else {
        Say "重新定位后读取失败" 'Red'
        return
    }
}

# ---------- 2) 搜索区域 ----------
$rangeList = @()
foreach ($r in $Ranges.Split(',')) {
    $p = $r.Split(':')
    $rangeList += [PSCustomObject]@{ Base = $p[0]; Size = [int64]$p[1] }
}

function Invoke-Xref([string]$b, [int64]$sz, [string]$vHex) {
    Remove-Item 'C:\ProgramData\sc_xref.txt' -Force -ErrorAction SilentlyContinue
    Send-Req ("xref {0} {1} 0x{2}`r`n" -f $b, $sz, $vHex) | Out-Null
    for ($i = 0; $i -lt 150; $i++) {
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
    return ,$hits
}

# ---------- 3) 基线 xref ----------
Say "=== baseline xref ===" 'Gray'
$baseHits = @()
foreach ($rg in $rangeList) {
    $h = Invoke-Xref $rg.Base $rg.Size $sobjHex
    Say ("  {0}+{1}MB : {2} hits" -f $rg.Base, [int]($rg.Size/1MB), $h.Count) 'DarkGray'
    $baseHits += $h
}
Say ("baseline total = {0}" -f $baseHits.Count) 'Gray'

# ---------- 4) 主循环 ----------
Say ""
Say "===== STANDBY: 进对局后看到敌人就按扫描技能键 =====" 'Yellow'
Say ("待命时长 {0} 分钟，轮询间隔 {1}ms" -f $Minutes, $PollMs) 'Yellow'
Say ""

$deadline = (Get-Date).AddMinutes($Minutes)
$enemies = @()
$lastRefresh = [datetime]::MinValue
$detectedCount = 0
$pollCount = 0
$lastBits = @{}

while ((Get-Date) -lt $deadline) {
    # 每 20 秒刷新一次敌人列表
    if (((Get-Date) - $lastRefresh).TotalSeconds -gt 20) {
        $mb = Drv-ModuleBase
        if ($mb -ne 0) {
            # 用驱动自带的 findlocal 定位本地玩家（比用户态启发式可靠）
            Remove-Item 'C:\ProgramData\sc_findlocal.txt' -Force -ErrorAction SilentlyContinue
            Send-Req "findlocal`r`n" | Out-Null
            $local = $null
            for ($w = 0; $w -lt 60; $w++) {
                Start-Sleep -Milliseconds 100
                $flf = 'C:\ProgramData\sc_findlocal.txt'
                if (Test-Path $flf) {
                    $line = Get-Content $flf -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_ -match '^idx=' } | Select-Object -First 1
                    if ($line -match 'idx=(\d+) inst=0x([0-9A-F]+) ser=(\d+) hp=(\d+) team=(\d+)') {
                        $local = [PSCustomObject]@{
                            Idx = [int]$Matches[1]; Inst = [Convert]::ToUInt64($Matches[2],16)
                            Serial = [int]$Matches[3]; Hp = [int]$Matches[4]; Team = [int]$Matches[5]
                        }
                        break
                    }
                }
            }
            if ($local) {
                $all = Game-AllEntities -ModBase $mb -ArrSize 0x100000
                if ($all -and $all.Count -gt 0) {
                    if ($Vtable) {
                        $vt = [Convert]::ToUInt64(($Vtable -replace '^0[xX]',''), 16)
                    } else {
                        $vt = (Game-ReadVtables -Ents @([PSCustomObject]@{ Inst = $local.Inst; Idx = $local.Idx; Serial = $local.Serial }))[$local.Inst]
                    }
                    if ($vt -and $vt -ne 0) {
                        $players = Game-EntitiesByVtable -Ents $all -Vtable $vt
                        $f = Game-ReadFields -Ents $players
                        $enemies = @()
                        foreach ($k in $f.Keys) {
                            $e = $f[$k]
                            if ($e.Hp -gt 0 -and $e.Hp -le 300 -and $e.Team -ne $local.Team -and $e.Team -ge 1 -and $e.Team -le 60) {
                                $enemies += [PSCustomObject]@{ Inst = $k; Team = $e.Team }
                            }
                        }
                        Say ("敌人列表刷新: {0} 个（我方队伍 {1}）" -f $enemies.Count, $local.Team) 'Cyan'
                    }
                }
            }
        }
        $lastRefresh = Get-Date
    }

    if ($enemies.Count -eq 0) {
        Start-Sleep -Milliseconds 500
        continue
    }

    # 批量读所有敌人的 TeamBits
    $ops = @()
    foreach ($e in $enemies) { $ops += @{ Addr = $e.Inst + 0x1E4; Len = 4 } }
    $r = Drv-ReadBatch $ops
    $pollCount++

    $changed = $null
    for ($k = 0; $k -lt $enemies.Count; $k++) {
        $bits = 0
        if (-not ($r -is [byte[]]) -and $r.Count -gt $k -and $null -ne $r[$k] -and $r[$k].Length -ge 4) {
            $bits = [BitConverter]::ToUInt32($r[$k], 0)
        }
        $key = $enemies[$k].Inst
        if (-not $lastBits.ContainsKey($key)) { $lastBits[$key] = $bits; continue }
        if ($bits -ne $lastBits[$key]) {
            $changed = [PSCustomObject]@{ Inst = $key; From = $lastBits[$key]; To = $bits }
            $lastBits[$key] = $bits
            break
        }
    }

    if ($changed) {
        $detectedCount++
        Say ""
        Say ("*** 扫描生效 #{0}  实体 0x{1:X}  TeamBits 0x{2:X} -> 0x{3:X} ***" -f $detectedCount, $changed.Inst, $changed.From, $changed.To) 'Green'

        foreach ($rg in $rangeList) {
            $h = Invoke-Xref $rg.Base $rg.Size $sobjHex
            $new = @($h | Where-Object { $baseHits -notcontains $_ })
            Say ("  {0}+{1}MB : {2} hits  new={3}" -f $rg.Base, [int]($rg.Size/1MB), $h.Count, $new.Count) $(if ($new.Count -gt 0) { 'Green' } else { 'Gray' })
            if ($new.Count -gt 0) {
                Say ("    NEW REF: {0}" -f ($new -join ', ')) 'Green'
                foreach ($hs in $new) {
                    $a = [Convert]::ToUInt64(($hs -replace '^0[xX]',''), 16)
                    Say ("    --- dump {0} ---" -f $hs) 'Cyan'
                    $dr = Drv-ReadBatch @(@{ Addr = $a - 0x30; Len = 0x80 })
                    $db = if ($dr -is [byte[]]) { $dr } elseif ($dr -and $dr.Count -gt 0) { $dr[0] } else { $null }
                    if ($db) {
                        for ($i = 0; $i -lt 0x80; $i += 16) {
                            $hex = (($db[$i..($i+15)]) | ForEach-Object { '{0:X2}' -f $_ }) -join ' '
                            $addr = $a - 0x30 + $i
                            $mark = if ($addr -le $a -and $addr + 16 -gt $a) { ' <<<' } else { '' }
                            Say ("      0x{0:X}  {1}{2}" -f $addr, $hex, $mark) 'DarkGray'
                        }
                    }
                }
            }
        }
        Say ""
    }

    if (($pollCount % 2000) -eq 0) {
        Say ("  ...轮询 {0} 次，敌人 {1} 个，已捕获 {2} 次" -f $pollCount, $enemies.Count, $detectedCount) 'DarkGray'
    }
    Start-Sleep -Milliseconds $PollMs
}

Say ""
Say ("待命结束：轮询 {0} 次，捕获 {1} 次扫描" -f $pollCount, $detectedCount) 'Yellow'
Say ("日志: {0}" -f $logFile) 'Yellow'
