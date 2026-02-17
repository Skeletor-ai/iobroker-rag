#!/usr/bin/env bash
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")" && pwd)"
VENV_DIR="$SKILL_DIR/venv"
CHROMA_DIR="$SKILL_DIR/chroma"
INDEX_URL="https://github.com/Skeletor-ai/iobroker-rag/releases/latest/download/chroma-index.tar.gz"
VERSION_FILE="$SKILL_DIR/.index-version"

echo "=== ioBroker RAG Skill Install ==="

# 1. Create venv
if [ ! -d "$VENV_DIR" ]; then
    echo "Creating Python venv..."
    python3 -m venv "$VENV_DIR"
fi

echo "Installing requirements..."
"$VENV_DIR/bin/pip" install -q -r "$SKILL_DIR/requirements.txt"

# 2. Download index
if [ ! -d "$CHROMA_DIR" ]; then
    echo "Downloading ChromaDB index..."
    curl -fSL "$INDEX_URL" -o "$SKILL_DIR/chroma-index.tar.gz"
    tar -xzf "$SKILL_DIR/chroma-index.tar.gz" -C "$SKILL_DIR"
    rm "$SKILL_DIR/chroma-index.tar.gz"
    # Store version
    RELEASE_TAG=$(curl -fsSL -o /dev/null -w '%{redirect_url}' https://github.com/Skeletor-ai/iobroker-rag/releases/latest | grep -oP '[^/]+$')
    echo "$RELEASE_TAG" > "$VERSION_FILE"
    echo "Index downloaded (version: $RELEASE_TAG)"
else
    echo "ChromaDB index already exists, skipping download."
fi

# 3. Create systemd user service
SYSTEMD_DIR="$HOME/.config/systemd/user"
mkdir -p "$SYSTEMD_DIR"

cat > "$SYSTEMD_DIR/iobroker-rag.service" << EOF
[Unit]
Description=ioBroker RAG API Server
After=network.target

[Service]
Type=simple
WorkingDirectory=$SKILL_DIR
ExecStart=$VENV_DIR/bin/python $SKILL_DIR/server.py
Restart=on-failure
RestartSec=10
Environment=PYTHONUNBUFFERED=1

[Install]
WantedBy=default.target
EOF

systemctl --user daemon-reload
systemctl --user enable iobroker-rag.service
systemctl --user start iobroker-rag.service

echo "=== Install complete ==="
echo "Server running on http://localhost:8321"
echo "Check: systemctl --user status iobroker-rag"
