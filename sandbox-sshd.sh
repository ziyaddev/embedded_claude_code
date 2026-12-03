#!/bin/bash
# Entrypoint of the claude-ssh service: an SSH server for Claude Code Desktop (SSH environment).
# Runs as espdev (not root): it only accepts espdev, with key authentication, on port 2222.
# Host keys live in the espdev_home volume so the fingerprint stays the same across restarts.
set -euo pipefail

D="$HOME/.ssh/sandbox-sshd"
mkdir -p "$D"
chmod 700 "$HOME/.ssh" "$D"

[ -f "$D/ssh_host_ed25519_key" ] || ssh-keygen -q -t ed25519 -N '' -C claude-sandbox -f "$D/ssh_host_ed25519_key"

# Public key given by claude-ssh.ps1 / claude-ssh.sh (mounted read-only), added once
AUTH="$HOME/.ssh/authorized_keys"
touch "$AUTH"
chmod 600 "$AUTH"
if [ -s /run/sandbox-key.pub ]; then
    KEY="$(tr -d '\r' < /run/sandbox-key.pub | head -n1)"
    grep -qxF "$KEY" "$AUTH" || echo "$KEY" >> "$AUTH"
fi
[ -s "$AUTH" ] || echo "Attention : aucune clé dans $AUTH, aucune connexion ne sera acceptée." >&2

cat > "$D/sshd_config" <<EOF
Port 2222
HostKey $D/ssh_host_ed25519_key
PidFile $D/sshd.pid
AuthorizedKeysFile .ssh/authorized_keys
AllowUsers espdev
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
UsePAM no
# Local forwarding only, to reach a dev server: ssh -N -L 3000:localhost:3000 claude-sandbox
AllowTcpForwarding local
X11Forwarding no
PrintMotd no
Subsystem sftp internal-sftp
SetEnv PATH=$HOME/.local/bin:$HOME/.platformio/penv/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
EOF

echo "SSH prêt. Empreinte de la clé d'hôte :"
ssh-keygen -lf "$D/ssh_host_ed25519_key.pub"
exec /usr/sbin/sshd -D -e -f "$D/sshd_config"
