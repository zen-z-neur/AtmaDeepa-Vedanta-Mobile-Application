@echo off
title AtmaDeepa Scripture Studio
cd /d "%~dp0admin_portal"

echo ==============================================================
echo   Starting AtmaDeepa Scripture Studio (Local Desktop App)...
echo ==============================================================

:: Start local Studio server in background window if port 3456 is not already running
powershell -NoProfile -Command "$c = New-Object System.Net.Sockets.TcpClient; try { $c.Connect('127.0.0.1', 3456); $c.Close(); exit 0 } catch { exit 1 }"
if errorlevel 1 (
  powershell -NoProfile -Command "Start-Process -FilePath 'node' -ArgumentList 'studio/server.js' -WorkingDirectory '%~dp0admin_portal' -WindowStyle Minimized"
  powershell -NoProfile -Command "$i=0; while ($i -lt 30) { $c = New-Object System.Net.Sockets.TcpClient; try { $c.Connect('127.0.0.1', 3456); $c.Close(); break } catch {}; Start-Sleep -Milliseconds 250; $i++ }"
)

:: Launch in native Windows Desktop App mode (Edge or Chrome --app, fallback to default browser)
if exist "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" (
  start "" "%ProgramFiles(x86)%\Microsoft\Edge\Application\msedge.exe" --app=http://127.0.0.1:3456 --window-size=1440,900
) else if exist "%ProgramFiles%\Google\Chrome\Application\chrome.exe" (
  start "" "%ProgramFiles%\Google\Chrome\Application\chrome.exe" --app=http://127.0.0.1:3456 --window-size=1440,900
) else (
  start http://127.0.0.1:3456
)
