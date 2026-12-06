<#
.SYNOPSIS
    xref 监视：循环搜索某个 8 字节值，捕捉引用数量变化

.DESCRIPTION
    每轮调用驱动的 xref 命令扫描指定区域，记录命中的绝对地址。
    用于捕捉「扫描技能触发后实体多出的引用」——
    未扫描时实体只被实体数组引用一次，
    被 reconScanRUIs 收录后会多出第二处引用。

.PARAMETER Value
    要搜索的 8 字节值（十六进制），通常是实体实例地址

.PARAMETER Base
    扫描区域起始（十六进制），默认 0x11000000

.PARAMETER Size
    扫描长度（字节，十进制），默认 50331648（48MB）

.PARAMETER Rounds
    循环轮数，默认 25

.PARAMETER WatchSeconds
    每轮之间的观察时间，用于打印当前命中数

.EXAMPLE
    .\xref-watch.ps1 -Value 0x131592C60
#>
param(
    [Parameter(Mandatory = $true)][string]$Value,
    [string]$Base = '0x11000000',
    [int64]$Size = 50331648,
    [int]$Rounds = 25
)

$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
chcp 65001 | Out-Null

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $here 'sc-send.ps1')

$outFile = 'C:\ProgramData\sc_xref.txt'
$v = $Value -replace '^0[xX]', ''

Write-Host ("===== xref watch  value=0x{0}  base={1}  size={2} =====" -f $v.ToUpper(), $Base, $Size) -ForegroundColor Cyan
Write-Host "PRESS Q DURING THE WATCH" -ForegroundColor Yellow
Write-Host ""

$history = @()

for ($round = 1; $round -le $Rounds; $round++) {
    Remove-Item $outFile -Force -ErrorAction SilentlyContinue
    Send-Req ("xref {0} {1} 0x{2}`r`n" -f $Base, $Size, $v) | Out-Null

    $got = $false
    for ($w = 0; $w -lt 20; $w++) {
        Start-Sleep -Milliseconds 100
        if (Test-Path $outFile) {
            $t = Get-Content $outFile -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
            if ($t -match 'hits=') { $got = $true; break }
        }
    }

    if (-not $got) {
        Write-Host ("  round {0,2}: timeout" -f $round) -ForegroundColor DarkRed
        continue
    }

    $hits = @()
    foreach ($line in (Get-Content $outFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
        if ($line -match 'abs 0x([0-9A-F]+)') { $hits += $Matches[1] }
    }
    $count = $hits.Count
    $list = ($hits -join ',')
    Write-Host ("  round {0,2}: hits={1}  [{2}]" -f $round, $count, $list) -ForegroundColor $(if ($count -gt 1) { 'Green' } else { 'Gray' })

    $history += [PSCustomObject]@{ Round = $round; Count = $count; Hits = $list }
}

Write-Host ""
Write-Host "=== summary ===" -ForegroundColor Yellow
$max = ($history | Measure-Object -Property Count -Maximum).Maximum
Write-Host ("max hits seen = {0}" -f $max) -ForegroundColor $(if ($max -gt 1) { 'Green' } else { 'DarkYellow' })

if ($max -gt 1) {
    Write-Host ""
    Write-Host "NEW REFERENCE APPEARED - this is likely the reconScanRUIs entry:" -ForegroundColor Green
    $withExtra = $history | Where-Object { $_.Count -eq $max } | Select-Object -First 1
    Write-Host ("  " + $withExtra.Hits)
} else {
    Write-Host "no extra reference detected (entity only referenced by the entity list)" -ForegroundColor DarkYellow
}
