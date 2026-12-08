# Security Policy

## Design principles

PetHome is intentionally tiny so it can be audited in a few minutes:

- **No network access.** The code never opens a connection, downloads anything or sends telemetry.
- **No shell commands.** The Lua code does not call `hs.execute`, `os.execute`, `io.popen` or similar.
- **Least privilege.** It only reads the *position and size* of small windows belonging to the apps in `appNames` and moves them. It never reads window contents, keystrokes or screen pixels.
- **Minimal data.** The only thing stored is the home position (two numbers) in Hammerspoon's local settings.
- **Validated config.** All numeric settings are clamped to safe ranges; the pet is always kept on-screen.
- **Transparent installer.** `install.sh` uses no `sudo`, downloads nothing, only writes inside `~/.hammerspoon`, and backs up your `init.lua` before changing it.

## Install safely

- Install Hammerspoon only from its official site or Homebrew.
- Read `install.sh` before running it — it is ~50 lines.
- Never pipe a script from the internet straight into your shell.

## Reporting a vulnerability

Please use GitHub's **private vulnerability reporting** ("Security" tab → "Report a vulnerability") instead of a public issue. You will get a response as soon as possible.
