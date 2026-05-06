# Screen Coach

Press **Cmd+X** anywhere on your Mac. Screen Coach takes a screenshot, sends it to Claude's vision API, and shows you the next 1-3 steps in a floating dark window. Context-aware — it knows what app you're in and tailors guidance accordingly.

![demo](https://img.shields.io/badge/macOS-Hammerspoon-blue)

## How It Works

1. **Cmd+X** → captures your screen silently
2. Detects which app is in focus (VS Code, Terminal, Figma, etc.)
3. Sends screenshot + app-specific context to Claude Sonnet via vision API
4. Displays actionable steps in a floating overlay
5. **Esc** to dismiss

## Requirements

- macOS
- [Hammerspoon](https://www.hammerspoon.org/) (free, open source)
- Python 3 + `anthropic` SDK
- Anthropic API key ([get one here](https://console.anthropic.com/))

## Quick Start

```bash
git clone https://github.com/stacks-loops/screen-coach.git
cd screen-coach
chmod +x install.sh
./install.sh
```

The installer will:
- Check for Hammerspoon (installs via Homebrew if missing)
- Check for Python 3 + anthropic SDK
- Prompt for your API key and add it to `~/.zshrc`
- **Ask what you do / what you're building** (this is how it gives relevant guidance, not just screen descriptions)
- Install the Hammerspoon config (backs up your existing one)
- Reload Hammerspoon

## Configuration

Edit `~/.hammerspoon/screen-coach/context.json`:

```json
{
  "user_profile": "I'm a product designer learning to code. Building a SaaS app in Next.js. Intermediate with Figma, beginner with React.",
  "app_contexts": {
    "Terminal": "Building a Node.js API. Help me with shell commands and debugging.",
    "Figma": "Designing a dashboard UI. Help me with layout and component decisions.",
    "Code": "React + TypeScript. Reference specific files and suggest fixes."
  }
}
```

**`user_profile`** is sent with every request — this is what makes the guidance actually useful instead of just describing your screen. Tell it what you do, what you're building, and your skill level.

**`app_contexts`** are optional per-app overrides that layer on top. Keys must match the exact app name as macOS reports it (check Activity Monitor if unsure).

## Manual Install

If you prefer not to use the install script:

1. Install Hammerspoon and Python 3 + `pip install anthropic`
2. Set `export ANTHROPIC_API_KEY="sk-..."` in your shell profile
3. Copy `analyze.py` and `context.json` to `~/.hammerspoon/screen-coach/`
4. Copy `init.lua` to `~/.hammerspoon/init.lua` (or append/dofile it into your existing config)
5. Reload Hammerspoon

## Agent Instructions

If you're an AI agent (OpenClaw, Claude Code, etc.) setting this up for your user:

1. Clone this repo somewhere persistent (e.g., `~/tools/screen-coach`)
2. Ensure `ANTHROPIC_API_KEY` is in the user's shell environment
3. Run `./install.sh` — if the key is already set, it only prompts for user profile
4. **Critical:** Edit `~/.hammerspoon/screen-coach/context.json` and write a real `user_profile`. Without this, the tool just describes the screen. With it, it gives actionable guidance tailored to what the user is actually doing. Ask your user what they work on and write 2-3 sentences.
5. Add any relevant `app_contexts` for their most-used apps
6. Verify: run `hs -c "hs.reload()"` — should see "Screen Coach" notification
7. Test: the user presses Cmd+X and gets a response in the floating window

## Cost

Each Cmd+X call uses ~1,500-2,500 input tokens (screenshot) + ~200-400 output tokens. At Claude Sonnet pricing, that's roughly $0.01-0.02 per use.

## License

MIT
