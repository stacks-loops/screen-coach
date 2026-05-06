-- Screen Coach: Cmd+X to analyze screen and get guidance
-- Floating dark window with AI-powered visual guidance

local screenCoach = {}
screenCoach.webview = nil
screenCoach.escapeHotkey = nil

local PYTHON = "/opt/homebrew/bin/python3"
-- Auto-detect script path relative to Hammerspoon config
local SCRIPT = hs.configdir .. "/screen-coach/analyze.py"
local SCREENSHOT = "/tmp/screen-coach.png"
local RESPONSE = "/tmp/screen-coach-response.txt"

-- Dismiss the coaching window
local function dismissCoach()
    if screenCoach.webview then
        screenCoach.webview:delete()
        screenCoach.webview = nil
    end
    if screenCoach.escapeHotkey then
        screenCoach.escapeHotkey:disable()
    end
end

-- Generate styled HTML for the webview
local function styledHTML(content, loading)
    local body = content
    if loading then
        body = '<div class="loading">Analyzing your screen...</div>'
    end
    return string.format([[
<!DOCTYPE html>
<html>
<head>
<style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    body {
        font-family: -apple-system, BlinkMacSystemFont, sans-serif;
        font-size: 14px;
        color: #e0e0e0;
        background: #1a1a1a;
        padding: 20px;
        line-height: 1.6;
        overflow-y: auto;
        height: 100vh;
    }
    .loading {
        color: #888;
        font-style: italic;
        padding-top: 40px;
        text-align: center;
        font-size: 15px;
    }
    .loading::after {
        content: '';
        animation: dots 1.5s infinite;
    }
    @keyframes dots {
        0%% { content: ''; }
        33%% { content: '.'; }
        66%% { content: '..'; }
        100%% { content: '...'; }
    }
    strong, b { color: #ffffff; }
    code {
        background: #2d2d2d;
        padding: 2px 6px;
        border-radius: 3px;
        font-family: 'SF Mono', Menlo, monospace;
        font-size: 13px;
    }
    pre {
        background: #2d2d2d;
        padding: 12px;
        border-radius: 6px;
        overflow-x: auto;
        margin: 8px 0;
    }
    pre code { background: none; padding: 0; }
    p, li { margin-bottom: 8px; }
    ol, ul { padding-left: 20px; }
    .dismiss-hint {
        position: fixed;
        bottom: 8px;
        right: 12px;
        font-size: 11px;
        color: #555;
    }
</style>
</head>
<body>
%s
<div class="dismiss-hint">esc to dismiss</div>
</body>
</html>
    ]], body)
end

-- Show the floating webview
local function showWebview(html)
    dismissCoach()

    local screen = hs.screen.mainScreen():frame()
    local width = 520
    local height = 420
    local x = screen.w - width - 20
    local y = 60

    local frame = hs.geometry.rect(x, y, width, height)

    screenCoach.webview = hs.webview.new(frame)
        :windowStyle({"utility", "nonactivating", "titled", "closable", "resizable"})
        :level(hs.drawing.windowLevels.floating)
        :darkMode(true)
        :allowTextEntry(false)
        :windowTitle("Screen Coach")
        :html(html)
        :show()

    -- Enable escape to dismiss
    if screenCoach.escapeHotkey then
        screenCoach.escapeHotkey:enable()
    end
end

-- Simple markdown-to-HTML conversion
local function markdownToHTML(text)
    local html = text
    -- Escape HTML entities first
    html = html:gsub("&", "&amp;")
    html = html:gsub("<", "&lt;")
    html = html:gsub(">", "&gt;")
    -- Code blocks (triple backtick)
    html = html:gsub("```(.-)```", "<pre><code>%1</code></pre>")
    -- Inline code
    html = html:gsub("`(.-)`", "<code>%1</code>")
    -- Bold
    html = html:gsub("%*%*(.-)%*%*", "<strong>%1</strong>")
    -- Numbered lists
    html = html:gsub("\n(%d+%.%s)", "\n<li>")
    -- Paragraphs (double newline)
    html = html:gsub("\n\n", "</p><p>")
    -- Single newlines to <br>
    html = html:gsub("\n", "<br>")
    -- Wrap in paragraph
    html = "<p>" .. html .. "</p>"
    return html
end

-- Main hotkey: Cmd+X
hs.hotkey.bind({"cmd"}, "X", function()
    -- Capture full screen silently
    hs.execute("screencapture -x " .. SCREENSHOT)

    -- Get frontmost app name
    local app = hs.application.frontmostApplication()
    local appName = app and app:name() or "Unknown"

    -- Show loading state
    showWebview(styledHTML("", true))

    -- Run analysis async
    local task = hs.task.new(PYTHON, function(exitCode, stdout, stderr)
        if exitCode == 0 then
            local f = io.open(RESPONSE, "r")
            if f then
                local response = f:read("*a")
                f:close()
                local htmlContent = markdownToHTML(response)
                showWebview(styledHTML(htmlContent, false))
            else
                showWebview(styledHTML("<p style='color:#ff6b6b'>Could not read response file.</p>", false))
            end
        else
            local errMsg = stderr or "Unknown error"
            showWebview(styledHTML("<p style='color:#ff6b6b'>Error: " .. errMsg .. "</p>", false))
        end
    end, {SCRIPT, appName})

    task:setEnvironment({
        ANTHROPIC_API_KEY = os.getenv("ANTHROPIC_API_KEY") or "",
        HOME = os.getenv("HOME") or "/tmp",
        PATH = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
    })

    task:start()
end)

-- Escape hotkey (only active when webview is showing)
screenCoach.escapeHotkey = hs.hotkey.new({}, "escape", function()
    dismissCoach()
end)

-- Notify that Screen Coach is loaded
hs.notify.new({title = "Screen Coach", informativeText = "Cmd+X to analyze screen"}):send()
