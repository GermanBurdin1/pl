#!/usr/bin/env pwsh

# Script for starting all project services
# Each service runs in a separate terminal

Write-Host "Starting all services..." -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green

# Get current project directory
$ProjectRoot = Get-Location

# Function to start service in new terminal
function Start-ServiceInNewTerminal {
    param(
        [string]$ServiceName,
        [string]$ServicePath,
        [string]$Command,
        [string]$Icon = "[*]"
    )
    
    Write-Host "$Icon Starting $ServiceName..." -ForegroundColor Cyan
    
    # Create command to execute in new terminal
    $FullCommand = "cd '$ProjectRoot\$ServicePath'; $Command; Write-Host 'Press any key to close...'; Read-Host"
    
    # Start new PowerShell terminal
    Start-Process powershell -ArgumentList "-NoExit", "-Command", $FullCommand -WindowStyle Normal
    
    # Small delay between starts
    Start-Sleep -Milliseconds 500
}

Write-Host "Dependencies check..." -ForegroundColor Yellow
Write-Host "Make sure all dependencies are installed:" -ForegroundColor Yellow
Write-Host "- Frontend: cd front-end && npm install" -ForegroundColor Gray
Write-Host "- Each microservice: cd services/[service-name] && npm install" -ForegroundColor Gray
Write-Host ""

# Function to check and start Docker containers
function Start-DockerContainer {
    param(
        [string]$ContainerName,
        [string]$ImageName,
        [string]$Ports = "",
        [string]$Environment = ""
    )
    
    Write-Host "🐳 Checking Docker container: $ContainerName" -ForegroundColor Cyan
    
    # Check if container exists
    $containerExists = docker ps -a --filter "name=$ContainerName" --format "{{.Names}}"
    
    if ($containerExists -eq $ContainerName) {
        # Container exists, check if it's running
        $isRunning = docker ps --filter "name=$ContainerName" --format "{{.Names}}"
        
        if ($isRunning -eq $ContainerName) {
            Write-Host "✅ Container $ContainerName is already running" -ForegroundColor Green
        } else {
            Write-Host "🔄 Starting existing container $ContainerName..." -ForegroundColor Yellow
            docker start $ContainerName
            if ($LASTEXITCODE -eq 0) {
                Write-Host "✅ Container $ContainerName started successfully" -ForegroundColor Green
            } else {
                Write-Host "❌ Failed to start container $ContainerName" -ForegroundColor Red
            }
        }
    } else {
        # Container doesn't exist, create it
        Write-Host "🆕 Creating new container $ContainerName..." -ForegroundColor Yellow
        
        $dockerCommand = "docker run -d --name $ContainerName"
        if ($Ports) {
            $dockerCommand += " -p $Ports"
        }
        if ($Environment) {
            $dockerCommand += " -e $Environment"
        }
        $dockerCommand += " $ImageName"
        
        Invoke-Expression $dockerCommand
        
        if ($LASTEXITCODE -eq 0) {
            Write-Host "✅ Container $ContainerName created and started successfully" -ForegroundColor Green
        } else {
            Write-Host "❌ Failed to create container $ContainerName" -ForegroundColor Red
        }
    }
}

# Start RabbitMQ container
Write-Host "Starting infrastructure services..." -ForegroundColor Yellow
Start-DockerContainer -ContainerName "lang_app_rabbitmq" -ImageName "rabbitmq:3-management" -Ports "5672:5672,15672:15672" -Environment "RABBITMQ_DEFAULT_USER=admin,RABBITMQ_DEFAULT_PASS=admin"

# Wait a bit for RabbitMQ to start
Write-Host "⏳ Waiting for RabbitMQ to initialize..." -ForegroundColor Yellow
Start-Sleep -Seconds 5

Write-Host ""

# Start Frontend (Angular)
Start-ServiceInNewTerminal -ServiceName "Frontend (Angular)" -ServicePath "front-end" -Command "npm start" -Icon "[WEB]"

# Start microservices
$microservices = @(
    @{Name="Auth Service"; Path="services/auth-service"},
    @{Name="File Service"; Path="services/file-service"},
    @{Name="Lesson Service"; Path="services/lesson-service"},
    @{Name="Vocabulary Service"; Path="services/vocabulary-service"},
    @{Name="Statistics Service"; Path="services/statistics-service"},
    @{Name="Notifications Service"; Path="services/notifications-service"},
    @{Name="Payment Service"; Path="services/payment-service"},
    @{Name="Mindmap Service"; Path="services/mindmap-service"},
    @{Name="Api Gateway"; Path="services/api-gateway"}
)

foreach ($service in $microservices) {
    Start-ServiceInNewTerminal -ServiceName $service.Name -ServicePath $service.Path -Command "npm start" -Icon "[SRV]"
}

Write-Host ""
Write-Host "All services started!" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
Write-Host "Multiple terminals will open:" -ForegroundColor White
Write-Host "[WEB] Frontend (Angular) - usually on http://localhost:4200" -ForegroundColor White
Write-Host "[SRV] Microservices - on their respective ports" -ForegroundColor White
Write-Host ""
Write-Host "To stop all services close respective terminals" -ForegroundColor Yellow
Write-Host "or press Ctrl+C in each terminal" -ForegroundColor Yellow
Write-Host ""
Write-Host "Press any key to exit..." -ForegroundColor Gray
Read-Host 