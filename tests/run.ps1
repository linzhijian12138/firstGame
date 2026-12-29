param([string]$Godot = "Godot_v4.7.2-stable_win64_console.exe")
$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot
$root = Join-Path ([System.IO.Path]::GetTempPath()) ("MyFirstGame-" + [guid]::NewGuid().ToString("N"))
$previous = $env:APPDATA
$local = $env:LOCALAPPDATA

# 绝不在实际的用户存档目录里写测试数据。连续读写测试在同一临时目录里运行。
function Invoke-GameCheck([string]$ScriptName, [string]$Mode, [int]$Frames, [string]$Seed, [string]$Folder) {
    $env:APPDATA = Join-Path $root "check/save-$Folder"
    $env:LOCALAPPDATA = $env:APPDATA
    $folderPath = Join-Path $env:APPDATA "Godot/app_userdata/MyFirstGame"
    New-Item -ItemType Directory -Path $folderPath -Force | Out-Null
    if ($Seed) { [IO.File]::WriteAllText((Join-Path $folderPath "save_arcade.json"), $Seed) }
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
    Invoke-GameCheck 'suite' 'exam' 26000 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'exam'
    Invoke-GameCheck 'suite' 'walk' 15000 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'walk'
    Invoke-GameCheck 'suite' 'save' 2000 '{"version":4,"clinic":4,"x":4681,"y":480,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":"","indoors":true,"computer_on":true}' 'save'
    Invoke-GameCheck 'suite' 'load' 2000 '' 'save'
    Invoke-GameCheck 'suite' 'partial' 2000 '{"version":4,"clinic":0,"x":567,"y":107,"facing":"down","flip_h":false,"items":["cpu","board"],"case_side":-1,"case_stage":"SEARCH","tracked":"gpu"}' 'partial'
    Invoke-GameCheck 'suite' 'desk' 2000 '{"version":4,"clinic":4,"x":460,"y":220,"facing":"right","flip_h":true,"items":["case","board","cpu","cooler","ram","gpu","ssd","psu"],"case_side":-1,"case_stage":"READY","tracked":"","installed":["board","cpu","ram"]}' 'desk'
    Invoke-GameCheck 'test_threshold' 'threshold' 2000 '' 'threshold'
    Invoke-GameCheck 'test_occlusion30' '60' 2600 '' '60'
    Invoke-GameCheck 'arcade' 'arcade' 2600 '' 'arcade'
    Invoke-GameCheck 'arcade' 'arcade_load' 2000 '' 'arcade'
    Invoke-GameCheck 'dojo' 'dojo' 2200 '' 'dojo'
    Invoke-GameCheck 'drive' 'drive' 2200 '' 'drive'
    Invoke-GameCheck 'suite' 'end' 37000 '' 'end'
    Invoke-GameCheck 'suite' 'ridge_save' 1200 '' 'ridge'
    Invoke-GameCheck 'suite' 'ridge_load' 1200 '' 'ridge'
    Invoke-GameCheck 'suite' 'ridge_search' 1200 '' 'ridge'
    Invoke-GameCheck 'suite' 'video_save' 1600 '' 'share'
    Invoke-GameCheck 'suite' 'video_like' 1200 '' 'share'
    Invoke-GameCheck 'suite' 'video_load' 1600 '' 'share'
    Invoke-GameCheck 'suite' 'zooms' 1500 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'zooms'
    Invoke-GameCheck 'suite' 'time' 1500 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'time'
    Invoke-GameCheck 'suite' 'food' 4000 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'food'
    Invoke-GameCheck 'suite' 'people' 55000 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'people'
    Invoke-GameCheck 'suite' 'menu' 2800 '' 'menu'
    Invoke-GameCheck 'suite' 'carry' 1000 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":["computer"],"case_side":-1,"case_stage":"CARRY","tracked":""}' 'carry'
    Invoke-GameCheck 'suite' 'done' 1000 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'done'
    Invoke-GameCheck 'suite' 'badjson' 1000 '{"version":' 'badjson'
    Invoke-GameCheck 'suite' 'badclinic' 1000 '{"version":4,"clinic":5,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"SEARCH","tracked":"ram"}' 'badclinic'
    Invoke-GameCheck 'suite' 'badram' 1000 '{"version":4,"clinic":2,"x":576,"y":364,"facing":"down","flip_h":false,"items":["ram"],"case_side":-1,"case_stage":"SEARCH","tracked":""}' 'badram'
    Invoke-GameCheck 'suite' 'badneeds' 1000 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":"","life":{"needs":[55,-15,30]}}' 'badneeds'
    Invoke-GameCheck 'suite' 'badfuture' 1000 '{"version":55,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'badfuture'
    Invoke-GameCheck 'suite' 'badfriend' 1000 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":"","life":{"friends":[{},{}]}}' 'badfriend'
    Invoke-GameCheck 'suite' 'badparts' 1000 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":["cpu","cpu"],"case_side":-1,"case_stage":"DONE","tracked":""}' 'badparts'
    Invoke-GameCheck 'suite' 'shared' 2600 '{"version":4,"clinic":4,"x":576,"y":364,"facing":"down","flip_h":false,"items":[],"case_side":-1,"case_stage":"DONE","tracked":""}' 'shared'
} finally {
    $env:APPDATA = $previous
    $env:LOCALAPPDATA = $local
}
