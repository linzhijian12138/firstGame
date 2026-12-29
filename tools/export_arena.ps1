param(
    [string]$Godot = 'Godot_v4.7.2-stable_win64_console.exe',
    [string]$Output = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$config = Get-Content -LiteralPath (Join-Path $root 'project.godot') -Raw -Encoding UTF8
if ($config -notmatch '(?m)^config/version="([\d.]+)"') { throw 'Missing version' }
$version = $Matches[1]
if (-not $Output) { $Output = Join-Path $root "dist/SongfengArena-v$version-win64" }
$Output = [IO.Path]::GetFullPath($Output)
$project = Join-Path $root ("dist/arena-source-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $Output,$project -Force | Out-Null
# 独立导出用白名单快照，仓库里只维护一份格斗代码。
$files = @('settings.gd','travel.gd','ui.gd','assets/dialogue/dialogue_theme.tres',
           'assets/player.png','assets/player.png.import','assets/audio/ui.wav',
           'assets/audio/ui.wav.import','assets/audio/theme.wav','assets/audio/theme.wav.import')
foreach ($file in Get-ChildItem -LiteralPath (Join-Path $root 'arcade') -File) {
    if ($file.Name -match '\.(gd|gd\.uid|tscn)$') { $files += ('arcade/' + $file.Name) }
}
foreach ($name in $files) {
    $dest = Join-Path $project $name
    New-Item -ItemType Directory -Path (Split-Path -Parent $dest) -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $root $name) -Destination $dest
}
$utf = [Text.UTF8Encoding]::new($false)
$config = $config.Replace('config/name="MyFirstGame"','config/name="SongfengArena"')
$config = $config.Replace('res://title.tscn','res://arcade/standalone.tscn')
$config = $config -replace '(?s)\[display\].*?\[rendering\]', @"
[display]

window/size/viewport_width=1152
window/size/viewport_height=648
window/stretch/mode="canvas_items"
window/stretch/aspect="keep"

[rendering]
"@
if ($config -notmatch 'res://arcade/standalone.tscn' -or $config -notmatch 'config/name="SongfengArena"') { throw 'Check arena entry and profile' }
[IO.File]::WriteAllText((Join-Path $project 'project.godot'),$config,$utf)
$preset = Get-Content -LiteralPath (Join-Path $root 'export_presets.cfg') -Raw -Encoding UTF8
$preset = $preset.Replace('MyFirstGame','SongfengArena').Replace('松风小筑','松风擂台')
[IO.File]::WriteAllText((Join-Path $project 'export_presets.cfg'),$preset,$utf)
$exe = Join-Path $Output 'SongfengArena.exe'
& $Godot --headless --path $project --import
if ($LASTEXITCODE -ne 0) { throw 'Arena import failed' }
& $Godot --headless --path $project --export-release 'Windows Desktop' $exe
if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $exe)) { throw 'Arena export failed' }
Copy-Item -LiteralPath (Join-Path $root 'GODOT-LICENSE.txt'),(Join-Path $root '街机操作说明.txt') -Destination $Output
Write-Output "Arena $version   $exe"
