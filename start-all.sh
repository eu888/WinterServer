
#!/usr/bin/env bash
set -Eeuo pipefail

SERVER_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SESSION_NAME="gameserver"
TUNNEL_SESSION="playit"

PLAYIT_LOG="/tmp/playit.log"
SERVER_LOG="/tmp/gameserver.log"
ENV_FILE="$SERVER_DIR/.playit.env"
SECRET_FILE="$SERVER_DIR/.playit.secret"
PAPER_JAR="$SERVER_DIR/paper.jar"
PLAYIT_SOCKET="${PLAYIT_SOCKET:-/tmp/winterserver-playit-${UID:-$(id -u)}.sock}"

# Keep defaults conservative for shared/container environments. Override with
# SERVER_XMS and SERVER_XMX when starting a dedicated host.
SERVER_XMS="${SERVER_XMS:-512M}"
SERVER_XMX="${SERVER_XMX:-2G}"

[[ -d "$SERVER_DIR" ]] || {
    echo "[error] Server directory not found"
    exit 1
}

[[ -f "$ENV_FILE" ]] || {
    echo "[error] Missing $ENV_FILE"
    exit 1
}

source "$ENV_FILE"
: "${SECRET_KEY:?SECRET_KEY is missing}"

for cmd in tmux java playitd; do
    command -v "$cmd" >/dev/null 2>&1 || {
        echo "[error] Missing dependency: $cmd"
        exit 1
    }
done

[[ -f "$PAPER_JAR" ]] || {
    echo "[error] paper.jar not found"
    exit 1
}

if ! tmux has-session -t "$TUNNEL_SESSION" 2>/dev/null; then
    rm -f -- "$PLAYIT_SOCKET"
    umask 077
    printf '%s\n' "$SECRET_KEY" > "$SECRET_FILE"
    tmux new-session -d -s "$TUNNEL_SESSION" \
        "cd '$SERVER_DIR' && exec playitd --secret-path '$SECRET_FILE' --socket-path '$PLAYIT_SOCKET' >> '$PLAYIT_LOG' 2>&1"

    echo "[boot] Started Playit"
else
    echo "[boot] Playit already running"
fi

if ! tmux has-session -t "$SESSION_NAME" 2>/dev/null; then
    tmux new-session -d -s "$SESSION_NAME" \
        "cd '$SERVER_DIR' && exec java \
        -Xms'$SERVER_XMS' -Xmx'$SERVER_XMX' \
        -XX:+UseG1GC \
        -XX:+ParallelRefProcEnabled \
        -XX:+PerfDisableSharedMem \
        -XX:+UseStringDeduplication \
        -XX:MaxGCPauseMillis=200 \
        -XX:+UnlockExperimentalVMOptions \
        -XX:G1NewSizePercent=30 \
        -XX:G1MaxNewSizePercent=40 \
        -XX:G1HeapRegionSize=8M \
        -XX:G1ReservePercent=20 \
        -Dusing.aikars.flags=https://mcflags.emc.gs \
        -Daikars.new.flags=true \
        -jar '$PAPER_JAR' --nogui >> '$SERVER_LOG' 2>&1"

    echo "[boot] Started Paper Minecraft"
else
    echo "[boot] Paper Minecraft already running"
fi

echo "[boot] Startup completed"
