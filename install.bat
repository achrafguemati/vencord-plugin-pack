@echo off
setlocal EnableExtensions

if exist "%~dp0tools\install-pack.ps1" goto run

echo Downloading the plugin pack...
set "BOOTSTRAP=%TEMP%\vencord-plugin-pack-bootstrap"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $dir=Join-Path $env:TEMP 'vencord-plugin-pack-bootstrap'; if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }; New-Item -ItemType Directory -Path $dir | Out-Null; $zip=Join-Path $env:TEMP 'vencord-plugin-pack.zip'; Invoke-WebRequest 'https://github.com/achrafguemati/vencord-plugin-pack/archive/HEAD.zip' -OutFile $zip; Expand-Archive $zip -DestinationPath $dir -Force"
if errorlevel 1 (
    echo.
    echo Download failed. Check your internet connection and try again.
    pause
    exit /b 1
)
for /d %%D in ("%BOOTSTRAP%\*") do (
    call "%%~fD\install.bat" %*
    if errorlevel 1 exit /b 1
    exit /b 0
)
echo.
echo Could not find the downloaded files.
pause
exit /b 1

:run
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\install-pack.ps1" %*
if errorlevel 1 (
    echo.
    echo Install failed. Read the message above.
    pause
    exit /b 1
)
echo.
echo Done. Discord has been rebuilt and started.
pause
