@echo off
title SMS Dashboard - Port 4500
echo Starting Student Management System dashboard on http://localhost:4500
echo Press Ctrl+C to stop.
echo.
"C:\Users\Administrator\AppData\Local\Microsoft\WinGet\Packages\PHP.PHP.8.3_Microsoft.Winget.Source_8wekyb3d8bbwe\php.exe" -S 0.0.0.0:4500 -t "C:\Users\Administrator\Desktop\Student Management System\dashboard"
pause
