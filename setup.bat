@echo off
title Student Management System — Setup
echo.
echo =========================================================
echo   Student Management System — First-Time Setup
echo =========================================================
echo.
echo This script will:
echo   1. Connect to your MySQL server
echo   2. Create the student_mgmt database
echo   3. Load all tables, triggers, procedures, views, and data
echo   4. Configure the dashboard connection
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1"
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo Setup failed. See error above.
    pause
    exit /b 1
)
echo.
pause
