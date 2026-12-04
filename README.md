# Isolated Claude code environment wrapped in Ubuntu docker container.

## Claude Code + PlatformIO Docker Sandbox (ESP32)

[![Docker](https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)
[![PlatformIO](https://img.shields.io/badge/PlatformIO-F34B7D?style=for-the-badge&logo=platformio&logoColor=white)](https://platformio.org/)
[![Claude](https://img.shields.io/badge/Claude_Code-D97757?style=for-the-badge&logo=anthropic&logoColor=white)](https://claude.ai/)

[Français](#français) | [English](#english)

<a name="english"></a>

## 🇺🇸 English

### Overview
This project provides a containerized development environment designed to run **Claude Code** alongside **PlatformIO**. It is specifically optimized for developers using Windows 11 and working with ESP32 microcontrollers.

It isolates the AI agent and compilation toolchains within a Linux sandbox (Docker) while maintaining seamless access to physical hardware (USB) from the Windows host.

### Key Features
- **Total Isolation**: Keep your host system clean from Claude or PlatformIO installations.

- **USB Auto-Attach**: PowerShell script automation using usbipd to bridge ESP32 devices to the container. On native Linux, `claude-here.sh` exposes USB serial ports live (hotplug and re-enumeration while flashing work without restarting).

- **Full Persistence**: Docker volumes preserve Claude configuration (API keys), chat sessions, and PlatformIO library caches.

- **Smart Session Resume**: Automatic management of Claude session UUIDs via a local .claude-session file.

- **Claude Code Desktop over SSH**: `claude-ssh.ps1` / `claude-ssh.sh` start an SSH server in the sandbox (key-only, `127.0.0.1` only), so the Desktop app works inside the container instead of on the host.

### Prerequisites
- **Windows 11** with **WSL2** (Ubuntu recommended).

- **Docker Desktop**.

- **usbipd-win** (for USB passthrough to WSL2).


### Setup & Usage
1. Clone this repository.
2. Ensure `claude-here.ps1`, `Dockerfile`, and `docker-compose.yml` are in your toolchain directory.
3. Connect your ESP32.
4. Run the script from your project's root directory:
   ```powershell 
   .\claude-here.ps1
   ```
5. On the first run, enter your API key. It will be securely stored in the espdev_home volume for future use.

### Technical Architecture
- **Dockerfile**: Based on Ubuntu 22.04, creates a non-root user (`espdev`) matching Windows UID 1000 for permission harmony.

- **Docker Compose**: Mounts each project at `/work/<folder name>` (so Claude Code keeps separate sessions and memory per project) and handles the optional device mapping (`/dev/ttyUSB0`).

- **PowerShell Wrapper**: Scans active USB devices, filters the "Connected" section of `usbipd`, and handles the `--resume` logic for Claude sessions.


---

<a name="français"></a>

## 🇫🇷 Français

### Présentation
Ce projet fournit un environnement de développement conteneurisé pour utiliser **Claude Code** en synergie avec **PlatformIO**. Il est optimisé pour les développeurs travaillant sur Windows 11 avec des microcontrôleurs ESP32.

L'objectif est d'isoler l'IA et les chaînes de compilation dans un bac à sable Linux (Docker) tout en permettant un accès direct au matériel physique (USB) depuis l'hôte Windows.

### Fonctionnalités
- **Isolation Totale** : Pas d'installation de Claude ou PlatformIO sur votre système hôte.

- **Auto-Attachement USB** : Script PowerShell automatisant `usbipd` pour lier l'ESP32 au conteneur.

- **Persistance Intégrée** : Sauvegarde de la configuration Claude (clé API), des sessions et du cache PlatformIO via des volumes Docker.

- **Reprise de Session** : Gestion automatique des UUID de session Claude via un fichier `.claude-session` local au projet.


### Prérequis
- **Windows 11** avec **WSL2** (Ubuntu de préférence).

- **Docker Desktop**.

- **usbipd-win** (pour le transfert USB vers WSL2).


### Installation & Utilisation
1. Clonez ce dépôt.
2. Placez votre script `claude-here.ps1` et les fichiers `Dockerfile` / `docker-compose.yml` dans votre dossier de configuration.
3. Branchez votre ESP32.
4. Lancez le script depuis la racine de votre projet :
   ```powershell
   .\claude-here.ps1
   ```
5. Lors de la première utilisation, renseignez votre clé API. Elle sera sauvegardée dans le volume `espdev_home`.

### Linux (Ubuntu) & migration d'une session
Sous Linux natif, `claude-here.sh` remplace `claude-here.ps1`. Pas besoin d'`usbipd` : avec `docker-compose.linux.yml`, les ports `/dev/ttyUSB*` et `/dev/ttyACM*` de l'hôte sont visibles en direct dans le conteneur. On peut donc brancher la carte après le lancement, la débrancher, ou flasher un ESP32-S2/S3/C3 en USB natif (qui se ré-énumère) sans relancer. Tous les autres périphériques de `/dev` restent bloqués, même avec `sudo`.

Pour retrouver exactement le même environnement, on transfère tout le volume `espdev_home` (version de Claude Code, identifiants, `.claude.json`, sessions, plugins, toolchains PlatformIO). L'image n'a pas besoin d'être copiée : elle est reconstruite depuis le `Dockerfile`, et tout ce qui compte est dans le volume.

1. **Sur Windows**, Claude Code fermé :
   ```powershell
   .\claude-volume-export.ps1          # crée claude-volume-<date>.tar.gz
   ```
2. Copier l'archive et le projet sur la machine Ubuntu (**x86_64**, Docker + plugin `docker compose`, utilisateur dans le groupe `docker`, UID 1000 de préférence). L'archive contient vos identifiants Claude : transfert privé, puis suppression.
3. **Sur Ubuntu**, depuis le dossier du projet :
   ```bash
   chmod +x /chemin/vers/claude-here.sh /chemin/vers/claude-volume-import.sh
   /chemin/vers/claude-volume-import.sh claude-volume-<date>.tar.gz <session-id>
   /chemin/vers/claude-here.sh         # reprend la session via .claude-session
   ```
   La session reprend car le projet est monté sur `/work/<nom du dossier>` dans le conteneur, comme sous Windows : gardez le même nom de dossier (ex. `home_mesh`). Si le volume contient déjà des données Claude, l'import refuse sauf avec `--force`.

### Claude Code Desktop dans le bac à sable (SSH)
Par défaut, Claude Code Desktop tourne directement sur la machine. Pour qu'il travaille dans le conteneur (isolation, PlatformIO, port série), le service `claude-ssh` y lance un serveur SSH :
- connexion par clé uniquement, utilisateur `espdev` seulement, port publié sur `127.0.0.1` (pas accessible depuis le réseau) ;
- le serveur tourne en `espdev`, pas en root ; sa clé d'hôte est gardée dans le volume (empreinte stable) ;
- tous les projets du dossier `Projects/` sont montés sur `/work/<nom du dossier>`, les mêmes chemins que `claude-here` : sessions et mémoire restent séparées par projet.

1. Démarrer (utilise `~/.ssh/id_ed25519.pub`, `id_ecdsa.pub` ou `id_rsa.pub`, ou `-Key` / `--key`) :
   ```powershell
   .\claude-ssh.ps1                       # Windows   (-ProjectsRoot <dossier> pour un autre dossier)
   ```
   ```bash
   ./claude-ssh.sh                        # Linux     (--projects <dossier>)
   ```
2. Dans Claude Code Desktop : **New environment > SSH**, hôte `espdev@127.0.0.1`, port `2222`, votre clé privée, dossier `/work/<projet>`. À la première connexion, vérifiez que l'empreinte est celle affichée par le script.
3. Arrêt : `.\claude-ssh.ps1 down` ou `./claude-ssh.sh down`.

Desktop installe son propre Claude Code dans `~/.claude/remote/` (environ 1 Go, dans le volume, donc inclus dans les exports). Sous Windows, le port série est fixé au démarrage : branchez l'ESP32 avant de lancer le script. Sous Linux, il est en direct comme avec `claude-here.sh`.

### Architecture Technique
- **Dockerfile** : Basé sur Ubuntu 22.04, crée un utilisateur non-root (`espdev`) avec l'UID 1000 pour éviter les problèmes de permissions.

- **Docker Compose** : Monte chaque projet sur `/work/<nom du dossier>` (sessions et mémoire Claude séparées par projet) et gère le mapping optionnel du périphérique (`/dev/ttyUSB0`).

- **Wrapper PowerShell** : Analyse les périphériques USB actifs, filtre la section "Connected" de `usbipd`, et gère la logique de reprise de session pour Claude.
