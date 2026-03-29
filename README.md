# ClaudeWindow

macOS Finder toolbar app that opens a new [Warp](https://www.warp.dev/) terminal window and launches [Claude Code](https://docs.anthropic.com/en/docs/claude-code) at the current Finder directory.

Shows a native popup menu with three options:
- **New Session** — starts `claude`
- **New Session (Bypass Permissions)** — starts `claude --dangerously-skip-permissions`
- **Resume** — starts `claude --resume`

## Build & Install

```bash
./build.sh
```

Requires:
- macOS
- Xcode Command Line Tools (`xcode-select --install`)
- Warp terminal
- Claude Code CLI
- Python 3 with Pillow (`pip install Pillow`)

## Post-install

1. Add **ClaudeWindow** to: **System Settings → Privacy & Security → Accessibility** and toggle it on.
2. Launch ClaudeWindow and allow **Automation** access to Finder when prompted.

## How it works

ClaudeWindow is a native Swift app that runs as a background agent (no Dock icon). It shows a native popup menu at the mouse position, opens a new Warp window via the `warp://action/new_window` URL scheme, then types the selected command using CGEvent keystrokes.
