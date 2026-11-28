@echo off
title AtmaDeepa Scripture Studio
cd /d "%~dp0admin_portal"

echo ==============================================================
echo   Starting AtmaDeepa Scripture Studio (Local Desktop App)...
echo ==============================================================

:: Start local Studio server in background window if port 3456 is not already running
powershell -NoProfile -Command "if (-not (Test-NetConnection -ComputerName 127.0.0.1 -Port 3456 -InformationLevel Quiet)) { Start-Process -FilePath 'node' -ArgumentList 'studio/server.js' -WorkingDirectory '%~dp0admin_portal' -WindowStyle Minimized }"

:: Wait up to 8 seconds for server to be ready
powershell -NoProfile -Command "$i=0; while ($i -lt 16) { if (Test-NetConnection -ComputerName 127.0.0.1 -Port 3456 -InformationLevel Quiet) { break }; Start-Sleep -Milliseconds 500; $i++ }"

:: Launch in native Windows Desktop App mode (Edge or Chrome --app, fallback to default browser)
if exist "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" (
  start "" "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" --app=http://127.0.0.1:3456 --window-size=1440,900
) else if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" (
  start "" "%ProgramFiles%\Google\Chrome\Application\chrome.exe" --app=http://127.0.0.1:3456 --window-size=1440,900
) else (
  start http://127.0.0.1:3456
)
