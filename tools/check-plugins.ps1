$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$manifest = Get-Content (Join-Path $root "plugins.json") -Raw | ConvertFrom-Json
$vencord = Join-Path $root $manifest.vencordDir
$rendererPath = Join-Path $vencord "dist\renderer.js"
$renderer = if (Test-Path $rendererPath) { Get-Content $rendererPath -Raw } else { "" }

$rows = @()

foreach ($plugin in $manifest.userplugins) {
    $installed = Test-Path (Join-Path $vencord "src\userplugins\$($plugin.name)")
    $rows += [pscustomobject]@{
        Plugin    = $plugin.name
        Type      = "userplugin"
        Installed = $installed
        Built     = $installed -and ($renderer -match [regex]::Escape($plugin.name))
    }
}

foreach ($name in $manifest.builtin) {
    $installed = Test-Path (Join-Path $vencord "src\plugins\$name")
    $rows += [pscustomobject]@{
        Plugin    = $name
        Type      = "builtin"
        Installed = $installed
        Built     = $installed -and ($renderer -match [regex]::Escape($name))
    }
}

$rows | Format-Table -AutoSize

$missing = @($rows | Where-Object { -not $_.Installed -or -not $_.Built })
if ($missing.Count -eq 0) {
    Write-Host "All listed plugins are installed and present in the build."
} else {
    Write-Host "Missing or not built:"
    $missing | ForEach-Object { Write-Host " - $($_.Plugin) ($($_.Type))" }
    Write-Host "Run .\tools\sync-plugins.ps1 -Build to install missing userplugins."
}

foreach ($planned in $manifest.planned) {
    Write-Host "[planned] $($planned.name) - $($planned.description)"
}
