@echo off
cd /d "%~dp0"
docker info >nul 2>&1
if errorlevel 1 (
 echo Install or start Docker Desktop for the full app. Opening the separate offline demo.
 start "" "Offline.html"
 pause
 exit /b 1
)
if not exist .env powershell -NoProfile -Command "(Get-Content .env.example) -replace '^PGPASSWORD=$', ('PGPASSWORD=' + [guid]::NewGuid().ToString('N')) | Set-Content -Encoding ascii .env"
docker compose up --build -d
if errorlevel 1 goto failed
powershell -NoProfile -Command "for($i=0;$i -lt 60;$i++){try{if((Invoke-WebRequest -UseBasicParsing http://localhost:8082/ -TimeoutSec 2).StatusCode -eq 200){exit 0}}catch{}; Start-Sleep 2}; exit 1"
if errorlevel 1 goto failed
start "" "http://localhost:8082/"
echo To enable Gemini, add GEMINI_API_KEY to .env locally and run this file again.
pause
exit /b 0
:failed
docker compose logs --tail 25 app
echo Check Docker Desktop and .env. See README.md for help.
pause
