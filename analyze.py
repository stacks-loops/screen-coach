#!/usr/bin/env python3
"""Screen Coach — analyze screenshot via Anthropic Vision API."""
import sys
import json
import base64
from pathlib import Path

import anthropic

SCREENSHOT = "/tmp/screen-coach.png"
RESPONSE_FILE = "/tmp/screen-coach-response.txt"
CONTEXT_FILE = Path(__file__).parent / "context.json"


def main():
    app_name = sys.argv[1] if len(sys.argv) > 1 else "Unknown"

    # Load context
    ctx = {}
    if CONTEXT_FILE.exists():
        ctx = json.loads(CONTEXT_FILE.read_text())

    # User profile is always included
    user_profile = ctx.get("user_profile", "")
    # App-specific context layered on top
    app_context = ctx.get("app_contexts", {}).get(app_name, "")
    context = f"{user_profile}\n\nCurrent app: {app_name}. {app_context}".strip()

    # Read screenshot as base64
    img_path = Path(SCREENSHOT)
    if not img_path.exists():
        Path(RESPONSE_FILE).write_text("Error: No screenshot found at " + SCREENSHOT)
        return

    img_data = base64.standard_b64encode(img_path.read_bytes()).decode()

    # Call Anthropic Vision API
    client = anthropic.Anthropic()
    response = client.messages.create(
        model="claude-sonnet-4-20250514",
        max_tokens=1024,
        messages=[
            {
                "role": "user",
                "content": [
                    {
                        "type": "image",
                        "source": {
                            "type": "base64",
                            "media_type": "image/png",
                            "data": img_data,
                        },
                    },
                    {
                        "type": "text",
                        "text": (
                            f"Context: {context}\n\n"
                            "Look at this screenshot. I'm stuck or need guidance. "
                            "Give me the specific next 1-3 steps I should take. "
                            "Be concise and actionable. Reference specific UI elements, "
                            "menus, or buttons you can see. No preamble."
                        ),
                    },
                ],
            }
        ],
    )

    Path(RESPONSE_FILE).write_text(response.content[0].text)


if __name__ == "__main__":
    main()
