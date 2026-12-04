# Start/stop the SSH server of the sandbox, for Claude Code Desktop (SSH environment).
# Usage:
#   .\claude-ssh.ps1 [up] [-ProjectsRoot <dir>] [-Key <file.pub>] [-Port 2222]
#   .\claude-ssh.ps1 down | status
# All projects of ProjectsRoot are mounted at /work/<folder name> (same paths as claude-here.ps1).
param(
    [ValidateSet("up", "down", "status")]
    [string]$Action = "up",
    [string]$ProjectsRoot = (Join-Path $PSScriptRoot "Projects"),
    [string]$Key,
    [int]$Port = 2222
)

$ComposeFile = Join-Path $PSScriptRoot "docker-compose.yml"
if (-not (Test-Path $ComposeFile)) { Write-Error "docker-compose.yml introuvable dans $PSScriptRoot"; exit 1 }

if ($Action -eq "down") {
    $env:PROJECT_PATH = $env:TEMP   # compose reads the whole file, claude-dev included
    docker compose -f $ComposeFile rm -sf claude-ssh; exit $LASTEXITCODE
}
if ($Action -eq "status") { docker ps --filter "name=claude-esp32-ssh" --format "{{.Names}}  {{.Status}}  {{.Ports}}"; exit 0 }

# 1. Public key allowed to log in
if (-not $Key) {
    $Key = @("id_ed25519.pub", "id_ecdsa.pub", "id_rsa.pub") |
        ForEach-Object { Join-Path $HOME ".ssh\$_" } | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $Key -or -not (Test-Path $Key)) {
    Write-Error "Aucune cle publique trouvee. Creez-en une (ssh-keygen -t ed25519) ou passez -Key <fichier.pub>."
    exit 1
}
$PrivateKey = $Key -replace '\.pub$', ''
if (-not (Test-Path $ProjectsRoot)) { Write-Error "Dossier des projets introuvable : $ProjectsRoot"; exit 1 }
$ProjectsRoot = (Resolve-Path $ProjectsRoot).Path

# 2. ESP32 (same usbipd logic as claude-here.ps1); the device is fixed when the container starts
$env:ESP_DEVICE = "/dev/null:/dev/null"
try {
    $connected = ((usbipd list | Out-String) -split "Persisted:")[0]
    $espLine = $connected -split "`r`n" | Select-String "CP210|CH340|Silicon Labs|USB Serial" | Select-Object -First 1
    if ($espLine) {
        $busid = ($espLine.ToString().Trim() -split "\s+")[0]
        if ($espLine -like "*Not Shared*") { usbipd bind --busid $busid }
        wsl -e true
        usbipd attach --wsl --busid $busid
        $env:ESP_DEVICE = "/dev/ttyUSB0:/dev/ttyUSB0"
        Write-Host "ESP32 attache (bus $busid)." -ForegroundColor Green
        Start-Sleep -Seconds 2
    } else {
        Write-Host "Pas d'ESP32 detecte : relancez ce script apres l'avoir branche." -ForegroundColor Gray
    }
} catch { Write-Host "usbipd indisponible : pas de port serie." -ForegroundColor Gray }

# 3. Start the service (claude-dev variables must exist because compose reads the whole file)
$EnvFile = Join-Path $PSScriptRoot ".env"
if (-not (Test-Path $EnvFile)) { New-Item -ItemType File $EnvFile | Out-Null }
$env:PROJECT_PATH = $ProjectsRoot
$env:PROJECTS_ROOT = $ProjectsRoot
$env:SSH_PUBKEY = (Resolve-Path $Key).Path
$env:SSH_PORT = "$Port"

docker compose -f $ComposeFile up -d --build --force-recreate claude-ssh
if ($LASTEXITCODE -ne 0) { Write-Error "Echec du demarrage."; exit 1 }
Start-Sleep -Seconds 2
cmd /c "docker logs --tail 3 claude-esp32-ssh 2>&1"

Write-Host ""
Write-Host "Claude Code Desktop > New environment > SSH :" -ForegroundColor Cyan
Write-Host "  SSH host        : espdev@127.0.0.1"
Write-Host "  SSH port        : $Port"
Write-Host "  SSH key         : $PrivateKey"
Write-Host "  Worktree folder : /work/<projet>   (ex. /work/home_mesh)"
Write-Host "Verifiez que l'empreinte affichee a la premiere connexion est celle ci-dessus." -ForegroundColor Gray
Write-Host "Arret : .\claude-ssh.ps1 down" -ForegroundColor Gray
