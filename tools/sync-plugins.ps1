param(
    [switch]$Update,
    [string]$Only,
    [string]$VencordDir = "",
    [switch]$Build
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content (Join-Path $root "plugins.json") -Raw | ConvertFrom-Json
$vencord = if ($VencordDir) { $VencordDir } else { Join-Path $root $manifest.vencordDir }

if (-not (Test-Path (Join-Path $vencord "package.json"))) {
    throw "Vencord was not found at '$vencord'. Clone it next to this repo or fix vencordDir in plugins.json."
}

$userplugins = Join-Path $vencord "src\userplugins"
$stagingRoot = Join-Path ([System.IO.Path]::GetTempPath()) "vencord-plugin-sync"

New-Item -ItemType Directory -Force $userplugins, $stagingRoot | Out-Null

$selected = @($manifest.userplugins | Where-Object { -not $Only -or $_.name -eq $Only })
if ($Only -and $selected.Count -eq 0) {
    throw "No userplugin named '$Only' in plugins.json"
}

# Native stderr is treated as an error record when redirected; relax EAP only for git calls.
function Invoke-Git([string]$directory, [string[]]$arguments) {
    $previous = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        & git -C $directory @arguments 2>&1
    } finally {
        $ErrorActionPreference = $previous
    }
}

function Apply-PluginPatch([string]$pluginName, [string]$directory, [string]$patchRel) {
    $patch = Join-Path $root $patchRel
    if (-not (Test-Path $patch)) {
        throw "[$pluginName] patch not found: $patchRel"
    }

    Invoke-Git $directory @("apply", "--check", $patch) | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "[$pluginName] patch does not apply cleanly: $patchRel"
    }

    Invoke-Git $directory @("apply", $patch) | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "[$pluginName] failed to apply patch: $patchRel"
    }

    Write-Host "[patch] $pluginName <- $patchRel"
}

function Test-PluginPatch([string]$directory, [string]$patchRel) {
    $patch = Join-Path $root $patchRel
    if (-not (Test-Path $patch)) {
        throw "Patch not found: $patchRel"
    }

    Invoke-Git $directory @("apply", "--reverse", "--check", $patch) | Out-Null
    return $LASTEXITCODE -eq 0
}

foreach ($plugin in $selected) {
    $target = Join-Path $userplugins $plugin.name
    $patchRel = $plugin.patch

    if ((Test-Path $target) -and -not $Update) {
        if ($patchRel -and -not (Test-PluginPatch $target $patchRel)) {
            Write-Host "[patch] $($plugin.name) is unpatched, applying $patchRel"
            Apply-PluginPatch $plugin.name $target $patchRel
        }

        Write-Host "[ok]    $($plugin.name) (already installed)"
        continue
    }

    Write-Host "[sync]  $($plugin.name) <- $($plugin.repo)"
    $staging = Join-Path $stagingRoot $plugin.name
    if (Test-Path $staging) { Remove-Item -Recurse -Force $staging }

    Invoke-Git $root @("clone", "--depth", "1", $plugin.repo, $staging) | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to clone $($plugin.repo)"
    }

    $source = if ($plugin.subdir) { Join-Path $staging $plugin.subdir } else { $staging }
    if (-not (Test-Path $source)) {
        throw "Subdirectory '$($plugin.subdir)' not found in $($plugin.name)"
    }

    if ($patchRel) {
        Apply-PluginPatch $plugin.name $source $patchRel
    }

    if (Test-Path $target) { Remove-Item -Recurse -Force $target }
    Copy-Item -Recurse $source $target
    Remove-Item -Recurse -Force (Join-Path $target ".git") -ErrorAction SilentlyContinue
    Write-Host "[added] $($plugin.name)"
}

if ($Build) {
    Write-Host "[build] pnpm build --dev"
    Push-Location $vencord
    $previous = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
        pnpm build --dev
        if ($LASTEXITCODE -ne 0) { throw "Build failed" }
    } finally {
        $ErrorActionPreference = $previous
        Pop-Location
    }
    Write-Host "[build] restart Discord to load the new bundle"
}
