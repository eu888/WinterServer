#!/usr/bin/env bash
set -euo pipefail

SERVER_DIR="/workspaces/WinterServer"
SESSION_NAME="gameserver"
CONTAINER_NAME="playit-agent"
IMAGE="ghcr.io/playit-cloud/playit-agent:2.1"

# Load SECRET_KEY from /workspaces/WinterServer/.playit.env
if [ -f "$SERVER_DIR/.playit.env" ]; then
  # shellcheck disable=SC1091
  source "$SERVER_DIR/.playit.env"
fi
: "${SECRET_KEY:?Set SECRET_KEY in /workspaces/WinterServer/.playit.env}"

# 1. Wait up to 30s for Docker daemon to start on Codespace boot
for i in {1..30}; do
  if docker info >/dev/null 2>&1; then
    break
  fi
  sleep 1
done

# 2. Start playit-agent only if it is not already running
if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
  docker run -d \
    --name "$CONTAINER_NAME" \
    --restart unless-stopped \
    --net=host \
    -e SECRET_KEY="$SECRET_KEY" \
    "$IMAGE" >/dev/null
  echo "[boot] Started $CONTAINER_NAME"
fi

# 3. Start Java server inside tmux only if the session does not exist
if ! tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
  tmux new-session -d -s "$SESSION_NAME" \
    "cd '$SERVER_DIR' && java -Xms1G -Xmx4G -jar server.jar nogui"
  echo "[boot] Started $SESSION_NAME"
fi
