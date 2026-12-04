#Requires -Version 7.4
# Run from a full checkout of main
param(
    [Parameter(Mandatory)]
    [string]$Ref,

    [Parameter(Mandatory)]
    [string]$Sha,

    [Parameter(Mandatory)]
    [string]$Repository,

    [string]$RefProtected
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

if ($RefProtected -cne 'true') {
    throw 'The release tag must be covered by an active GitHub ruleset'
}
if ($Ref -cnotmatch '\Arefs/tags/') {
    throw "Not a tag ref: $Ref"
}

$tagCommit = ([string](& git rev-parse --verify "$Ref^{commit}")).Trim()
$eventCommit = ([string](& git rev-parse --verify "$Sha^{commit}")).Trim()
if ($tagCommit -cne $eventCommit) {
    throw 'The release tag no longer points to the triggering commit'
}

$PSNativeCommandUseErrorActionPreference = $false
& git merge-base --is-ancestor $tagCommit HEAD
$ancestorExitCode = $LASTEXITCODE
$PSNativeCommandUseErrorActionPreference = $true
if ($ancestorExitCode -eq 1) {
    throw 'The release tag must point to a commit on main'
}
if ($ancestorExitCode -ne 0) {
    throw "git merge-base failed with exit code $ancestorExitCode"
}

$passedRun = ([string](& gh run list --repo $Repository `
    --workflow build-psutil-win32.yaml --branch main --commit $tagCommit `
    --event push --status success --limit 1 --json databaseId --jq '.[0].databaseId // empty')).Trim()
if (-not $passedRun) {
    throw 'The tagged commit has no successful build workflow run from a push to main'
}
Write-Host "Tagged commit $tagCommit passed main build run $passedRun."
