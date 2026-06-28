@echo off
setlocal EnableExtensions
set "SCRIPT_DIR=%~dp0"
title Turn Off Monitor Until Enter
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%TurnOffMonitorUntilEnter.ps1" %*
set "EXIT_CODE=%ERRORLEVEL%"
if not "%EXIT_CODE%"=="0" (
    echo.
    echo The monitor tool stopped because of an error.
    pause
)
endlocal & exit /b %EXIT_CODE%
