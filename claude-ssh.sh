#!/usr/bin/env bash
# Start/stop the SSH server of the sandbox, for Claude Code Desktop (SSH environment).
# Usage:
#   ./claude-ssh.sh [up] [--projects <dir>] [--key <file.pub>] [--port 2222]
#   ./claude-ssh.sh down | status
# All projects of the projects folder are mounted at /work/<folder name> (same paths as
# claude-here.sh). Serial ports are live in the container (docker-compose.linux.yml).
set -euo pipefail

CONFIG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE=(docker compose -f "$CONFIG_DIR/docker-compose.yml" -f "$CONFIG_DIR/docker-compose.linux.yml")

ACTION=up; PROJECTS_ROOT="$CONFIG_DIR/Projects"; KEY=""; PORT=2222
while [ $# -gt 0 ]; do
    case "$1" in
        up|down|status) ACTION="$1" ;;
        --projects) PROJECTS_ROOT="$2"; shift ;;
        --key) KEY="$2"; shift ;;
        --port) PORT="$2"; shift ;;
        *) echo "Option inconnue : $1" >&2; exit 1 ;;
    esac
    shift
done

case "$ACTION" in
    down) export PROJECT_PATH=/tmp; exec "${COMPOSE[@]}" rm -sf claude-ssh ;;
    status) exec docker ps --filter name=claude-esp32-ssh --format '{{.Names}}  {{.Status}}  {{.Ports}}' ;;
esac

# 1. Public key allowed to log in
if [ -z "$KEY" ]; then
    for k in id_ed25519.pub id_ecdsa.pub id_rsa.pub; do
        [ -f "$HOME/.ssh/$k" ] && { KEY="$HOME/.ssh/$k"; break; }
    done
fi
if [ -z "$KEY" ] || [ ! -f "$KEY" ]; then
    echo "Erreur : aucune clé publique. Créez-en une (ssh-keygen -t ed25519) ou passez --key <fichier.pub>." >&2
    exit 1
fi
[ -d "$PROJECTS_ROOT" ] || { echo "Erreur : dossier des projets introuvable : $PROJECTS_ROOT" >&2; exit 1; }

# 2. Environment for compose (claude-dev variables must exist because compose reads the whole file)
DIALOUT_GID="$(getent group dialout | cut -d: -f3)"
[ -n "$DIALOUT_GID" ] || DIALOUT_GID="$(getent group uucp | cut -d: -f3)"
export DIALOUT_GID="${DIALOUT_GID:-20}"
export ESP_DEVICE="/dev/null:/dev/null"
export PROJECTS_ROOT="$(cd "$PROJECTS_ROOT" && pwd)"
export PROJECT_PATH="$PROJECTS_ROOT"
export SSH_PUBKEY="$(cd "$(dirname "$KEY")" && pwd)/$(basename "$KEY")"
export SSH_PORT="$PORT"
touch "$CONFIG_DIR/.env"

# 3. Start the service
"${COMPOSE[@]}" up -d --build --force-recreate claude-ssh
sleep 2
docker logs claude-esp32-ssh 2>&1 | tail -n 3

cat <<EOF

Claude Code Desktop > New environment > SSH :
  SSH host        : claude-sandbox   (avec le bloc ci-dessous dans ~/.ssh/config)
                    ou espdev@127.0.0.1, port $PORT, clé ${SSH_PUBKEY%.pub}
  Worktree folder : /work/<projet>   (ex. /work/home_mesh)

Host claude-sandbox
    HostName 127.0.0.1
    Port $PORT
    User espdev
    IdentityFile ${SSH_PUBKEY%.pub}

Vérifiez que l'empreinte affichée à la première connexion est celle ci-dessus.
Arrêt : $0 down
EOF
