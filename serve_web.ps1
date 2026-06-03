# serve_web.ps1 - Build and serve the Flutter web build on LAN
# Usage: Run this from the project root in PowerShell

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  Write-Host "Flutter not found in PATH. Please install Flutter and add to PATH: https://docs.flutter.dev/get-started/install" -ForegroundColor Yellow
  exit 1
}

# Build web
Write-Host "Building Flutter web..." -ForegroundColor Cyan
flutter build web

if ($LASTEXITCODE -ne 0) {
  Write-Host "flutter build web failed with exit code $LASTEXITCODE" -ForegroundColor Red
  exit $LASTEXITCODE
}

# Serve using Python's http.server
if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
  Write-Host "Python not found in PATH. Please install Python 3 to serve the build (or use any other static server)." -ForegroundColor Yellow
  exit 1
}

Write-Host "Serving build/web on port 8001 (bind 0.0.0.0)..." -ForegroundColor Green
python -m http.server 8001 --bind 0.0.0.0 -d build/web
