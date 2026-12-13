
#!/usr/bin/env bash
set -Eeuo pipefail

SERVER_DIR="/workspaces/WinterServer"
SESSION_NAME="gameserver"
TUNNEL_SESSION="playit"

PLAYIT_LOG="/tmp/playit.log"
SERVER_LOG="/tmp/gameserver.log"
ENV_FILE="$SERVER_DIR/.playit.env"

# Verify environment
[[ -d "$SERVER_DIR" ]] || {
    echo "[error] Server directory not found"
    exit 1
}

[[ -f "$ENV_FILE" ]] || {
    echo "[error] Missing $ENV_FILE"
    exit 1
}

# Load credentials
source "$ENV_FILE"
: "${SECRET_KEY:?SECRET_KEY is missing}"

# Verify dependencies
for cmd in tmux java playitd; do
    command -v "$cmd" >/dev/null 2>&1 || {
        echo "[error] Missing dependency: $cmd"
        exit 1
    }
done

[[ -f "$SERVER_DIR/server.jar" ]] || {
    echo "[error] server.jar not found"
    exit 1
}

# Start Playit daemon
if ! tmux has-session -t "$TUNNEL_SESSION" 2>/dev/null; then
    sudo -v

    tmux new-session -d -s "$TUNNEL_SESSION" \
        "cd '$SERVER_DIR' && exec sudo -n playitd --secret '$SECRET_KEY' >> '$PLAYIT_LOG' 2>&1"

    echo "[boot] Started Playit"
else
    echo "[boot] Playit already running"
fi

# Start Minecraft
if ! tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
    tmux new-session -d -s "$SESSION_NAME" \
        "cd '$SERVER_DIR' && exec java -Xms4G -Xmx6G -jar server.jar nogui >> '$SERVER_LOG' 2>&1"

    echo "[boot] Started Minecraft"
else
    echo "[boot] Minecraft already running"
fi

echo "[boot] Startup completed"
