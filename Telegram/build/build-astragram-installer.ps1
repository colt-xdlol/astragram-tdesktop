param(
    [Parameter(Mandatory = $true)][string]$PayloadDir,
    [Parameter(Mandatory = $true)][string]$OutputDir,
    [switch]$VerifyInstall
)
$ErrorActionPreference = 'Stop'
$PayloadDir = (Resolve-Path -LiteralPath $PayloadDir).Path
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null
$OutputDir = (Resolve-Path -LiteralPath $OutputDir).Path
foreach ($relative in @('AstraGram.exe', 'TelegramForcePortable\README.txt')) {
    if (-not (Test-Path -LiteralPath (Join-Path $PayloadDir $relative) -PathType Leaf)) {
        throw "Missing payload file: $relative"
    }
}
$versionText = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'version') -Raw
$version = [regex]::Match($versionText, '(?m)^AppVersionStr\s+(\d+\.\d+\.\d+)\s*$').Groups[1].Value
if (-not $version) { throw 'Application version was not found' }
$iscc = Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'
if (-not (Test-Path -LiteralPath $iscc)) {
    $iscc = (Get-Command ISCC.exe -ErrorAction Stop).Source
}
& $iscc "/DPayloadDir=$PayloadDir" "/DInstallerOutputDir=$OutputDir" "/DMyAppVersion=$version" (Join-Path $PSScriptRoot 'astragram-setup.iss')
if ($LASTEXITCODE -ne 0) { throw "Installer compiler failed: $LASTEXITCODE" }
$setup = Join-Path $OutputDir 'AstraGram-Setup-x64.exe'
$hash = (Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash.ToLowerInvariant()
"$hash  AstraGram-Setup-x64.exe" | Set-Content -LiteralPath "$setup.sha256" -Encoding ascii
if ($VerifyInstall) {
    $app = Join-Path $env:USERPROFILE 'AstraGram'
    if (Test-Path -LiteralPath $app) { throw "Smoke test requires a clean profile: $app" }
    $shortcut = Join-Path ([Environment]::GetFolderPath('Desktop')) 'AstraGram.lnk'
    if (Test-Path -LiteralPath $shortcut) { throw 'An existing desktop shortcut would be overwritten' }
    $arguments = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-'
    foreach ($attempt in 1..2) {
        $process = Start-Process -FilePath $setup -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
        if ($process.ExitCode -ne 0) { throw "Install failed: $($process.ExitCode)" }
        $installedExe = Join-Path $app 'AstraGram.exe'
        if ((Get-FileHash -LiteralPath $installedExe).Hash -ne (Get-FileHash -LiteralPath (Join-Path $PayloadDir 'AstraGram.exe')).Hash) {
            throw 'The installed executable differs from the original build'
        }
        $link = (New-Object -ComObject WScript.Shell).CreateShortcut($shortcut)
        if ($link.TargetPath -ne $installedExe -or $link.WorkingDirectory -ne $app) { throw 'Invalid desktop shortcut' }
        $sentinel = Join-Path $app 'TelegramForcePortable\tdata\installer-smoke-sentinel'
        if ($attempt -eq 1) {
            New-Item -ItemType Directory -Force -Path (Split-Path $sentinel) | Out-Null
            'preserve-user-data' | Set-Content -LiteralPath $sentinel
        } elseif ((Get-Content -LiteralPath $sentinel -Raw).Trim() -ne 'preserve-user-data') {
            throw 'Reinstallation changed user data'
        }
    }
    $process = Start-Process -FilePath (Join-Path $app 'unins000.exe') -ArgumentList $arguments -WindowStyle Hidden -Wait -PassThru
    if ($process.ExitCode -ne 0) { throw "Uninstall failed: $($process.ExitCode)" }
    if (Test-Path -LiteralPath $installedExe) { throw 'Uninstall left the executable installed' }
    if (Test-Path -LiteralPath $shortcut) { throw 'Uninstall left the desktop shortcut installed' }
    if ((Get-Content -LiteralPath $sentinel -Raw).Trim() -ne 'preserve-user-data') { throw 'Uninstall deleted user data' }
    Write-Output 'INSTALL_REINSTALL_SHORTCUT_UNINSTALL_DATA_PRESERVATION_PASSED'
}
