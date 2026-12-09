param(
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][string]$Repo,
    [string]$Subdir,
    [switch]$Build
)

$ErrorActionPreference = "Stop"

if ($Name -notmatch '^[A-Za-z0-9_-]+$') {
    throw "Plugin name may only contain letters, numbers, dashes and underscores."
}

$root = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $root "plugins.json"
$manifest = Get-Content $manifestPath -Raw | ConvertFrom-Json

if (@($manifest.userplugins | Where-Object { $_.name -eq $Name }).Count -gt 0) {
    throw "'$Name' is already in plugins.json. Use sync-plugins.ps1 -Only $Name -Update to reinstall it."
}

$entry = [ordered]@{ name = $Name; repo = $Repo }
if ($Subdir) { $entry.subdir = $Subdir }

$manifest.userplugins = @($manifest.userplugins) + [pscustomobject]$entry
$manifest | ConvertTo-Json -Depth 10 | Set-Content $manifestPath
Write-Host "[manifest] added $Name"

$syncArgs = @("-Only", $Name)
if ($Build) { $syncArgs += "-Build" }
& (Join-Path $PSScriptRoot "sync-plugins.ps1") @syncArgs
