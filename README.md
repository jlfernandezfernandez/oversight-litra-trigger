# oversight-litra-trigger

Turn a Logitech Litra light on automatically whenever any webcam on your Mac
becomes active, driven by [OverSight](https://objective-see.org/products/oversight.html)
(Objective-See's open-source webcam/mic activity monitor).

Works with **any** camera — built-in, USB, or Continuity Camera — because
OverSight watches activity at the OS level, not per-app.

## How it works

OverSight can run an arbitrary executable every time a camera or microphone
turns on/off, passing it `-device camera|microphone -event on|off -process
PID -activeCount N`. This repo is that executable: a small bash wrapper that
reads those flags and toggles your Litra light via the
[`litra`](https://www.npmjs.com/package/litra) npm CLI.

It ignores microphone events and only acts on the camera.

## Why not use the official `litra-oversight` integration?

The official `litra-oversight` binary is currently broken by a commander.js
bug. This script replaces it with direct calls to `litra-on` / `litra-off`,
resolved through your own shell config (see below) — no hardcoded Node
version or install path.

## Requirements

- macOS
- [OverSight](https://objective-see.org/products/oversight.html) installed and running
- [Node.js](https://nodejs.org/)
- the [`litra`](https://www.npmjs.com/package/litra) npm package installed globally
- a Logitech Litra light connected over USB

## Installation

```bash
git clone https://github.com/<your-username>/oversight-litra-trigger.git
cd oversight-litra-trigger
npm install -g litra
./install.sh                 # copies the script to ~/bin by default
```

Then in **OverSight → Preferences**, enable the "execute action" option and
set the path to wherever it got installed, e.g.:

```
/Users/<you>/bin/litra-webcam-trigger
```

Make sure OverSight is configured to pass arguments to the executable — the
script relies on the `-device`/`-event` flags it sends.

Trigger your camera (FaceTime, Zoom, Photo Booth...) and check
`~/.litra-webcam.log` to confirm it's firing.

## Design note: how the script finds `node`/`litra-on` without hardcoding paths

**OverSight is a GUI app launched by `launchd`**, which gives child processes
a near-empty `PATH` — it does not inherit your shell's PATH (no Homebrew, no
asdf/nvm/fnm shims, nothing from `.zshrc`/`.bash_profile`). Since
`litra-on`/`litra-off` are Node scripts with a `#!/usr/bin/env node` shebang,
running them directly fails with `env: node: No such file or directory`.

Rather than guessing install locations, the script runs the command through
a login+interactive instance of your own shell:

```bash
TERM=dumb "${SHELL:-/bin/zsh}" -i -l -c "litra-$event"
```

That's the same thing as opening a new terminal: it sources
`.zshrc`/`.zprofile` (or `.bashrc`/`.bash_profile` for bash users) and
therefore picks up whatever PATH you've already configured — Homebrew, asdf,
nvm, fnm, a custom prefix, anything — with zero setup in this repo.
`TERM=dumb` just silences `tput`/prompt-theme warnings some rc files print
when there's no real terminal attached.

## Troubleshooting

### Log shows `device=camera event=on` but the light doesn't turn on, with `ERROR litra-on failed or not found in your shell's PATH`

This means even your login shell's PATH doesn't resolve `litra-on`/`litra-off`.
Confirm it's installed and visible from a fresh terminal:

```bash
npm ls -g litra
which litra-on
```

If `which litra-on` works in a terminal but the script still fails, check
that `$SHELL` is set correctly and that your rc files don't `exit`/early-return
in non-interactive contexts before setting PATH.

### Nothing in the log at all

OverSight isn't calling the script. Double-check the executable path in
OverSight's preferences, that "execute action" is enabled, and that the file
is executable (`chmod +x`).

## License

MIT — see [LICENSE](LICENSE).
