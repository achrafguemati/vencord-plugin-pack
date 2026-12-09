param(
    [switch]$Update,
    [string]$Only,
    [switch]$Build
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content (Join-Path $root "plugins.json") -Raw | ConvertFrom-Json
$vencord = Join-Path $root $manifest.vencordDir
$userplugins = Join-Path $vencord "src\userplugins"
$stagingRoot = Join-Path $env:TEMP "vencord-plugin-sync"

New-Item -ItemType Directory -Force $userplugins, $stagingRoot | Out-Null

$selected = @($manifest.userplugins | Where-Object { -not $Only -or $_.name -eq $Only })
if ($Only -and $selected.Count -eq 0) {
    throw "No userplugin named '$Only' in plugins.json"
}

foreach ($plugin in $selected) {
    $target = Join-Path $userplugins $plugin.name

    if ((Test-Path $target) -and -not $Update) {
        Write-Host "[ok]    $($plugin.name) (already installed)"
        continue
    }

    if ((Test-Path $target) -and $Update) {
        Write-Host "[warn]  replacing $($plugin.name) - local edits will be lost"
    }

    Write-Host "[sync]  $($plugin.name) <- $($plugin.repo)"
    $staging = Join-Path $stagingRoot $plugin.name
    if (Test-Path $staging) { Remove-Item -Recurse -Force $staging }

    git clone --depth 1 $plugin.repo $staging 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[error] clone failed for $($plugin.name)"
        continue
    }

    $source = if ($plugin.subdir) { Join-Path $staging $plugin.subdir } else { $staging }
    if (-not (Test-Path $source)) {
        Write-Host "[error] '$($plugin.subdir)' not found in $($plugin.name)"
        continue
    }

    if (Test-Path $target) { Remove-Item -Recurse -Force $target }
    Copy-Item -Recurse $source $target
    Remove-Item -Recurse -Force (Join-Path $target ".git") -ErrorAction SilentlyContinue
    Write-Host "[added] $($plugin.name)"
}

if ($Build) {
    Write-Host "[build] pnpm build --dev"
    Push-Location $vencord
    try {
        pnpm build --dev 2>&1 | ForEach-Object { Write-Host $_ }
        if ($LASTEXITCODE -ne 0) { throw "Build failed" }
    } finally {
        Pop-Location
    }
    Write-Host "[build] restart Discord to load the new bundle"
}
