param([ValidateSet('setup', 'libraries', 'build')][string]$Stage = 'build')
$ErrorActionPreference = 'Stop'
$repo = Split-Path $PSScriptRoot -Parent
Set-Location $repo

function Invoke-Checked([string]$Program, [string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program failed with exit code $LASTEXITCODE" }
}

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if ($Stage -eq 'setup') {
    foreach ($package in @('python310', 'cmake', 'ninja', 'nuget.commandline')) {
        Invoke-Checked -Program choco -Arguments @('install', $package, '-y', '--no-progress')
    }
    $installer = Join-Path $env:TEMP 'astragram-vs-buildtools.exe'
    Invoke-WebRequest 'https://aka.ms/vs/17/release/vs_buildtools.exe' -OutFile $installer
    $installArgs = @('--quiet', '--wait', '--norestart', '--nocache', '--installPath', 'C:\AstraGramBuildTools', '--add', 'Microsoft.VisualStudio.Workload.VCTools', '--includeRecommended', '--add', 'Microsoft.VisualStudio.Component.VC.14.44.17.14.x86.x64', '--add', 'Microsoft.VisualStudio.Component.Windows11SDK.26100')
    $result = Start-Process -FilePath $installer -ArgumentList $installArgs -Wait -PassThru -WindowStyle Hidden
    if ($result.ExitCode -notin @(0, 3010)) { throw "Visual Studio installation failed: $($result.ExitCode)" }
    Invoke-Checked -Program git -Arguments @('submodule', 'update', '--init', '--recursive')
    Invoke-Checked -Program git -Arguments @('config', 'user.name', 'AstraGram CI')
    Invoke-Checked -Program git -Arguments @('config', 'user.email', 'ci@astragram.invalid')
    exit 0
}

if (!(Test-Path $vswhere)) { throw 'Visual Studio Installer was not found. Run setup first.' }
$vs = & $vswhere -latest -products '*' -version '[17.14,18.0)' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'Visual Studio 2022 17.14 or newer is required.' }
$devcmd = Join-Path $vs 'Common7\Tools\VsDevCmd.bat'
$environmentLines = & $env:ComSpec /d /s /c "`"`"$devcmd`" -arch=x64 -host_arch=x64 -vcvars_ver=14.44 -winsdk=10.0.26100.0 >nul && set`""
if ($LASTEXITCODE -ne 0) { throw 'Failed to initialize MSVC 14.44 / Windows SDK 26100.' }
foreach ($line in $environmentLines) {
    if ($line -match '^([^=]+)=(.*)$') { [Environment]::SetEnvironmentVariable($matches[1], $matches[2], 'Process') }
}
$env:PATH = "C:\Python310;C:\Python310\Scripts;C:\ProgramData\chocolatey\bin;$env:PATH"
$env:GYP_MSVS_OVERRIDE_PATH = $vs
$env:GYP_MSVS_VERSION = '2022'
$env:CMAKE_GENERATOR = 'Ninja Multi-Config'
if ($Stage -eq 'libraries') {
    Invoke-Checked -Program python -Arguments @('Telegram/build/prepare/prepare.py', 'skip-release', 'silent', 'qt6')
    exit 0
}

if ($env:TDESKTOP_API_ID -notmatch '^\d+$' -or $env:TDESKTOP_API_HASH -notmatch '^[a-fA-F0-9]{32}$') {
    throw 'Set TDESKTOP_API_ID and TDESKTOP_API_HASH in the Codemagic astragram environment group.'
}
Set-Location (Join-Path $repo 'Telegram')
Invoke-Checked -Program python -Arguments @('configure.py', '-G', 'Ninja Multi-Config', 'x64', 'qt6', "-DTDESKTOP_API_ID=$env:TDESKTOP_API_ID", "-DTDESKTOP_API_HASH=$env:TDESKTOP_API_HASH", '-DCMAKE_CONFIGURATION_TYPES=Debug', '-DCMAKE_MSVC_DEBUG_INFORMATION_FORMAT=', '-DDESKTOP_APP_DISABLE_AUTOUPDATE=ON', '-DDESKTOP_APP_DISABLE_CRASH_REPORTS=ON')
Set-Location $repo
Invoke-Checked -Program cmake -Arguments @('--build', 'out', '--config', 'Debug', '--target', 'Telegram', '--parallel', '8')
$package = Join-Path $repo 'artifacts/AstraGram'
New-Item -ItemType Directory -Force $package | Out-Null
Copy-Item 'out/Debug/Telegram.exe' (Join-Path $package 'AstraGram.exe')
$profileDirectory = Join-Path $package 'TelegramForcePortable'
New-Item -ItemType Directory -Force $profileDirectory | Out-Null
Set-Content -Path (Join-Path $profileDirectory 'README.txt') -Value 'Keep this directory next to AstraGram.exe for an isolated portable profile.' -Encoding ASCII
Compress-Archive -Path "$package/*" -DestinationPath 'artifacts/AstraGram-Windows-x64.zip' -Force
