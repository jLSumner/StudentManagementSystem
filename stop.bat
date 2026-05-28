@echo off
echo Stopping SMS Dashboard on port 4500...
for /f "tokens=5" %%a in ('netstat -ano 2^>nul ^| findstr ":4500 " ^| findstr "LISTENING"') do (
    taskkill /PID %%a /F >nul 2>&1
    echo Stopped process %%a
)
echo Done.
