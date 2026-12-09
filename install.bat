@echo off
setlocal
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
