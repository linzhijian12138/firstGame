param([string]$Godot = "Godot_v4.7.2-stable_win64_console.exe")
$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot
$root = Join-Path ([System.IO.Path]::GetTempPath()) ("MyFirstGame-" + [guid]::NewGuid().ToString("N"))
$previous = $env:APPDATA
$local = $env:LOCALAPPDATA

# 绝不在实际的用户存档目录里写测试数据。只有 save / load 共用一个测试目录。
function Invoke-GameCheck([string]$ScriptName, [string]$Mode, [int]$Frames, [string]$Seed, [string]$Folder) {
    $env:APPDATA = Join-Path $root "check/save-$Folder"
    $env:LOCALAPPDATA = $env:APPDATA
    $folderPath = Join-Path $env:APPDATA "Godot/app_userdata/MyFirstGame"
    New-Item -ItemType Directory -Path $folderPath -Force | Out-Null
    if ($Seed) { [IO.File]::WriteAllText((Join-Path $folderPath "save.json"), $Seed) }
    $log = Join-Path $root "$Mode.log"
    $output = & $Godot --headless --path $project --log-file $log --script "res://tests/$ScriptName.gd" --fixed-fps 60 --quit-after $Frames -- $Mode 2>&1
    $code = $LASTEXITCODE
    $report = $output -join [Environment]::NewLine
    if ($code -ne 0 -or $report -cmatch "ERROR|FAIL|WARNING" -or $report -notmatch "(?:failures 0|0 failures|failed 0)") {
        Write-Output $report
        throw "Check $Mode failed. See $log"
    }
    Write-Output ("$Mode  " + $output[-1])
}
try {
    Write-Output "Logs: $root"
    Invoke-GameCheck 'suite' 'exam' 26000 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'exam'
    Invoke-GameCheck 'suite' 'walk' 15000 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'walk'
    Invoke-GameCheck 'suite' 'save' 2000 '{"version":2,"x":4681,"y":480,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":"","indoors":true,"computer_on":true}' 'save'
    Invoke-GameCheck 'suite' 'load' 2000 '' 'save'
    Invoke-GameCheck 'suite' 'partial' 2000 '{"version":2,"x":567,"y":107,"facing":"down","flip_h":false,"items":["cpu","board"],"case_side":-1,"case_stage":"SEARCH","tracked":"gpu"}' 'partial'
    Invoke-GameCheck 'suite' 'desk' 2000 '{"version":2,"x":460,"y":220,"facing":"right","flip_h":true,"items":["case","board","cpu","cooler","ram","gpu","ssd","psu"],"case_side":-1,"case_stage":"READY","tracked":"","installed":["board","cpu","ram"]}' 'desk'
    Invoke-GameCheck 'test_threshold' 'threshold' 2000 '' 'threshold'
    Invoke-GameCheck 'test_occlusion30' '60' 2600 '' '60'
    Invoke-GameCheck 'suite' 'end' 13000 '' 'end'
    Invoke-GameCheck 'suite' 'zooms' 1500 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'zooms'
    Invoke-GameCheck 'suite' 'time' 1500 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'time'
    Invoke-GameCheck 'suite' 'food' 4000 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'food'
    Invoke-GameCheck 'suite' 'people' 55000 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'people'
    Invoke-GameCheck 'suite' 'menu' 2800 '' 'menu'
    Invoke-GameCheck 'suite' 'v1carry' 1000 '{"version":1,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"CARRY","tracked":""}' 'v1carry'
    Invoke-GameCheck 'suite' 'v1done' 1000 '{"version":1,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'v1done'
    Invoke-GameCheck 'suite' 'v2carry' 1000 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":["computer"],"case_side":-1,"case_stage":"CARRY","tracked":""}' 'v2carry'
    Invoke-GameCheck 'suite' 'v2done' 1000 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'v2done'
    Invoke-GameCheck 'suite' 'badjson' 1000 '{"version":' 'badjson'
    Invoke-GameCheck 'suite' 'badneeds' 1000 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":"","life":{"needs":[55,-15,30]}}' 'badneeds'
    Invoke-GameCheck 'suite' 'badfuture' 1000 '{"version":55,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'badfuture'
    Invoke-GameCheck 'suite' 'badfriend' 1000 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":"","life":{"friends":[{},{}]}}' 'badfriend'
    Invoke-GameCheck 'suite' 'badparts' 1000 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":["cpu","cpu"],"case_side":-1,"case_stage":"DONE","tracked":""}' 'badparts'
    Invoke-GameCheck 'suite' 'shared' 2600 '{"version":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'shared'
} finally {
    $env:APPDATA = $previous
    $env:LOCALAPPDATA = $local
}
