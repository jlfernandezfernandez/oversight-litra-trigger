# oversight-litra-trigger

Turn a Logitech Litra light on automatically whenever any webcam on your Mac
becomes active, driven by [OverSight](https://objective-see.org/products/oversight.html)
(Objective-See's webcam/mic activity monitor).

Works with **any** camera — built-in, USB, or Continuity Camera — because
OverSight watches activity at the OS level, not per-app.

> **macOS only.** OverSight is a macOS-only app (it uses native macOS
> frameworks to watch the camera/mic), so this integration only works on a
> Mac. The Litra hardware and the `litra` npm package are cross-platform, but
> the trigger depends on OverSight.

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
resolved through your own shell config (see [Design note](#design-note)) — no
hardcoded Node version or install path.

## Requirements

- macOS
- [OverSight](https://objective-see.org/products/oversight.html)
- [Node.js](https://nodejs.org/) (any install method: Homebrew, asdf, nvm, fnm, …)
- the [`litra`](https://www.npmjs.com/package/litra) npm package installed globally
- a Logitech Litra light connected over USB

The installer will offer to install OverSight and the `litra` CLI for you if
they're missing.

## Installation

```bash
git clone https://github.com/jlfernandezfernandez/oversight-litra-trigger.git
cd oversight-litra-trigger
./install.sh --configure
```

`install.sh` will:

1. install the script to `~/bin` (override with `LITRA_TRIGGER_DIR=...`),
2. install OverSight via `brew install --cask oversight` if it's missing,
3. install the `litra` CLI via `npm install -g litra` if it's missing,
4. with `--configure`, point OverSight at the script automatically (sets
   `executeAction`, `executeActionArgs`, and `executePath`, then restarts
   OverSight).

Without `--configure`, do it manually in **OverSight → Preferences**: enable
"execute action", enable passing arguments, and set the path to the installed
script (the installer prints the exact path).

Then trigger your camera (FaceTime, Zoom, Photo Booth…) and check
`~/.litra-webcam.log` to confirm it's firing.

## <a name="design-note"></a>Design note: surviving macOS / Node upgrades

The whole point of this wrapper is to **not break** when you update macOS,
update Node, or switch how Node is installed.

**The problem:** OverSight is a GUI app launched by `launchd`, which gives
child processes a near-empty `PATH` — it does *not* inherit your shell's PATH
(no Homebrew, no asdf/nvm/fnm shims, nothing from `.zshrc`/`.bash_profile`).
Since `litra-on`/`litra-off` are Node scripts with a `#!/usr/bin/env node`
shebang, running them directly fails with `env: node: No such file or
directory`.

**The fix:** instead of hardcoding install locations (which rot the moment a
version bumps or you switch tools), the script runs the command through a
login+interactive instance of *your own shell*:

```bash
TERM=dumb "$(user_login_shell)" -i -l -c "litra-$event"
```

That's the same as opening a new terminal: it sources `.zshrc`/`.zprofile`
(or `.bashrc`/`.bash_profile`) and inherits whatever PATH you already have —
Homebrew, asdf, nvm, fnm, a custom prefix, anything. Nothing in this repo
encodes a path or a version, so it keeps working as your environment evolves.
`user_login_shell` resolves `$SHELL`, falling back to the account's configured
shell (via `dscl`) and finally to zsh. `TERM=dumb` silences `tput`/prompt
warnings some rc files print when no terminal is attached.

(Trade-off: each camera event spawns a short-lived login shell — negligible
for something as infrequent as turning a webcam on/off, and the price of being
completely install-method-agnostic.)

## Troubleshooting

### Log shows `device=camera event=on` but the light doesn't turn on, with `ERROR litra-on failed or not found in your shell's PATH`

Even your login shell's PATH doesn't resolve `litra-on`/`litra-off`. Confirm
it's installed and visible from a fresh terminal:

```bash
npm ls -g litra
which litra-on
```

If `which litra-on` works in a terminal but the script still fails, check that
`$SHELL` is set correctly and that your rc files don't `exit`/early-return in
non-interactive contexts before setting PATH.

### Nothing in the log at all

OverSight isn't calling the script. Re-run `./install.sh --configure`, or
double-check in OverSight's preferences that the executable path is correct,
"execute action" is enabled, and the file is executable (`chmod +x`).

## License

MIT — see [LICENSE](LICENSE).
