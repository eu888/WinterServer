#!/usr/bin/env bash
set -euo pipefail

SERVER_DIR="/workspaces/WinterServer"
SESSION_NAME="gameserver"
TUNNEL_SESSION="playit"

# Load SECRET_KEY from /workspaces/WinterServer/.playit.env
if [ -f "$SERVER_DIR/.playit.env" ]; then
  # shellcheck disable=SC1091
  source "$SERVER_DIR/.playit.env"
fi
: "${SECRET_KEY:?Set SECRET_KEY in /workspaces/WinterServer/.playit.env}"

# 1. Start playit-agent inside tmux using SECRET_KEY env var
if ! tmux has-session -t "$TUNNEL_SESSION" 2>/dev/null; then
  tmux new-session -d -s "$TUNNEL_SESSION" \
    "cd '$SERVER_DIR' && SECRET_KEY='$SECRET_KEY' playit > /tmp/playit.log 2>&1"
  echo "[boot] Started $TUNNEL_SESSION"
fi

# 2. Start Java server inside tmux only if the session does not exist
if ! tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
  tmux new-session -d -s "$SESSION_NAME" \
    "cd '$SERVER_DIR' && java -Xms1G -Xmx4G -jar server.jar nogui > /tmp/gameserver.log 2>&1"
  echo "[boot] Started $SESSION_NAME"
fi
