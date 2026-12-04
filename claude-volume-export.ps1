# Export the whole espdev_home Docker volume (Claude Code + its config, credentials, sessions,
# plugins, and the PlatformIO toolchains) to a portable archive, to resume exactly the same
# environment on another machine (Linux x86_64) with claude-volume-import.sh.
#
# Usage:
#   .\claude-volume-export.ps1 [-OutDir <dir>]
#
# WARNING: the archive contains your Claude credentials (OAuth token) and every session.
# Move it over a private channel and delete it afterwards.
param(
    [string]$OutDir = (Get-Location).Path,
    # Folder holding the docker-compose.yml that created the volume (its name sets the volume prefix)
    [string]$ConfigDir = $PSScriptRoot
)

$ComposeFile = Join-Path $ConfigDir "docker-compose.yml"
if (-not (Test-Path $ComposeFile)) {
    Write-Error "docker-compose.yml introuvable dans $ConfigDir"
    exit 1
}

# A running sandbox would keep writing into the volume while it is archived.
$Project = (Split-Path $ConfigDir -Leaf).ToLower()
$running = docker ps --filter "label=com.docker.compose.project=$Project" --format "{{.Names}}"
if ($running) {
    Write-Error "Un conteneur du bac a sable tourne encore ($running). Quittez Claude Code puis relancez."
    exit 1
}

$OutDir = (New-Item -ItemType Directory -Force $OutDir).FullName
$Archive = "claude-volume-$(Get-Date -Format yyyyMMdd-HHmm).tar.gz"

$env:PROJECT_PATH = $OutDir   # /app is not used by the export
$env:ESP_DEVICE = "/dev/null:/dev/null"

# Runs inside the compose service, so the exact volume compose uses is archived.
# No double quotes in this script: Windows PowerShell 5.1 strips them when calling docker.
$Script = @(
    "set -e"
    "cd /home/espdev"
    "tar czf /export/$Archive --numeric-owner ."
    "echo Taille : `$(du -h /export/$Archive | cut -f1)"
    "echo Sessions :; ls -1 .claude/projects/*/*.jsonl 2>/dev/null || true"
) -join "; "

Write-Host "Export du volume (peut prendre quelques minutes)..." -ForegroundColor Cyan
docker compose -f $ComposeFile run --rm --no-deps -T `
    -v "${OutDir}:/export" --entrypoint bash claude-dev -c $Script
if ($LASTEXITCODE -ne 0) { Write-Error "Echec de l'export."; exit 1 }

Write-Host "OK : $(Join-Path $OutDir $Archive)" -ForegroundColor Green
Write-Host "Contient vos identifiants Claude : a transferer en prive puis a supprimer." -ForegroundColor Yellow
Write-Host "Sur Ubuntu, depuis le dossier du projet :" -ForegroundColor Gray
Write-Host "  /chemin/vers/claude-volume-import.sh $Archive [<session-id>]" -ForegroundColor Gray
