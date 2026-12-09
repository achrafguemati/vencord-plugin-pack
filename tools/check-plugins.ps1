param(
    [string]$VencordDir = ""
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content (Join-Path $root "plugins.json") -Raw | ConvertFrom-Json
$vencord = if ($VencordDir) { $VencordDir } else { Join-Path $root $manifest.vencordDir }
$rendererPath = Join-Path $vencord "dist\renderer.js"
$renderer = if (Test-Path $rendererPath) { Get-Content $rendererPath -Raw } else { "" }

function Test-AppliedPatch([string]$directory, [string]$patchRel) {
    $patch = Join-Path $root $patchRel

    Push-Location $directory
    try {
        git apply --reverse --check $patch 2>&1 | Out-Null
        return $LASTEXITCODE -eq 0
    } finally {
        Pop-Location
    }
}

$rows = @()

foreach ($plugin in $manifest.userplugins) {
    $pluginDir = Join-Path $vencord "src\userplugins\$($plugin.name)"
    $installed = Test-Path $pluginDir
    $patched = "-"
    if ($plugin.patch -and $installed) {
        $patched = if (Test-AppliedPatch $pluginDir $plugin.patch) { "yes" } else { "no" }
    }

    $rows += [pscustomobject]@{
        Plugin    = $plugin.name
        Type      = "userplugin"
        Installed = $installed
        Patched   = $patched
        Built     = $installed -and ($renderer -match [regex]::Escape($plugin.name))
    }
}

foreach ($name in $manifest.builtin) {
    $installed = Test-Path (Join-Path $vencord "src\plugins\$name")
    $rows += [pscustomobject]@{
        Plugin    = $name
        Type      = "builtin"
        Installed = $installed
        Patched   = "-"
        Built     = $installed -and ($renderer -match [regex]::Escape($name))
    }
}

Write-Host "Vencord target: $($manifest.vencordVersion) ($vencord)"
$rows | Format-Table -AutoSize

$missing = @($rows | Where-Object { -not $_.Installed -or -not $_.Built -or $_.Patched -eq "no" })
if ($missing.Count -eq 0) {
    Write-Host "All listed plugins are installed, patched, and present in the build."
} else {
    Write-Host "Missing, unpatched, or not built:"
    $missing | ForEach-Object { Write-Host " - $($_.Plugin) ($($_.Type))" }
    Write-Host "Run .\tools\sync-plugins.ps1 -Build to repair."
}

foreach ($planned in $manifest.planned) {
    Write-Host "[planned] $($planned.name) - $($planned.description)"
}
