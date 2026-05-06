#!/bin/bash
# Screen Coach — one-command installer
set -e

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
HS_DIR="$HOME/.hammerspoon"
HS_SC_DIR="$HS_DIR/screen-coach"

echo "=== Screen Coach Installer ==="
echo ""

# 1. Check/install Hammerspoon
if ! [ -d "/Applications/Hammerspoon.app" ]; then
    echo "Hammerspoon not found. Installing via Homebrew..."
    if ! command -v brew &>/dev/null; then
        echo "ERROR: Homebrew not installed. Install from https://brew.sh first."
        exit 1
    fi
    brew install --cask hammerspoon
    echo "Hammerspoon installed."
else
    echo "[OK] Hammerspoon found."
fi

# 2. Check Python 3
if ! command -v python3 &>/dev/null; then
    echo "ERROR: Python 3 not found. Install via: brew install python3"
    exit 1
fi
echo "[OK] Python 3 found: $(python3 --version)"

# 3. Install anthropic SDK
if ! python3 -c "import anthropic" 2>/dev/null; then
    echo "Installing anthropic Python SDK..."
    pip3 install anthropic
else
    echo "[OK] anthropic SDK installed."
fi

# 4. Check for ANTHROPIC_API_KEY
if [ -z "$ANTHROPIC_API_KEY" ]; then
    echo ""
    read -p "Enter your Anthropic API key: " api_key
    if [ -n "$api_key" ]; then
        echo "" >> ~/.zshrc
        echo "export ANTHROPIC_API_KEY=\"$api_key\"" >> ~/.zshrc
        export ANTHROPIC_API_KEY="$api_key"
        echo "[OK] API key added to ~/.zshrc"
    else
        echo "WARNING: No API key set. Screen Coach won't work without ANTHROPIC_API_KEY."
    fi
else
    echo "[OK] ANTHROPIC_API_KEY is set."
fi

# 5. Collect user profile for context
echo ""
echo "Screen Coach needs to know about you to give useful guidance."
echo "(You can edit this later in ~/.hammerspoon/screen-coach/context.json)"
echo ""
read -p "What do you do / what are you building? (1-2 sentences): " user_profile

# 6. Set up Hammerspoon config
mkdir -p "$HS_DIR"
mkdir -p "$HS_SC_DIR"

# Copy analyze.py and context.json to Hammerspoon directory
cp "$REPO_DIR/analyze.py" "$HS_SC_DIR/analyze.py"
cp "$REPO_DIR/context.json" "$HS_SC_DIR/context.json"

# Write user profile into context.json
if [ -n "$user_profile" ]; then
    python3 -c "
import json, sys
with open('$HS_SC_DIR/context.json', 'r+') as f:
    ctx = json.load(f)
    ctx['user_profile'] = sys.argv[1]
    f.seek(0)
    json.dump(ctx, f, indent=2)
    f.truncate()
" "$user_profile"
    echo "[OK] Profile saved."
fi

# Backup existing init.lua if present
if [ -f "$HS_DIR/init.lua" ]; then
    cp "$HS_DIR/init.lua" "$HS_DIR/init.lua.backup.$(date +%s)"
    echo "[OK] Backed up existing init.lua"

    # Check if Screen Coach is already in init.lua
    if grep -q "Screen Coach" "$HS_DIR/init.lua"; then
        echo "[OK] Screen Coach already in init.lua — skipping append."
    else
        echo "" >> "$HS_DIR/init.lua"
        echo "-- Screen Coach (appended by installer)" >> "$HS_DIR/init.lua"
        echo "dofile(\"$HS_DIR/screen-coach-init.lua\")" >> "$HS_DIR/init.lua"
        cp "$REPO_DIR/init.lua" "$HS_DIR/screen-coach-init.lua"
        echo "[OK] Appended Screen Coach loader to init.lua"
    fi
else
    cp "$REPO_DIR/init.lua" "$HS_DIR/init.lua"
    echo "[OK] Installed init.lua"
fi

# 6. Reload Hammerspoon
if pgrep -q Hammerspoon; then
    hs -c "hs.reload()" 2>/dev/null || true
    echo "[OK] Hammerspoon reloaded."
else
    echo "NOTE: Start Hammerspoon.app to activate Screen Coach."
fi

echo ""
echo "=== Done! ==="
echo "Press Cmd+X in any app to get AI-powered screen guidance."
echo "Edit ~/.hammerspoon/screen-coach/context.json to customize per-app prompts."
