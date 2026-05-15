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

- **USB Auto-Attach**: PowerShell script automation using usbipd to bridge ESP32 devices to the container.

- **Full Persistence**: Docker volumes preserve Claude configuration (API keys), chat sessions, and PlatformIO library caches.

- **Smart Session Resume**: Automatic management of Claude session UUIDs via a local .claude-session file.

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

- **Docker Compose**: Maps the project path and handles the optional device mapping (`/dev/ttyUSB0`).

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

### Architecture Technique
- **Dockerfile** : Basé sur Ubuntu 22.04, crée un utilisateur non-root (`espdev`) avec l'UID 1000 pour éviter les problèmes de permissions.

- **Docker Compose** : Monte le chemin du projet et gère le mapping optionnel du périphérique (`/dev/ttyUSB0`).

- **Wrapper PowerShell** : Analyse les périphériques USB actifs, filtre la section "Connected" de `usbipd`, et gère la logique de reprise de session pour Claude.
