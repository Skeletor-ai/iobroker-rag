#!/usr/bin/env bash
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")" && pwd)"
CHROMA_DIR="$SKILL_DIR/chroma"
VERSION_FILE="$SKILL_DIR/.index-version"
INDEX_URL="https://github.com/Skeletor-ai/iobroker-rag/releases/latest/download/chroma-index.tar.gz"

# Get current local version
LOCAL_VERSION=""
if [ -f "$VERSION_FILE" ]; then
    LOCAL_VERSION=$(cat "$VERSION_FILE")
fi

# Get latest release tag
LATEST_VERSION=$(curl -fsSL -o /dev/null -w '%{redirect_url}' https://github.com/Skeletor-ai/iobroker-rag/releases/latest | grep -oP '[^/]+$')

echo "Local version:  ${LOCAL_VERSION:-none}"
echo "Latest version: $LATEST_VERSION"

if [ "$LOCAL_VERSION" = "$LATEST_VERSION" ]; then
    echo "Already up to date."
    exit 0
fi

echo "Updating index..."
rm -rf "$CHROMA_DIR"
curl -fSL "$INDEX_URL" -o "$SKILL_DIR/chroma-index.tar.gz"
tar -xzf "$SKILL_DIR/chroma-index.tar.gz" -C "$SKILL_DIR"
rm "$SKILL_DIR/chroma-index.tar.gz"
echo "$LATEST_VERSION" > "$VERSION_FILE"

echo "Index updated to $LATEST_VERSION"

# Restart server if running
if systemctl --user is-active iobroker-rag.service &>/dev/null; then
    echo "Restarting RAG server..."
    systemctl --user restart iobroker-rag.service
fi
