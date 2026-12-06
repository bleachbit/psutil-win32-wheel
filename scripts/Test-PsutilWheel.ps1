#Requires -Version 7.4
param(
    [Parameter(Mandatory)]
    [string]$Wheel,

    [Parameter(Mandatory)]
    [string]$Python,

    [string]$ConfigPath
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not $ConfigPath) {
    $ConfigPath = Join-Path $repoRoot 'build-inputs.json'
}
. (Join-Path $PSScriptRoot 'BuildInputs.ps1')
$inputs = Get-BuildInputs -ConfigPath $ConfigPath

if (-not (Test-Path -LiteralPath $Wheel -PathType Leaf)) {
    throw "Wheel not found at $Wheel"
}
if (-not (Test-Path -LiteralPath $Python -PathType Leaf)) {
    throw "Python executable not found at $Python"
}

$resolvedWheel = (Resolve-Path -LiteralPath $Wheel).Path
$resolvedPython = (Resolve-Path -LiteralPath $Python).Path
$testScript = Join-Path $PSScriptRoot 'test_psutil_wheel.py'
if (-not (Test-Path -LiteralPath $testScript -PathType Leaf)) {
    throw "Smoke test script not found at $testScript"
}

$env:PSUTIL_WHEEL = $resolvedWheel
$env:PSUTIL_EXPECTED_VERSION = $inputs.PsutilVersion

& $resolvedPython -m pip install `
    --isolated `
    --disable-pip-version-check `
    --no-cache-dir `
    --no-index `
    --no-deps `
    --force-reinstall `
    --only-binary ':all:' `
    $resolvedWheel

# -I keeps scripts/ off sys.path so psutil comes from the installed wheel
& $resolvedPython -I $testScript
