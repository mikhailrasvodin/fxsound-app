param(
    [string]$Configuration = "Release",
    [string]$Platform = "x64"
)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoRoot = Resolve-Path (Join-Path $scriptDir "..\..")
$nsiPath = Join-Path $scriptDir "fxsound.nsi"
$outputDir = Join-Path $scriptDir "Output"

$makensis = (Get-Command makensis.exe -ErrorAction SilentlyContinue).Source
if (-not $makensis) {
    $candidatePaths = @(
        "${env:ProgramFiles(x86)}\NSIS\makensis.exe",
        "${env:ProgramFiles}\NSIS\makensis.exe"
    )

    foreach ($path in $candidatePaths) {
        if (Test-Path $path) {
            $makensis = $path
            break
        }
    }
}

if (-not $makensis) {
    throw "makensis.exe was not found. Install NSIS, then rerun this script."
}

$appExe = Join-Path $repoRoot "bin\$Platform\FxSound.exe"
if (-not (Test-Path $appExe)) {
    throw "Missing $appExe. Build FxSound before creating the installer."
}

$fxdiagExe = Join-Path $repoRoot "bin\$Platform\fxdiag.exe"
if (-not (Test-Path $fxdiagExe)) {
    throw "Missing $fxdiagExe. Build or restore fxdiag.exe before creating the installer."
}

$driverCat = Join-Path $repoRoot "Installer\Drivers\Version14\win10\x64\fxvadntamd64.cat"
if (-not (Test-Path $driverCat)) {
    throw "Missing signed x64 driver catalog: $driverCat"
}

New-Item -ItemType Directory -Force -Path $outputDir | Out-Null

Push-Location $scriptDir
try {
    & $makensis /V2 $nsiPath
    if ($LASTEXITCODE -ne 0) {
        throw "makensis failed with exit code $LASTEXITCODE."
    }
}
finally {
    Pop-Location
}
