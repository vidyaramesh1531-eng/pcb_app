@echo off
REM START_SERVER.bat - Easy launcher for the PCB Calculator web server
REM This script builds and serves the Flutter web app on the network

echo.
echo ========================================
echo PCB Calculator - Network Server Launcher
echo ========================================
echo.

REM Check if Flutter is installed
where flutter >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Flutter not found in PATH
    echo Please install Flutter: https://docs.flutter.dev/get-started/install
    echo.
    pause
    exit /b 1
)

REM Check if Python is installed
where python >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Python not found in PATH
    echo Please install Python 3: https://www.python.org/downloads/
    echo.
    pause
    exit /b 1
)

echo Building Flutter web application...
echo.
call flutter build web --release

if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Flutter build failed!
    echo.
    pause
    exit /b 1
)

echo.
echo ========================================
echo Server Starting...
echo ========================================
echo.

REM Get the local IP address
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /R "IPv4 Address"') do (
    set "IP=%%a"
    goto :got_ip
)

:got_ip
set "IP=%IP:~1%"

echo.
echo ACCESS YOUR APP AT:
echo ==================
echo Local:        http://localhost:8001
echo Network:      http://%IP%:8001
echo.
echo Share this URL with other network users!
echo Press Ctrl+C to stop the server.
echo.

python -m http.server 8001 --bind 0.0.0.0 -d build/web
