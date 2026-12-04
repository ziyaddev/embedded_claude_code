# 1. Path configuration
$CurrentDir = Get-Location
$ProjectPath = $CurrentDir.Path
# Mounted at /work/<folder name>: Claude Code keeps sessions and memory per project
$SandboxProject = (Split-Path $ProjectPath -Leaf) -replace '[^A-Za-z0-9._-]', '_'
# Use the directory where the script is located for configuration
$ConfigDir = $PSScriptRoot
$ComposeFile = Join-Path $ConfigDir "docker-compose.yml"

# security check: ensure the compose file exists before proceeding
if (-not (Test-Path $ComposeFile)) {
    Write-Error "Erreur : Impossible de trouver le fichier docker-compose.yml dans $ConfigDir"
    exit
}

# 2. ESP32 Hardware Auto-Attach
Write-Host "ESP32 Checking..." -ForegroundColor Yellow

try {
    $usbRaw = usbipd list | Out-String
    $connectedSection = ($usbRaw -split "Persisted:")[0]

    $espLine = $connectedSection -split "`r`n" | Select-String "CP210|CH340|Silicon Labs|USB Serial" | Select-Object -First 1

    if ($espLine) {
        $busid = ($espLine.ToString().Trim() -split "\s+")[0]
        
        if ($espLine -like "*Not Shared*") {
            Write-Host "Device detected ($busid). Sharing Device..." -ForegroundColor Cyan
            usbipd bind --busid $busid
            wsl -e true
            usbipd attach --wsl --busid $busid
        }

        if ($espLine -like "*Shared*") {
            Write-Host "Device detected ($busid). Attaching to WSL..." -ForegroundColor Cyan
            wsl -e true
            usbipd attach --wsl --busid $busid
        }

        Write-Host "Success : ESP32 ready on bus $busid." -ForegroundColor Green
        $env:ESP_DEVICE = "/dev/ttyUSB0:/dev/ttyUSB0"
        Start-Sleep -Seconds 2 
    } else {
        Write-Host "INFO : No ESP32 detected. Software mode only." -ForegroundColor Gray
        $env:ESP_DEVICE = "/dev/null:/dev/null"
    }
} catch {
    Write-Host "Error while interacting with usbipd." -ForegroundColor Red
    $env:ESP_DEVICE = "/dev/null:/dev/null"
}

# 3. Session management (.claude-session)
$SessionFile = Join-Path $ProjectPath ".claude-session"
$FinalArgs = @()

if (Test-Path $SessionFile) {
    $SessionId = (Get-Content $SessionFile -Raw).Trim()    
    if (-not [string]::IsNullOrWhiteSpace($SessionId)) {
        Write-Host "Resuming session: $SessionId" -ForegroundColor Cyan
        $FinalArgs += "--resume"
        $FinalArgs += $SessionId
    }
}

# 4. Launch Environment
$FinalArgs += $args
$env:PROJECT_PATH = $ProjectPath
$env:SANDBOX_PROJECT = $SandboxProject

Write-Host "Starting Claude Code CLI... $ProjectPath -> /work/$SandboxProject" -ForegroundColor Cyan
docker compose -f $ComposeFile run --rm claude-dev $FinalArgs
