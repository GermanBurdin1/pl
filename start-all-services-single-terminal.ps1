#!/usr/bin/env pwsh
# Ouvre UN Windows Terminal avec un onglet par service (PS 5.1/7+)
# Fixe la racine sur le dossier du script et utilise -File pour éviter les soucis de quoting

# --- Racine du projet = dossier de CE script ---
if ($PSScriptRoot) {
  $ProjectRoot = $PSScriptRoot
} else {
  $ProjectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
}

# --- Résolution des exécutables ---
function Resolve-Exe { param([string[]]$Names)
  foreach ($n in $Names) { $c = Get-Command $n -ErrorAction SilentlyContinue; if ($c) { return $c.Source } }
  return $null
}
$wtExe = Resolve-Exe @('wt.exe'); if (-not $wtExe) { Write-Host "wt.exe introuvable." -ForegroundColor Red; exit 1 }
$psExe = Resolve-Exe @('pwsh','powershell'); if (-not $psExe) { Write-Host "PowerShell introuvable." -ForegroundColor Red; exit 1 }
$npmExe = Resolve-Exe @('npm.cmd','npm'); if (-not $npmExe) { $npmExe = 'npm' }  # on tentera via PATH

# --- Définition des services ---
$services = @(
  @{ Title="Frontend (Angular)"; Path="front-end";                       Cmd="& `"$npmExe`" start" }
  @{ Title="Auth Service";       Path="services/auth-service";           Cmd="& `"$npmExe`" start" }
  @{ Title="File Service";       Path="services/file-service";           Cmd="& `"$npmExe`" start" }
  @{ Title="Lesson Service";     Path="services/lesson-service";         Cmd="& `"$npmExe`" start" }
  @{ Title="Vocabulary Service"; Path="services/vocabulary-service";     Cmd="& `"$npmExe`" start" }
  @{ Title="Statistics Service"; Path="services/statistics-service";     Cmd="& `"$npmExe`" start" }
  @{ Title="Notifications";      Path="services/notifications-service";  Cmd="& `"$npmExe`" start" }
  @{ Title="Payment Service";    Path="services/payment-service";        Cmd="& `"$npmExe`" start" }
  @{ Title="Mindmap Service";    Path="services/mindmap-service";        Cmd="& `"$npmExe`" start" }
  @{ Title="API Gateway";        Path="services/api-gateway";            Cmd="& `"$npmExe`" start" }
)

# --- Scripts temporaires (un par onglet) ---
$tempDir = Join-Path $env:TEMP "wt-tabs-start"
New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

# Onglet de diagnostic (Here-String en quotes simples pour ne PAS étendre $... maintenant)
$envCheck = @'
Write-Host ("PS: " + $PSVersionTable.PSEdition + " " + $PSVersionTable.PSVersion)
Write-Host ("PWD: " + (Get-Location))
try { node -v } catch { Write-Warning "node introuvable dans PATH" }
try { npm -v } catch { Write-Warning "npm introuvable dans PATH" }
'@
$envCheckPath = Join-Path $tempDir "env-check.ps1"
$envCheck | Set-Content -Path $envCheckPath -Encoding UTF8

# Un .ps1 par service (Here-String en quotes doubles pour étendre $dir et $s.Cmd maintenant)
$tabSpecs = @("new-tab --title `"Env check`" `"$psExe`" -NoExit -File `"$envCheckPath`"")
foreach ($s in $services) {
  $dir = Join-Path $ProjectRoot $s.Path
$tabScript = @"
Set-Location -LiteralPath "$dir"
$($s.Cmd)
"@
  $tabPath = Join-Path $tempDir ("start-" + ($s.Title -replace '[^\w-]','_') + ".ps1")
  $tabScript | Set-Content -Path $tabPath -Encoding UTF8
  $tabSpecs += "new-tab -d `"$dir`" --title `"$($s.Title)`" `"$psExe`" -NoExit -File `"$tabPath`""
}

# Focus sur le premier onglet
$tabSpecs += "focus-tab -t 0"

# Cible fenêtre courante si déjà dans WT
$win = if ($env:WT_SESSION) { "-w 0" } else { "-w newWindow" }

# Lance Windows Terminal avec toutes les sous-commandes
Start-Process $wtExe -ArgumentList @($win, ($tabSpecs -join ' ; ')) | Out-Null

Write-Host "Lancement terminé. Racine projet: $ProjectRoot" -ForegroundColor Green
