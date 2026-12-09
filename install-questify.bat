@echo off
setlocal EnableExtensions

if exist "%~dp0install-questify.ps1" goto run

echo Downloading the Questify installer...
set "BOOTSTRAP=%TEMP%\vencord-questify-bootstrap"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $dir=Join-Path $env:TEMP 'vencord-questify-bootstrap'; if (Test-Path $dir) { Remove-Item $dir -Recurse -Force }; New-Item -ItemType Directory -Path $dir | Out-Null; $zip=Join-Path $env:TEMP 'vencord-questify.zip'; Invoke-WebRequest 'https://github.com/achrafguemati/vencord-plugin-pack/archive/HEAD.zip' -OutFile $zip; Expand-Archive $zip -DestinationPath $dir -Force"
if errorlevel 1 (
    echo.
    echo Download failed. Check your internet connection and try again.
    pause
    exit /b 1
)
for /d %%D in ("%BOOTSTRAP%\*") do (
    call "%%~fD\install-questify.bat" %*
    if errorlevel 1 exit /b 1
    exit /b 0
)
echo.
echo Could not find the downloaded files.
pause
exit /b 1

:run
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-questify.ps1" %*
if errorlevel 1 (
    echo.
    echo Questify install failed. Read the message above.
    pause
    exit /b 1
)
echo.
echo Done. Discord has been rebuilt and started.
pause
