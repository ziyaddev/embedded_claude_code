#!/usr/bin/env bash
# Restore an archive made by claude-volume-export.ps1 into the espdev_home volume that
# docker compose uses here, so claude-here.sh starts the exact same environment.
#
# Usage (from the project directory):
#   /path/to/claude-volume-import.sh claude-volume-<date>.tar.gz [<session-id>] [--force]
#   <session-id>  written to ./.claude-session so claude-here.sh resumes that session
#   --force       replace a volume that already holds Claude data
set -euo pipefail

CONFIG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE_FILE="$CONFIG_DIR/docker-compose.yml"
PROJECT_PATH="$(pwd)"

ARCHIVE=""; SESSION_ID=""; FORCE=0
for arg in "$@"; do
    case "$arg" in
        --force) FORCE=1 ;;
        *.tar.gz) ARCHIVE="$arg" ;;
        *) SESSION_ID="$arg" ;;
    esac
done

[ -n "$ARCHIVE" ] || { echo "Usage: $0 claude-volume-<date>.tar.gz [<session-id>] [--force]" >&2; exit 1; }
[ -f "$COMPOSE_FILE" ] || { echo "Erreur : docker-compose.yml introuvable dans $CONFIG_DIR" >&2; exit 1; }
[ -f "$ARCHIVE" ] || { echo "Erreur : archive introuvable : $ARCHIVE" >&2; exit 1; }
if [ -n "$SESSION_ID" ] && [[ ! "$SESSION_ID" =~ ^[0-9a-fA-F-]{36}$ ]]; then
    echo "Erreur : session id invalide : $SESSION_ID" >&2; exit 1
fi

# Binaries in the volume (claude, PlatformIO toolchains) are x86_64.
if [ "$(uname -m)" != "x86_64" ]; then
    echo "Attention : cette machine est $(uname -m), le volume exporté contient des binaires x86_64." >&2
fi
if [ "$(id -u)" != "1000" ]; then
    echo "Attention : votre UID est $(id -u), le conteneur tourne en UID 1000 (permissions sur le projet)." >&2
fi

ARCHIVE_DIR="$(cd "$(dirname "$ARCHIVE")" && pwd)"
ARCHIVE_NAME="$(basename "$ARCHIVE")"

export PROJECT_PATH
export ESP_DEVICE="/dev/null:/dev/null"
touch "$CONFIG_DIR/.env"   # docker-compose.yml requires it; empty is fine (credentials come from the volume)

echo "Restauration du volume (peut prendre quelques minutes)..."
# Runs as espdev inside the compose service: same volume name as claude-here.sh will use.
# A fresh volume is first filled by Docker with the image's /home/espdev: it is wiped,
# so the result is exactly the exported volume.
docker compose -f "$COMPOSE_FILE" run --rm --no-deps -T \
    -v "$ARCHIVE_DIR:/import:ro" --entrypoint bash claude-dev -c "
set -e
cd /home/espdev
if [ -d .claude/projects ] && [ $FORCE -ne 1 ]; then
    echo 'Erreur : le volume contient déjà des données Claude. Relancez avec --force pour les remplacer.' >&2
    exit 3
fi
find . -mindepth 1 -delete
tar xzpf /import/$ARCHIVE_NAME --numeric-owner
echo \"Claude Code : \$(readlink .local/bin/claude)\"
echo 'Sessions :'; ls -1 .claude/projects/*/*.jsonl 2>/dev/null || true
"

if [ -n "$SESSION_ID" ]; then
    echo "$SESSION_ID" > "$PROJECT_PATH/.claude-session"
    echo "OK : .claude-session écrit dans $PROJECT_PATH."
fi
echo "OK : lancez claude-here.sh depuis le dossier du projet."
