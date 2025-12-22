#!/usr/bin/env pwsh

# Script for stopping all project services and Docker containers

Write-Host "Stopping all services..." -ForegroundColor Red
Write-Host "==========================================" -ForegroundColor Red

# Function to stop Docker container
function Stop-DockerContainer {
    param(
        [string]$ContainerName
    )
    
    Write-Host "🐳 Stopping Docker container: $ContainerName" -ForegroundColor Cyan
    
    # Check if container exists and is running
    $isRunning = docker ps --filter "name=$ContainerName" --format "{{.Names}}"
    
    if ($isRunning -eq $ContainerName) {
        Write-Host "🔄 Stopping container $ContainerName..." -ForegroundColor Yellow
        docker stop $ContainerName
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ Container $ContainerName stopped successfully" -ForegroundColor Green
        } else {
            Write-Host "❌ Failed to stop container $ContainerName" -ForegroundColor Red
        }
    } else {
        Write-Host "ℹ️ Container $ContainerName is not running" -ForegroundColor Gray
    }
}

# Stop infrastructure services
Write-Host "Stopping infrastructure services..." -ForegroundColor Yellow

# Try docker-compose first
try {
    docker-compose --version | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Using docker-compose to stop services..." -ForegroundColor Green
        docker-compose -f docker-compose.infrastructure.yml down
    } else {
        throw "docker-compose not found"
    }
} catch {
    Write-Host "docker-compose not found, trying docker compose..." -ForegroundColor Yellow
    try {
        docker compose version | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "Using docker compose to stop services..." -ForegroundColor Green
            docker compose -f docker-compose.infrastructure.yml down
        } else {
            throw "docker compose not found"
        }
    } catch {
        Write-Host "Falling back to manual Docker commands..." -ForegroundColor Yellow
        Stop-DockerContainer -ContainerName "lang_app_rabbitmq"
    }
}

Write-Host ""
Write-Host "All services stopped!" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
Write-Host "Note: Microservices running in terminals need to be stopped manually" -ForegroundColor Yellow
Write-Host "Close the terminal windows or press Ctrl+C in each terminal" -ForegroundColor Yellow
Write-Host ""
Write-Host "Press any key to exit..." -ForegroundColor Gray
Read-Host