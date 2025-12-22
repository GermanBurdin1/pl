#!/usr/bin/env pwsh
# Start one Windows Terminal window with one tab per service (PS 5.1/7+).
# No ampersand inside hash literals; per-tab scripts call npm safely.

# --- Prefer pwsh (PS7) when available for consistent UTF-8 ---
$IsCore = $PSVersionTable.PSEdition -eq 'Core'
if (-not $IsCore) {
    $pwshCmd = Get-Command pwsh -ErrorAction SilentlyContinue
    if ($pwshCmd) {
        & $pwshCmd.Source -File $PSCommandPath
        exit $LASTEXITCODE
    }
}
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# --- Project root = folder of this script ---
if ($PSScriptRoot) {
    $ProjectRoot = $PSScriptRoot
}
else {
    $ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}

# --- Resolve executables ---
function Resolve-Exe {
    param([string[]]$Names)
    foreach ($n in $Names) {
        $c = Get-Command $n -ErrorAction SilentlyContinue
        if ($c) { return $c.Source }
    }
    return $null
}
$wtExe = Resolve-Exe @('wt.exe'); if (-not $wtExe) { Write-Host "wt.exe not found."; exit 1 }
$psExe = Resolve-Exe @('pwsh', 'powershell'); if (-not $psExe) { Write-Host "PowerShell not found."; exit 1 }
$npmExe = Resolve-Exe @('npm.cmd', 'npm'); if (-not $npmExe) { $npmExe = 'npm' }

$WslDistro = 'Ubuntu'   # поменяй, если у тебя другое имя дистрибутива

function Invoke-Docker {
    param(
        [Parameter(Mandatory = $true)]
        [string[]] $Args  # массив аргументов, а не одна строка
    )

    $dockerExeWin = Resolve-Exe @('docker')
    if ($dockerExeWin) {
        # Есть docker в Windows PATH
        & $dockerExeWin @Args
        return $LASTEXITCODE
    }
    else {
        # Вызываем docker из WSL
        $cmd = 'docker ' + ($Args -join ' ')
        & wsl -d $WslDistro -u root -- sh -lc $cmd
        return $LASTEXITCODE
    }
}

function Start-WslDocker {

    & wsl -d $WslDistro -u root -- sh -lc "systemctl start docker" | Out-Null

    $deadline = (Get-Date).AddSeconds(20)
    do {
        & wsl -d $WslDistro -u root -- sh -lc "docker info >/dev/null 2>&1"
        if ($LASTEXITCODE -eq 0) { return $true }
        Start-Sleep -Milliseconds 800
    } while ((Get-Date) -lt $deadline)

    Write-Host "Docker in WSL is not ready after timeout." -ForegroundColor Yellow
    return $false
}
# --- Docker infra (RabbitMQ) ---
function Start-DockerInfrastructure {
    $dockerComposePath = Join-Path $ProjectRoot "services/notifications-service/docker-compose.yml"

    # 1) Убедимся, что docker доступен (Windows CLI или WSL)
    $hasDockerWin = [bool](Resolve-Exe @('docker'))
    if (-not $hasDockerWin) {
        # Пытаемся поднять docker в WSL
        if (-not (Start-WslDocker)) {
            Write-Host "Docker not available. Skipping infra startup." -ForegroundColor Yellow
            return
        }
    }

    # 2) Сначала пробуем compose
    if (Test-Path $dockerComposePath) {
        $composeExe = Resolve-Exe @('docker-compose') # старый CLI в Windows
        if ($composeExe) {
            & $composeExe -f $dockerComposePath up -d
        }
        else {
            # docker compose (новый синтаксис) — через Windows или WSL
            $rc = Invoke-Docker @('compose','-f',"$dockerComposePath",'up','-d')
            if ($rc -ne 0) {
                Write-Host "docker compose up failed (exit $rc)." -ForegroundColor Yellow
            }
        }
    }
    else {
        Write-Host "docker-compose.yml not found in notifications-service" -ForegroundColor Yellow
    }

    # 3) Фолбэк: гарантируем, что есть контейнер RabbitMQ
    #    (если compose не поднял — создадим/стартанем вручную)
    $names = (& {
        $dockerWin = Resolve-Exe @('docker')
        if ($dockerWin) {
            & $dockerWin ps -a --format '{{.Names}}'
        } else {
            & wsl -d $WslDistro -u root -- sh -lc "docker ps -a --format '{{.Names}}'"
        }
    }) -join "`n"
    if ($names -notmatch 'notifications-service_rabbitmq') {
        Invoke-Docker @('run','-d','--name','notifications-service_rabbitmq',
                '-p','5672:5672','-p','15672:15672',
                '-e','RABBITMQ_DEFAULT_USER=guest','-e','RABBITMQ_DEFAULT_PASS=guest',
                'rabbitmq:3-management') | Out-Null
    }
    else {
        Invoke-Docker @('start','notifications-service_rabbitmq') | Out-Null
    }

    # 4) Ждём доступности порта 5672 (до 20 сек)
    $deadline = (Get-Date).AddSeconds(20)
    do {
        $ok = Test-NetConnection -ComputerName localhost -Port 5672 -InformationLevel Quiet
        if ($ok) { break }
        Start-Sleep -Milliseconds 800
    } while ((Get-Date) -lt $deadline)

    Write-Host "RabbitMQ UI: http://localhost:15672 (guest/guest)"
}

# <-- end Start-DockerInfrastructure

# --- Start infra ---
Start-DockerInfrastructure

# --- Services list (no Cmd field here) ---
$services = @(
    @{ Title = "Frontend (Angular)"; Path = "front-end" }
    @{ Title = "Auth Service"; Path = "services/auth-service" }
    @{ Title = "File Service"; Path = "services/file-service" }
    @{ Title = "Lesson Service"; Path = "services/lesson-service" }
    @{ Title = "Vocabulary Service"; Path = "services/vocabulary-service" }
    @{ Title = "Statistics Service"; Path = "services/statistics-service" }
    @{ Title = "Notifications"; Path = "services/notifications-service" }
    @{ Title = "Payment Service"; Path = "services/payment-service" }
    @{ Title = "Mindmap Service"; Path = "services/mindmap-service" }
    @{ Title = "API Gateway"; Path = "services/api-gateway" }
    @{ Title = "Ubuntu WSL"; Path = "" }
)

# --- Temp scripts (one per tab) ---
$tempDir = Join-Path $env:TEMP "wt-tabs-start"
New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

# Env check tab: write content directly, no unused var
$envCheckPath = Join-Path $tempDir "env-check.ps1"
@'
Write-Host ("PS: " + $PSVersionTable.PSEdition + " " + $PSVersionTable.PSVersion)
Write-Host ("PWD: " + (Get-Location))
try { node -v } catch { Write-Warning "node not in PATH" }
try { npm -v } catch { Write-Warning "npm not in PATH" }
'@ | Set-Content -Path $envCheckPath -Encoding UTF8

# One .ps1 per service; here-strings closed at column 0 (no spaces)
$tabSpecs = @("new-tab --title `"Env check`" `"$psExe`" -NoExit -File `"$envCheckPath`"")
foreach ($s in $services) {
    if ($s.Title -eq "Ubuntu WSL") {
        # Special for Ubuntu WSL - no script, direct command
        $tabSpecs += "new-tab --title `"$($s.Title)`" wsl"
    } else {
        $dir = Join-Path $ProjectRoot $s.Path
        $tabScript = @"
Set-Location -LiteralPath "$dir"
& "$npmExe" start
"@
        $tabPath = Join-Path $tempDir ("start-" + ($s.Title -replace '[^\w-]', '_') + ".ps1")
        $tabScript | Set-Content -Path $tabPath -Encoding UTF8
        $tabSpecs += "new-tab -d `"$dir`" --title `"$($s.Title)`" `"$psExe`" -NoExit -File `"$tabPath`""
    }
}

# Focus first tab
$tabSpecs += "focus-tab -t 0"

# Use current window if already inside WT
$win = if ($env:WT_SESSION) { "-w 0" } else { "-w newWindow" }

# Launch Windows Terminal with all subcommands
Start-Process $wtExe -ArgumentList @($win, ($tabSpecs -join ' ; ')) | Out-Null

Write-Host "Done. Project root: $ProjectRoot"
Write-Host ""
Write-Host "Docker infrastructure:"
Write-Host "  RabbitMQ Management UI: http://localhost:15672"
Write-Host "  User: guest, Password: guest"
Write-Host ""
Write-Host "To stop the infrastructure:"
Write-Host "  docker-compose -f services/notifications-service/docker-compose.yml down"
