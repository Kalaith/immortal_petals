<#
.SYNOPSIS
  Records takes of the trailers with Godot's movie writer, picture and sound: battles and portraits from
  shots.json (staged by shots.gd), the sect and the dance from shots_second.json (by sect_shots.gd), and with
  -Into third those of shots_third.json (by third_shots.gd).
.DESCRIPTION
  Up to four at once, on the hidden desktop of tools/Capture.ps1 (its launcher is read out of that
  file), so no window opens. Writes builds/trailer/raw/<Into>/<name>.avi and <name>.txt with the take's
  marks. The first trailer's takes lie in raw itself: keep them, they cannot be filmed again. -Game films
  another copy of the game, such as an older one.
.EXAMPLE
  .\tools\trailer\Record.ps1 army,march,ring -Into second
#>
param([Parameter(Mandatory)][ValidateCount(1, 4)][string[]]$Names, [string]$Into = 'second', [string]$Game = '', [int]$TimeoutSeconds = 55)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $Game) { $Game = $project }
$fights = Get-Content -Raw (Join-Path $PSScriptRoot 'shots.json') | ConvertFrom-Json
$sect = Get-Content -Raw (Join-Path $PSScriptRoot 'shots_second.json') | ConvertFrom-Json
$third = Get-Content -Raw (Join-Path $PSScriptRoot 'shots_third.json') | ConvertFrom-Json
$launcher = [regex]::Match((Get-Content -Raw (Join-Path $project 'tools\Capture.ps1')), "(?s)Add-Type -TypeDefinition @'\r?\n(.*?)\r?\n'@").Groups[1].Value
if (-not $launcher) { throw 'tools/Capture.ps1 no longer holds the hidden desktop launcher.' }
$godot = Get-ChildItem 'C:\Program Files\Godot' -Filter 'Godot_v4.7.*-stable_win64_console.exe' | Sort-Object Name -Descending | Select-Object -First 1
if (-not $godot) { throw 'Godot 4.7 was not found in C:\Program Files\Godot.' }
$raw = Join-Path $project "builds\trailer\raw\$Into"
New-Item -ItemType Directory -Force $raw | Out-Null
# A process each: the launcher is a type of its own in every one of them.
$jobs = foreach ($name in $Names) {
    # By property: `count` is a word PowerShell has its own answer to.
    $script, $list = if ($Into -eq 'third' -and $third.PSObject.Properties[$name]) { 'third_shots.gd', $third } elseif ($sect.PSObject.Properties[$name]) { 'sect_shots.gd', $sect } else { 'shots.gd', $fights }
    $take = @($list.PSObject.Properties[$name].Value)
    if (-not $take[0]) { throw "No list has a take called $name." }
    Start-Job -Name $name -ArgumentList $launcher, $godot.FullName, $Game, $raw, $name, $take, $script, $TimeoutSeconds -ScriptBlock {
        param($launcher, $godot, $project, $raw, $name, $take, $script, $limit)
        Add-Type -TypeDefinition $launcher
        $arguments = @($godot, '--path', $project, '--resolution', '1920x1080', '--write-movie', (Join-Path $raw "$name.avi"), '--fixed-fps', '60',
            '--log-file', (Join-Path $raw "$name.txt"), '--script', "res://tools/trailer/$script", '--', '--no-save', '--size=1920x1080') + $take
        $command = ($arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
        [HatcheryHiddenDesktop]::Run($command, $project, $limit * 1000)
    }
}
$bad = 0
foreach ($job in $jobs) {
    Wait-Job $job | Out-Null
    $code = Receive-Job $job -ErrorAction Continue | Select-Object -Last 1
    if ($code -ne 0) { $bad++ }
    "== $($job.Name) (exit $code)"
    $log = Join-Path $raw "$($job.Name).txt"
    if (Test-Path $log) { Get-Content $log | Select-String 'MARK|ERROR|at:' | Select-Object -First 12 | ForEach-Object { $_.Line } }
    Remove-Job $job
}
exit $bad
