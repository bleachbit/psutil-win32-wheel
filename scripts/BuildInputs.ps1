#Requires -Version 7.4
# Dot-source this so the caller's $ErrorActionPreference applies

function Get-PinnedVersion {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name
    )
    $pattern = '\A' + [regex]::Escape($Name) + '==([0-9][0-9A-Za-z.]*)(\s|\z)'
    $versions = @(Get-Content -LiteralPath $Path | ForEach-Object {
        if ($_ -cmatch $pattern) { $Matches[1] }
    })
    if ($versions.Count -ne 1) {
        throw "Expected one $Name==VERSION pin in $Path, found $($versions.Count)"
    }
    return $versions[0]
}

# Versions come from the requirements files so Dependabot can bump them
function Get-BuildInputs {
    param([Parameter(Mandatory)][string]$ConfigPath)

    $ConfigPath = (Resolve-Path -LiteralPath $ConfigPath).Path
    $inputsDir = Split-Path -Parent $ConfigPath
    $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json

    $wheelTag = [string]$config.psutil.wheelTag
    if ($wheelTag -cnotmatch '\A[a-z0-9_.]+-[a-z0-9_.]+-[a-z0-9_]+\z') {
        throw "Invalid psutil wheel tag in ${ConfigPath}: $wheelTag"
    }
    if ([string]$config.pygtkwin.archiveSha256 -cnotmatch '\A[0-9a-f]{64}\z') {
        throw "Invalid lowercase SHA256 in ${ConfigPath}: $($config.pygtkwin.archiveSha256)"
    }

    $bootstrapRequirements = Join-Path $inputsDir 'requirements-bootstrap.txt'
    $psutilRequirements = Join-Path $inputsDir 'requirements-psutil.txt'
    $psutilVersion = Get-PinnedVersion -Path $psutilRequirements -Name 'psutil'

    return [pscustomobject]@{
        Config                = $config
        BootstrapRequirements = $bootstrapRequirements
        PsutilRequirements    = $psutilRequirements
        PsutilVersion         = $psutilVersion
        PipVersion            = Get-PinnedVersion -Path $bootstrapRequirements -Name 'pip'
        SetuptoolsVersion     = Get-PinnedVersion -Path $bootstrapRequirements -Name 'setuptools'
        WheelName             = "psutil-$psutilVersion-$wheelTag.whl"
    }
}
