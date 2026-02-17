#!/usr/bin/env bash
set -euo pipefail

SKILL_DIR="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="/home/clawdbot/clawd/ioBroker.ai-assistant/rag/data/repos"
INGEST_SCRIPT="/home/clawdbot/clawd/ioBroker.ai-assistant/rag/legacy/ingest.py"
CHROMA_OUTPUT="$SKILL_DIR/chroma"
VENV="$SKILL_DIR/venv"
ARCHIVE="$SKILL_DIR/chroma-index.tar.gz"

echo "=== ioBroker RAG Index Rebuild ==="

# 1. Update repos
echo "Updating repos..."
for repo in "$REPOS_DIR"/*/; do
    repo_name=$(basename "$repo")
    echo "  git pull: $repo_name"
    (cd "$repo" && git pull --ff-only 2>&1 | head -3) || true
done

# 2. Build index
echo "Building index..."
# Temporarily override CHROMA_DIR via env or modify ingest to accept it
# We'll run ingest.py but redirect its output to our skill dir
export CHROMA_DIR_OVERRIDE="$CHROMA_OUTPUT"

# Create a wrapper that patches the path
"$VENV/bin/python" -c "
import sys
sys.path.insert(0, '$(dirname "$INGEST_SCRIPT")')
import ingest
from pathlib import Path
ingest.CHROMA_DIR = Path('$CHROMA_OUTPUT')
ingest.ingest(reset=True)
"

echo "Index built at $CHROMA_OUTPUT"

# 3. Package
echo "Packaging index..."
tar -czf "$ARCHIVE" -C "$SKILL_DIR" chroma
echo "Archive: $ARCHIVE ($(du -h "$ARCHIVE" | cut -f1))"

# 4. Create GitHub release
DATE=$(date +%Y%m%d)
VERSION="v1.0.0-$DATE"
echo "Creating GitHub release $VERSION..."

cd "$SKILL_DIR"
if command -v gh &>/dev/null; then
    gh release create "$VERSION" "$ARCHIVE" \
        --repo Skeletor-ai/iobroker-rag \
        --title "Index Update $DATE" \
        --notes "Automated index rebuild on $(date -I)" \
        --latest
    echo "Release $VERSION created."

    # Update local version
    echo "$VERSION" > "$SKILL_DIR/.index-version"
else
    echo "WARNING: gh CLI not found, skipping release creation."
fi

# 5. Restart server
if systemctl --user is-active iobroker-rag.service &>/dev/null; then
    echo "Restarting RAG server..."
    systemctl --user restart iobroker-rag.service
fi

echo "=== Rebuild complete ==="
