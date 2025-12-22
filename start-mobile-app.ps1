# Script to start React Native mobile application
# Usage: .\start-mobile-app.ps1

Write-Host "Starting Lang App Mobile..." -ForegroundColor Green

# Check if we are in the correct directory
if (-not (Test-Path "mobile-app")) {
    Write-Host "mobile-app folder not found. Run script from lang_app root" -ForegroundColor Red
    exit 1
}

# Navigate to mobile app folder
Set-Location mobile-app

# Check if Node.js is installed
try {
    $nodeVersion = node --version
    Write-Host "Node.js version: $nodeVersion" -ForegroundColor Green
} catch {
    Write-Host "Node.js not installed. Install Node.js 18+" -ForegroundColor Red
    exit 1
}

# Check if Expo CLI is available
try {
    $expoVersion = npx expo --version
    Write-Host "Expo CLI version: $expoVersion" -ForegroundColor Green
} catch {
    Write-Host "Expo CLI not found. Will use npx..." -ForegroundColor Yellow
}

# Check if dependencies are installed
if (-not (Test-Path "node_modules")) {
    Write-Host "Installing dependencies..." -ForegroundColor Yellow
    npm install
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Error installing dependencies" -ForegroundColor Red
        exit 1
    }
}

# Get local IP address
$localIP = (Get-NetIPAddress -AddressFamily IPv4 -InterfaceAlias "Wi-Fi*" | Select-Object -First 1).IPAddress
if (-not $localIP) {
    $localIP = (Get-NetIPAddress -AddressFamily IPv4 -InterfaceAlias "Ethernet*" | Select-Object -First 1).IPAddress
}
Write-Host "Local IP address: $localIP" -ForegroundColor Cyan

# Check if API Gateway is running
Write-Host "Checking API Gateway availability..." -ForegroundColor Yellow

try {
    $response = Invoke-WebRequest -Uri "http://localhost:8080/health" -TimeoutSec 5 -ErrorAction Stop
    Write-Host "API Gateway is available" -ForegroundColor Green
} catch {
    Write-Host "API Gateway not available on port 8080" -ForegroundColor Yellow
    Write-Host "Make sure API Gateway is running:" -ForegroundColor Yellow
    Write-Host ".\start-all-services.ps1" -ForegroundColor Yellow
    Write-Host ""
}

Write-Host "IMPORTANT: Update API_CONFIG.BASE_URL in src/constants/api.ts" -ForegroundColor Red
Write-Host "Replace 192.168.1.100 with your IP: $localIP" -ForegroundColor Red
Write-Host ""

# Start Expo server with tunnel
Write-Host "Starting Expo server with tunnel..." -ForegroundColor Green
Write-Host "This will create a public URL accessible from anywhere" -ForegroundColor Yellow
Write-Host ""
Write-Host "Available commands:" -ForegroundColor Cyan
Write-Host "  - Press 'a' for Android" -ForegroundColor Cyan
Write-Host "  - Press 'i' for iOS" -ForegroundColor Cyan
Write-Host "  - Press 'w' for Web" -ForegroundColor Cyan
Write-Host "  - Press 'r' to reload" -ForegroundColor Cyan
Write-Host "  - Press 'm' to open menu" -ForegroundColor Cyan
Write-Host ""
Write-Host "Press Ctrl+C to stop" -ForegroundColor Yellow
Write-Host ""

# Start Expo with tunnel
npx expo start --tunnel

# Return to root directory
Set-Location ..