# Собирает локальную версию из отдельной копии. Запускать в Windows PowerShell или pwsh.
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^[\p{L}0-9][\p{L}0-9_-]{0,47}$')]
    [string]$Milestone,
    [string]$Godot = "$env:TEMP\bramble-godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe",
    [ValidateSet('debug', 'release')]
    [string]$Configuration = 'release',
    [string]$TemplatePath,
    [switch]$DesktopShortcut
)

$ErrorActionPreference = 'Stop'
$Configuration = $Configuration.ToLowerInvariant()
$root = Split-Path -Parent $PSScriptRoot
$build = Join-Path $root 'build'
$stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
$label = "ProjectBramble-$stamp-$Milestone-$Configuration-win64"
$windows = Join-Path $build 'Windows'
$archive = Join-Path $build "Releases\$label.zip"
$logDir = Join-Path $build "Logs\$label"
$work = Join-Path ([System.IO.Path]::GetTempPath()) ("bramble-export-" + [guid]::NewGuid().ToString('N'))
$source = Join-Path $work 'project'
$output = Join-Path $work 'Windows'
$exe = Join-Path $output 'ProjectBramble.exe'
$utf8 = [System.Text.UTF8Encoding]::new($false)
$Godot = (Get-Item -LiteralPath $Godot).FullName
if (Test-Path -LiteralPath $archive) { throw "Archive already exists: $archive" }
foreach ($folder in @($source, $output, $logDir, (Split-Path -Parent $archive))) {
    [void][System.IO.Directory]::CreateDirectory($folder)
}

function Invoke-BrambleStep([string]$Name, [string[]]$Arguments) {
    $log = Join-Path $logDir "$Name.log"
    & $Godot --headless --audio-driver Dummy --path $source --log-file $log @Arguments *> (Join-Path $logDir "$Name.txt")
    if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $log) -or
        (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR:|SHADER ERROR:|^ERROR:' -Quiet)) {
        throw "Godot $Name failed. Inspect $log"
    }
}

try {
    Copy-Item -LiteralPath (Join-Path $root 'project.godot') -Destination $source
    $version = (& $Godot --headless --path $source --version | Select-Object -First 1)
    if ($version -notmatch '^(4\.\d+(?:\.\d+)?\.stable)\.') { throw "Expected a stable Godot 4 console executable, got $version" }
    $release = $Matches[1]
    if (!$TemplatePath) {
        $binary = "windows_${Configuration}_x86_64.exe"
        $TemplatePath = "$env:APPDATA\Godot\export_templates\$release\$binary"
        if (!(Test-Path -LiteralPath $TemplatePath)) {
            $TemplatePath = "$env:LOCALAPPDATA\ProjectBramble\templates\$release\$binary"
        }
    }
    $template = (Get-Item -LiteralPath $TemplatePath).FullName.Replace('\', '/')
    foreach ($path in @('game', 'art\heroes', 'art\enemies', 'art\environment', 'art\audio', 'art\prototype', 'art\story', 'art\ui', 'art\models\in-the-wake',
        'art\skill-icons-atlas.png', 'art\skill-icons-atlas.png.import',
        'art\concepts\refuge-dancer\poppy-blockout-v5.glb', 'art\concepts\refuge-dancer\amber-fan-fitting-v3.glb',
        'art\concepts\refuge-dancer\moon-bells-fitting-v3.glb')) {
        $item = Join-Path $root $path
        if (!(Test-Path -LiteralPath $item) -and ($path.StartsWith('art\concepts\') -or $path.EndsWith('.import'))) { continue }
        $dest = Join-Path $source $path
        [void][System.IO.Directory]::CreateDirectory((Split-Path -Parent $dest))
        if ($path -eq 'game') {
            $sources = @('warrior-idle-grounded.glb*', 'warrior-run-v2.glb*', 'warrior-death-grounded-v2.glb*',
                'warrior-idle-grounded_*.png*', 'warrior-run-v2_*.png*', 'warrior-death-grounded-v2_*.png*')
            Copy-Item -LiteralPath $item -Exclude $sources -Recurse -Destination $dest
        } else {
            Copy-Item -LiteralPath $item -Recurse -Destination $dest
        }
    }
    $preset = @"
[preset.0]
name="Windows Desktop"
platform="Windows Desktop"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
script_export_mode=2

[preset.0.options]
custom_template/$Configuration="$template"
debug/export_console_wrapper=0
binary_format/embed_pck=true
binary_format/architecture="x86_64"
codesign/enable=false
application/modify_resources=false
"@
    [System.IO.File]::WriteAllText((Join-Path $source 'export_presets.cfg'), $preset, $utf8)
    Write-Output "Importing $label with $version"
    Invoke-BrambleStep 'import' @('--import')
    Write-Output "Exporting $label"
    Invoke-BrambleStep 'export' @("--export-$Configuration", 'Windows Desktop', $exe)
    if ((Get-Item -LiteralPath $exe).Length -le (Get-Item -LiteralPath $TemplatePath).Length) { throw 'Empty game package' }
    $log = Join-Path $logDir 'smoke.log'
    $test = Start-Process -FilePath $exe -WorkingDirectory $output -ArgumentList @('--headless', '--audio-driver', 'Dummy', '--quit-after', '12', '--log-file', ('"' + $log + '"')) -WindowStyle Hidden -PassThru
    if (!$test.WaitForExit(120000)) {
        $test.Kill()
        throw "Timed out testing $exe"
    }
    if ($test.ExitCode -ne 0 -or !(Test-Path -LiteralPath $log) -or
        (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR:|SHADER ERROR:|^ERROR:' -Quiet)) {
        throw "Startup failed. Inspect $log"
    }
    $controls = @"
Project Bramble · $stamp · $Milestone · Windows x64 · $Configuration

Запуск — ProjectBramble.exe
WASD или стрелки — движение
Пробел или правая кнопка мыши — способность героя
Tab — переключить автоматическое и ручное прицеливание
1–5 — выбрать карту по номеру
M или \ — открыть или закрыть карту
F9 — из рощи сразу в Корневые водоводы. Переход в одну сторону без новой точки сохранения.
F10 — из Рощи выбрать главу 4, 5 или 6 с готовым билдом 20-го уровня. Пробный забег не изменит сохранение, награды и историю.
После победы над Сердцем Терновника откроется карта биомов. Нажмите E у стола в убежище или кнопку «Карта биомов».
В каждом походе три карты. После победы над боссом герой вернётся в убежище с добычей и сохранит билд. При гибели пропадёт добыча текущего биома.
До выхода можно улучшить героя у Алтаря Корней, выучить приём и подарить находки танцовщицам.
На уроке нажимайте Пробел или ЛКМ, когда огни встретятся в круге. Esc — прервать урок.
E — взаимодействие
F3 — показать или скрыть статистику
Esc — закрыть карту или меню, поставить игру на паузу

Godot Engine $release · https://godotengine.org/license/
"@
    [System.IO.File]::WriteAllText((Join-Path $output 'Controls.txt'), $controls, [System.Text.UTF8Encoding]::new($true))
    $credits = Join-Path $output 'Licenses'
    [void][System.IO.Directory]::CreateDirectory($credits)
    foreach ($credit in @('art\prototype\kaykit-adventurers\LICENSE.txt', 'art\ui\glossary\Alegreya-OFL.txt', 'art\environment\grove\Sources.txt')) {
        $file = Join-Path $source $credit
        if (Test-Path -LiteralPath $file) { Copy-Item -LiteralPath $file -Destination $credits }
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::CreateFromDirectory($output, $archive, [System.IO.Compression.CompressionLevel]::Fastest, $false)
    [void][System.IO.Directory]::CreateDirectory($windows)
    foreach ($item in (Get-ChildItem -LiteralPath $output)) {
        Copy-Item -LiteralPath $item.FullName -Destination $windows -Recurse -Force
    }
    $latest = Join-Path $windows 'ProjectBramble.exe'
    if ($DesktopShortcut) {
        $linkPath = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Project Bramble — актуальная версия.lnk'
        $link = (New-Object -ComObject WScript.Shell).CreateShortcut($linkPath)
        $link.TargetPath = $latest
        $link.WorkingDirectory = $windows
        $link.Description = "Project Bramble · $Milestone · $stamp"
        $link.Save()
        Write-Output $linkPath
    }
    Write-Output $latest
    Write-Output $archive
} finally {
    $resolved = (Resolve-Path -LiteralPath $work).Path
    if ($resolved -eq $work -and (Split-Path -Leaf $resolved) -match '^bramble-export-[a-f0-9]{32}$' -and
        (Split-Path -Parent $resolved) -eq [System.IO.Path]::GetTempPath().TrimEnd('\')) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
