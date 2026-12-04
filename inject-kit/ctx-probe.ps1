<#
.SYNOPSIS
    context 行号探针：给不同敌人挂不同的 context 行号，用于确定哪一行能渲染

.DESCRIPTION
    思路
      把一组候选行号分别写到不同敌人的 m_highlightGenericContexts[0..3]，
      每个敌人只挂一个行号，然后由使用者观察哪一个敌人出现了描边。
      这样一次就能筛掉大部分候选，不用逐行试。

    输出
      控制台会列出 敌人实例 → 行号 → 距离 的对应关系
      按距离排序，最近的排在前面，方便对照

.PARAMETER Rows
    候选行号，逗号分隔，默认 "50,69,1,2,5,10,80,100"

.PARAMETER MaxDist
    距离上限（米），默认 400

.EXAMPLE
    .\ctx-probe.ps1
    .\ctx-probe.ps1 -Rows "50,69,1,2"
#>
param(
    [string]$Rows = '50,69,1,2,5,10,80,100',
    [int]$MaxDist = 400
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')
. (Join-Path $here 'lib\drv.ps1')
. (Join-Path $here 'lib\game.ps1')

$OFF_CTX = 0x2A0

$rowList = @()
foreach ($t in $Rows.Split(',')) {
    $t = $t.Trim()
    if ($t -match '^\d+$') { $rowList += [int]$t }
}
if ($rowList.Count -eq 0) { Write-Host "行号列表为空" -ForegroundColor Red; return }

Write-Host ("候选行号: {0}" -f ($rowList -join ', ')) -ForegroundColor Cyan
Send-Req "glowoff`r`n" | Out-Null
Start-Sleep -Milliseconds 500

$mb = Drv-ModuleBase
if ($mb -eq 0) { Write-Host "模块基址失败" -ForegroundColor Red; return }

Write-Host "等待本地玩家..." -ForegroundColor Yellow
$local = $null
for ($w = 0; $w -lt 60 -and -not $local; $w++) {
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
    if (-not $local) { Start-Sleep -Seconds 1 }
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

# ---------- 收集敌人 ----------
Write-Host "扫描敌人..." -ForegroundColor Yellow
$enemies = @()
for ($try = 0; $try -lt 8 -and $enemies.Count -eq 0; $try++) {
    $all = Game-AllEntities -ModBase $mb -ArrSize 0x200000
    if ($all -and $all.Count -gt 0) {
        $players = Game-EntitiesByVtable -Ents $all -Vtable $vt
        if ($players -and $players.Count -gt 0) {
            $f = Game-ReadFields -Ents $players
            $o = Game-ReadOrigin -Ents $players
            $ang = Drv-Angle
            if ($f.Count -gt 0) {
                foreach ($k in $f.Keys) {
                    if ($k -eq $local.Inst) { continue }
                    $e = $f[$k]
                    if ($e.Hp -le 0 -or $e.Hp -gt 300) { continue }
                    if ($e.Team -lt 1 -or $e.Team -gt 60) { continue }
                    if ($e.Team -eq $local.Team) { continue }
                    $d = 0.0
                    if ($o.ContainsKey($k) -and $ang.HasCam) {
                        $pp = $o[$k]
                        $d = [Math]::Sqrt(($pp.X - $ang.CamX) * ($pp.X - $ang.CamX) + ($pp.Y - $ang.CamY) * ($pp.Y - $ang.CamY)) / 39.37
                        if ($d -gt $MaxDist) { continue }
                    }
                    $enemies += [PSCustomObject]@{ Inst = $k; D = $d; Team = $e.Team }
                }
            }
        }
    }
    if ($enemies.Count -eq 0) { Start-Sleep -Seconds 2 }
}

if ($enemies.Count -eq 0) { Write-Host "没有找到敌人（是否已进对局？）" -ForegroundColor Red; return }
$enemies = $enemies | Sort-Object D
Write-Host ("找到 {0} 个敌人" -f $enemies.Count) -ForegroundColor Green
Write-Host ""

# ---------- 分配行号 ----------
Write-Host "=== 分配方案 ===" -ForegroundColor Cyan
$plan = @()
$i = 0
foreach ($e in $enemies) {
    $row = $rowList[$i % $rowList.Count]
    $plan += [PSCustomObject]@{ Inst = $e.Inst; Row = $row; D = $e.D }
    Write-Host ("  敌人 {0,-2}  0x{1,-11}  行号 {2,-4}  距离 {3:N0} 米" -f $i, $e.Inst.ToString('X'), $row, $e.D) -ForegroundColor Gray
    $i++
}

Write-Host ""
Write-Host "写入 context..." -ForegroundColor Yellow
$w = @()
foreach ($p in $plan) {
    $b = [byte]$p.Row
    $w += @{ Addr = $p.Inst + $OFF_CTX; Bytes = [byte[]]($b, $b, $b, $b) }
}
for ($k = 0; $k -lt $w.Count; $k += 40) {
    $end = [Math]::Min($k + 39, $w.Count - 1)
    [void](Drv-WriteBatch $w[$k..$end])
}

Start-Sleep -Milliseconds 500

Write-Host ""
Write-Host "=== 回读校验 ===" -ForegroundColor Cyan
foreach ($p in $plan) {
    $r = Drv-ReadBatch @(@{ Addr = $p.Inst + $OFF_CTX; Len = 4 }, @{ Addr = $p.Inst; Len = 8 })
    if ($r -and -not ($r -is [byte[]]) -and $null -ne $r[0] -and $null -ne $r[1]) {
        $v = [BitConverter]::ToUInt32($r[0], 0)
        $vtNow = [BitConverter]::ToUInt64($r[1], 0)
        $c0 = $v -band 0xFF
        $c1 = ($v -shr 8) -band 0xFF
        $c2 = ($v -shr 16) -band 0xFF
        $c3 = ($v -shr 24) -band 0xFF
        Write-Host ("  0x{0,-11} 行号 {1,-4} 实际=[{2},{3},{4},{5}] {6}" -f `
            $p.Inst.ToString('X'), $p.Row, $c0, $c1, $c2, $c3, $(if ($vtNow -ne $vt) { '(实体已失效)' } else { '' })) -ForegroundColor Gray
    }
}

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Yellow
Write-Host "  请观察：哪一个敌人身上出现了描边？" -ForegroundColor Yellow
Write-Host "  对照上表的行号，把出现的那个行号告诉我" -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Yellow
