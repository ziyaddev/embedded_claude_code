#!/usr/bin/env bash
# Linux equivalent of claude-here.ps1: run from your project's root directory.
# Extra arguments are passed to the claude CLI.
set -euo pipefail

# 1. Path configuration
PROJECT_PATH="$(pwd)"
# Mounted at /work/<folder name>: Claude Code keeps sessions and memory per project
SANDBOX_PROJECT="$(basename "$PROJECT_PATH" | tr -c 'A-Za-z0-9._\n-' '_')"
CONFIG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COMPOSE_FILE="$CONFIG_DIR/docker-compose.yml"

if [ ! -f "$COMPOSE_FILE" ]; then
    echo "Erreur : Impossible de trouver le fichier docker-compose.yml dans $CONFIG_DIR" >&2
    exit 1
fi

c_yellow=$'\e[33m'; c_cyan=$'\e[36m'; c_green=$'\e[32m'; c_gray=$'\e[90m'; c_red=$'\e[31m'; c_off=$'\e[0m'

# The image runs as UID 1000: warn if files created in /app would get another owner.
if [ "$(id -u)" != "1000" ]; then
    echo "${c_red}Attention : votre UID est $(id -u), le conteneur tourne en UID 1000 (permissions sur le projet).${c_off}"
fi

# 2. Serial ports (native Linux: no usbipd needed)
# docker-compose.linux.yml mounts the host /dev live, so a board plugged in later, unplugged,
# or re-enumerating while flashing (ESP32-S2/S3/C3) stays usable without restarting.
# The detection below is informational only.
export ESP_DEVICE="/dev/null:/dev/null"
# Group owning serial ports on the host (dialout on Debian/Ubuntu, uucp on Arch/Fedora)
DIALOUT_GID="$(getent group dialout | cut -d: -f3)"
[ -n "$DIALOUT_GID" ] || DIALOUT_GID="$(getent group uucp | cut -d: -f3)"
export DIALOUT_GID="${DIALOUT_GID:-20}"

echo "${c_yellow}ESP32 Checking...${c_off}"
ESP_HOST_DEV=""

# Prefer stable names whose USB id matches a usual ESP32 bridge
if [ -d /dev/serial/by-id ]; then
    for link in /dev/serial/by-id/*; do
        [ -e "$link" ] || continue
        if [[ "$(basename "$link")" =~ CP210|CH340|CH910|1a86|Silicon_Labs|Espressif|FTDI|USB_Serial|USB_JTAG ]]; then
            ESP_HOST_DEV="$(readlink -f "$link")"
            break
        fi
    done
fi
# Otherwise take the first USB serial port
if [ -z "$ESP_HOST_DEV" ]; then
    for dev in /dev/ttyUSB* /dev/ttyACM*; do
        [ -e "$dev" ] && { ESP_HOST_DEV="$dev"; break; }
    done
fi

if [ -n "$ESP_HOST_DEV" ]; then
    echo "${c_green}Success : ESP32 ready on $ESP_HOST_DEV.${c_off}"
else
    echo "${c_gray}INFO : No ESP32 detected yet. Plug it in at any time: /dev/ttyUSB* and /dev/ttyACM* are live in the container.${c_off}"
fi

# 3. Session management (.claude-session)
FINAL_ARGS=()
SESSION_FILE="$PROJECT_PATH/.claude-session"
if [ -f "$SESSION_FILE" ]; then
    SESSION_ID="$(tr -d '[:space:]' < "$SESSION_FILE")"
    if [ -n "$SESSION_ID" ]; then
        echo "${c_cyan}Resuming session: $SESSION_ID${c_off}"
        FINAL_ARGS+=(--resume "$SESSION_ID")
    fi
fi

# 4. Launch Environment
FINAL_ARGS+=("$@")
export PROJECT_PATH SANDBOX_PROJECT

echo "${c_cyan}Starting Claude Code CLI... $PROJECT_PATH -> /work/$SANDBOX_PROJECT${c_off}"
exec docker compose -f "$COMPOSE_FILE" -f "$CONFIG_DIR/docker-compose.linux.yml" run --rm claude-dev "${FINAL_ARGS[@]}"
