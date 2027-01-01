<#
.SYNOPSIS
  Records takes of the trailer (shots.json, staged by shots.gd) with Godot's movie writer, picture and sound.
.DESCRIPTION
  Up to four at once, on the hidden desktop of tools/Capture.ps1 (its launcher is read out of that
  file), so no window opens. Writes builds/trailer/raw/<name>.avi and <name>.txt with the take's marks.
.EXAMPLE
  .\tools\trailer\Record.ps1 army,march,ring
#>
param([Parameter(Mandatory)][ValidateCount(1, 4)][string[]]$Names, [int]$TimeoutSeconds = 55)
$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$list = Get-Content -Raw (Join-Path $PSScriptRoot 'shots.json') | ConvertFrom-Json
$launcher = [regex]::Match((Get-Content -Raw (Join-Path $project 'tools\Capture.ps1')), "(?s)Add-Type -TypeDefinition @'\r?\n(.*?)\r?\n'@").Groups[1].Value
if (-not $launcher) { throw 'tools/Capture.ps1 no longer holds the hidden desktop launcher.' }
$godot = Get-ChildItem 'C:\Program Files\Godot' -Filter 'Godot_v4.7.*-stable_win64_console.exe' | Sort-Object Name -Descending | Select-Object -First 1
if (-not $godot) { throw 'Godot 4.7 was not found in C:\Program Files\Godot.' }
$raw = Join-Path $project 'builds\trailer\raw'
New-Item -ItemType Directory -Force $raw | Out-Null
# A process each: the launcher is a type of its own in every one of them.
$jobs = foreach ($name in $Names) {
    $take = @($list.$name)
    if (-not $list.$name) { throw "shots.json has no take called $name." }
    Start-Job -Name $name -ArgumentList $launcher, $godot.FullName, $project, $raw, $name, $take, $TimeoutSeconds -ScriptBlock {
        param($launcher, $godot, $project, $raw, $name, $take, $limit)
        Add-Type -TypeDefinition $launcher
        $arguments = @($godot, '--path', $project, '--resolution', '1920x1080', '--write-movie', (Join-Path $raw "$name.avi"), '--fixed-fps', '60',
            '--log-file', (Join-Path $raw "$name.txt"), '--script', 'res://tools/trailer/shots.gd', '--', '--no-save', '--size=1920x1080') + $take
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
