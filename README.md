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

## Live Agent Context

Screen Coach can be informed by your AI agent in real time. Any agent that writes to `~/.screen-coach/agent-context.md` automatically feeds Screen Coach — no manual config needed.

### How it works

```
Your Agent (OpenClaw, Claude Code, etc.)
    │
    ▼  writes current state
~/.screen-coach/agent-context.md
    │
    ▼  read on every Cmd+X
Screen Coach → Claude Vision API → guidance
```

### What the agent should write

Plain markdown. Updated as part of the agent's normal session workflow. Example:

```markdown
## Current Focus
Building the onboarding flow for the SaaS dashboard. Stuck on the Stripe webhook integration.

## Active Project
- Stack: Next.js 14, Tailwind, Supabase, Stripe
- Repo: ~/projects/dashboard
- Branch: feat/onboarding

## Recent Decisions
- Using server actions instead of API routes
- Chose Resend over SendGrid for transactional email

## Skill Level
Intermediate React, beginner with Stripe APIs, strong with CSS/design.
```

The more specific, the better the guidance. Screen Coach sees this + the screenshot + the active app, so it knows exactly where you are and what you're trying to do.

### Context priority (highest to lowest)

1. **Agent context** (`~/.screen-coach/agent-context.md`) — live, dynamic, most relevant
2. **User profile** (`context.json` → `user_profile`) — static baseline
3. **App context** (`context.json` → `app_contexts`) — per-app defaults

If your agent keeps `agent-context.md` updated, you may never need to touch `context.json` at all.

### For agent developers

To integrate your agent with Screen Coach:

```bash
mkdir -p ~/.screen-coach
```

Then write to `~/.screen-coach/agent-context.md` whenever the user's context changes — session start, project switch, new task, etc. That's it. No API, no config, no registration. File system is the interface.

---

## Agent Setup Instructions

If you're an AI agent (OpenClaw, Claude Code, etc.) setting this up for your user:

1. Clone this repo somewhere persistent (e.g., `~/tools/screen-coach`)
2. Ensure `ANTHROPIC_API_KEY` is in the user's shell environment
3. Run `./install.sh` — if the key is already set, it only prompts for user profile
4. **Critical:** Set up live context so Screen Coach actually knows what's happening:
   ```bash
   mkdir -p ~/.screen-coach
   ```
   Then write your user's current context to `~/.screen-coach/agent-context.md`. Update it at session start and whenever their focus changes. This is what makes Screen Coach useful — without it, it just describes the screen.
5. Optionally edit `~/.hammerspoon/screen-coach/context.json` for static `user_profile` and `app_contexts`
6. Verify: run `hs -c "hs.reload()"` — should see "Screen Coach" notification
7. Test: the user presses Cmd+X and gets a response in the floating window

## Cost

Each Cmd+X call uses ~1,500-2,500 input tokens (screenshot) + ~200-400 output tokens. At Claude Sonnet pricing, that's roughly $0.01-0.02 per use.

## License

MIT
