# Using Ubuntu 22.04 for glibc stability
FROM ubuntu:22.04

# Avoid interactive prompts during install
ENV DEBIAN_FRONTEND=noninteractive

# Install base dependencies for PlatformIO and the ESP32
RUN apt-get update && apt-get install -y \
    curl \
    ca-certificates \
    git \
    python3 \
    python3-pip \
    python3-venv \
    libusb-1.0-0 \
    build-essential \
    sudo \
    && rm -rf /var/lib/apt/lists/*

# Create a non-root espdev user (UID 1000 for WSL compatibility)
# We also add this user to the 'dialout' group to allow access to serial ports without sudo
RUN useradd -m -u 1000 -s /bin/bash espdev && \
    usermod -aG dialout espdev && \
    echo "espdev ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# Switch to the espdev user
USER espdev
WORKDIR /home/espdev

# Install Claude Code CLI
RUN curl -fSL https://claude.ai/install.sh | bash

# Install PlatformIO Core
RUN pip3 install -U platformio

# Set environment paths
ENV PATH="/home/espdev/.local/bin:/home/espdev/.platformio/penv/bin:${PATH}"

WORKDIR /app

# Launch Claude Code by default
ENTRYPOINT ["/home/espdev/.local/bin/claude"]
