@echo off
title SMS Dashboard — Port 4500
setlocal

set PHP=%~dp0php\php.exe
set DASH=%~dp0dashboard

REM Fall back to system PHP if bundled copy is missing
if not exist "%PHP%" (
    where php >nul 2>&1
    if %ERRORLEVEL% EQU 0 (
        set PHP=php
    ) else (
        echo ERROR: PHP not found.
        echo Run setup.bat first, or install PHP and add it to your PATH.
        pause
        exit /b 1
    )
)

REM Kill any previous instance on port 4500
for /f "tokens=5" %%a in ('netstat -ano 2^>nul ^| findstr ":4500 " ^| findstr "LISTENING"') do (
    taskkill /PID %%a /F >nul 2>&1
)

echo.
echo  Starting Student Management System...
echo  Dashboard: http://localhost:4500
echo  Press Ctrl+C to stop.
echo.

REM Open browser after a short delay (runs in background)
start "" /b cmd /c "timeout /t 2 /nobreak >nul && start http://localhost:4500"

REM Start PHP server (foreground — close this window to stop)
"%PHP%" -S 0.0.0.0:4500 -t "%DASH%"
