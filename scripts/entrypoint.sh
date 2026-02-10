#!/usr/bin/env bash
set -euo pipefail

CONFIG_SRC="/home/node/config-source/openclaw.json"
CONFIG_DST="/home/node/.openclaw/openclaw.json"

# Copy config into the writable volume (only if source is newer or dest missing)
if [ -f "$CONFIG_SRC" ]; then
  if [ ! -f "$CONFIG_DST" ] || [ "$CONFIG_SRC" -nt "$CONFIG_DST" ]; then
    cp "$CONFIG_SRC" "$CONFIG_DST"
    echo "[entrypoint] Config copied from source to $CONFIG_DST"
  fi
fi

# Copy the imsg-ssh script into the writable area
IMSG_SRC="/home/node/config-source/imsg-ssh"
IMSG_DST="/home/node/.openclaw/scripts/imsg-ssh"
if [ -f "$IMSG_SRC" ]; then
  mkdir -p /home/node/.openclaw/scripts
  cp "$IMSG_SRC" "$IMSG_DST"
  chmod +x "$IMSG_DST"
fi

# Fix permissions
chmod 700 /home/node/.openclaw 2>/dev/null || true
chmod 600 "$CONFIG_DST" 2>/dev/null || true

exec "$@"
