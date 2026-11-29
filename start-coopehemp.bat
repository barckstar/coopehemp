@echo off
setlocal enabledelayedexpansion
title CoopeHemp - Arranque demo
chcp 65001 >nul

REM ============================================================
REM  CoopeHemp - arranque de un clic para demos
REM  Docker (infra) -> Medusa en el host -> tunel ngrok
REM  Requisito unico: correr una vez el add-authtoken de ngrok.
REM ============================================================

set "BACKEND=D:\coopehemp\backend"
set "NGROK=C:\Users\barck\AppData\Local\Microsoft\WinGet\Packages\Ngrok.Ngrok_Microsoft.Winget.Source_8wekyb3d8bbwe\ngrok.exe"
set "NGROK_DOMAIN=thermomotive-measly-jaydon.ngrok-free.dev"
set "DOCKER_DESKTOP=C:\Program Files\Docker\Docker\Docker Desktop.exe"

echo ============================================
echo   CoopeHemp - arranque para demo
echo ============================================

REM --- 1) Docker Desktop ---
echo [1/5] Verificando Docker...
docker info >nul 2>&1
if errorlevel 1 (
  echo   Docker no responde. Abriendo Docker Desktop...
  start "" "%DOCKER_DESKTOP%"
  echo   Esperando el engine ^(puede tardar 1-2 min^)...
  :waitdocker
  timeout /t 5 /nobreak >nul
  docker info >nul 2>&1
  if errorlevel 1 goto waitdocker
)
echo   Docker OK.

REM --- 2) Infra (postgres / redis / mailpit) ---
echo [2/5] Levantando infra (postgres/redis/mailpit)...
cd /d "%BACKEND%"
docker compose up -d

REM --- 3) Esperar a PostgreSQL ---
echo [3/5] Esperando a PostgreSQL...
:waitpg
timeout /t 3 /nobreak >nul
docker compose exec -T postgres pg_isready -U medusa -d coopehemp >nul 2>&1
if errorlevel 1 goto waitpg
echo   PostgreSQL listo.

REM --- 4) Medusa en el HOST (ventana aparte) ---
echo [4/5] Arrancando Medusa en el host (ventana "Medusa")...
start "Medusa" cmd /k "cd /d %BACKEND% && npm run dev"

echo   Esperando la API en :9000 (puede tardar ~1 min)...
:waitapi
timeout /t 5 /nobreak >nul
curl -s http://localhost:9000/health >nul 2>&1
if errorlevel 1 goto waitapi
echo   Medusa API lista.

REM --- 5) Tunel ngrok (ventana aparte) ---
echo [5/5] Abriendo el tunel ngrok (ventana "ngrok")...
start "ngrok" cmd /k ""%NGROK%" http --url=https://%NGROK_DOMAIN% 9000"

echo.
echo ============================================
echo   LISTO PARA LA DEMO
echo   Backend local : http://localhost:9000
echo   Admin         : http://localhost:9000/app
echo   Tunel publico : https://%NGROK_DOMAIN%
echo   Mailpit       : http://localhost:8025
echo ============================================
echo Podes cerrar ESTA ventana. Medusa y ngrok siguen en sus ventanas.
echo Para apagar todo: cerra esas ventanas y corre "docker compose down" en backend.
pause
