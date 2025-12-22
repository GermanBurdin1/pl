#!/usr/bin/env pwsh
# Script pour arrêter l'infrastructure Docker

Write-Host "🛑 Arrêt de l'infrastructure Docker..." -ForegroundColor Red
Write-Host "==========================================" -ForegroundColor Red

$dockerComposePath = Join-Path $PSScriptRoot "services/notifications-service/docker-compose.yml"

if (Test-Path $dockerComposePath) {
    Write-Host "📋 Utilisation du docker-compose de notifications-service" -ForegroundColor Green
    
    try {
        $composeCmd = Get-Command "docker-compose" -ErrorAction SilentlyContinue
        if ($composeCmd) {
            Write-Host "Arrêt avec docker-compose..." -ForegroundColor Yellow
            & docker-compose -f $dockerComposePath down
        } else {
            Write-Host "Arrêt avec docker compose..." -ForegroundColor Yellow
            & docker compose -f $dockerComposePath down
        }
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ Infrastructure Docker arrêtée avec succès" -ForegroundColor Green
        } else {
            Write-Host "❌ Erreur lors de l'arrêt de l'infrastructure Docker" -ForegroundColor Red
        }
    } catch {
        Write-Host "❌ Docker Compose non trouvé. Arrêt manuel..." -ForegroundColor Yellow
        
        # Arrêt manuel des conteneurs
        $containers = @("notifications-service_rabbitmq", "notifications-service_notifications-service")
        
        foreach ($container in $containers) {
            $isRunning = docker ps --filter "name=$container" --format "{{.Names}}"
            if ($isRunning -eq $container) {
                Write-Host "🔄 Arrêt du conteneur $container..." -ForegroundColor Yellow
                docker stop $container
                if ($LASTEXITCODE -eq 0) {
                    Write-Host "✅ Conteneur $container arrêté" -ForegroundColor Green
                } else {
                    Write-Host "❌ Erreur lors de l'arrêt du conteneur $container" -ForegroundColor Red
                }
            } else {
                Write-Host "ℹ️ Conteneur $container n'était pas en cours d'exécution" -ForegroundColor Gray
            }
        }
    }
} else {
    Write-Host "❌ Fichier docker-compose.yml non trouvé dans notifications-service" -ForegroundColor Red
}

Write-Host ""
Write-Host "Infrastructure Docker arrêtée!" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
Write-Host "Press any key to exit..." -ForegroundColor Gray
Read-Host
