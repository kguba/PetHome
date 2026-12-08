<p align="center">
  <img src="PetHome.spoon/basket.png" width="260" alt="A cozy wicker pet basket">
</p>

<h1 align="center">PetHome 🧺</h1>

<p align="center">
  Your ChatGPT desktop pet wanders back to its basket when you leave it alone.
</p>

---

When you leave the floating pet from the ChatGPT desktop app alone for **30 seconds** (no hovering, no dragging), it walks back to its home spot on your Mac. A cozy basket sits there for it.

- 🏠 Pick the home spot with one hotkey. No coordinates to type.
- ⏱️ Choose the idle time, basket size and basket image (bring your own!).
- 🔒 No network, no telemetry, no shell commands. About 300 lines of readable Lua. See [Security](#-security).

> PetHome is a community project. It is **not affiliated with or endorsed by OpenAI.** "ChatGPT" is a trademark of OpenAI.

## Requirements

- macOS
- The [ChatGPT desktop app](https://chatgpt.com/download) with a pet visible (type `/pet` in the app)
- [Hammerspoon](https://www.hammerspoon.org), a free, open-source macOS automation tool

## Install (2 minutes)

**1. Install Hammerspoon.** Use Homebrew or the [official website](https://www.hammerspoon.org):

```bash
brew install --cask hammerspoon
```

Open it once. When macOS asks, allow it under **System Settings → Privacy & Security → Accessibility**. PetHome needs this to move the pet window.

**2. Install PetHome:**

```bash
git clone https://github.com/kguba/PetHome.git
cd PetHome
bash install.sh
```

The installer copies the Spoon to `~/.hammerspoon/Spoons/`. It also adds a clearly marked block to `~/.hammerspoon/init.lua` and backs up the old file first.

**3. Reload Hammerspoon.** Click the menu bar icon, then **Reload Config**.

**4. Set the home spot.** Drag your pet to where it should live and press **⌃⌥⌘H**. Done! 🎉

## Hotkeys

| Hotkey | Action |
|---|---|
| ⌃⌥⌘ **H** | Save the pet's current position as home |
| ⌃⌥⌘ **G** | Send the pet home now |
| ⌃⌥⌘ **R** | Reset home (bottom-right corner) |
| ⌃⌥⌘ **P** | Turn PetHome on/off |

## Personalize

Open `~/.hammerspoon/init.lua` and edit the PetHome block. Every setting is optional:

```lua
hs.loadSpoon("PetHome")

spoon.PetHome.idleSeconds  = 30      -- seconds alone before walking home (5–3600)
spoon.PetHome.walkSeconds  = 2.0     -- how long the walk takes
spoon.PetHome.basketWidth  = 180     -- basket size in points
spoon.PetHome.basketOffset = { x = 0, y = 10 }   -- nudge the basket
spoon.PetHome.showBasket   = true    -- false = no basket, just return home
spoon.PetHome.basketImage  = os.getenv("HOME") .. "/.hammerspoon/my-basket.png"

spoon.PetHome:start()
```

Reload Hammerspoon after any change.

**Your own basket:** any PNG with a transparent background works. A dog bed, a cushion, a tiny house… Save it as `~/.hammerspoon/my-basket.png` and set `basketImage` as shown above.

**Other hotkeys:** change the keys inside `bindHotkeys({...})`.

## How it works

Once per second, PetHome looks for a small window of the ChatGPT app (the floating pet). If the window hasn't moved and the mouse hasn't been over it for `idleSeconds`, PetHome smoothly glides it back home. If you grab the pet mid-walk, PetHome lets go immediately.

The pet's own sprite animation is controlled by ChatGPT, so the pet glides rather than plays a walking animation.

## Troubleshooting

- **"no pet window found":** make sure the pet is visible (`/pet` in ChatGPT) and Hammerspoon has Accessibility permission.
- **The wrong window moves:** lower `spoon.PetHome.maxPetSize` (default 400).
- **The basket is misplaced:** adjust `basketOffset`. The pet window may include its controls, so the window's bottom edge is not always the pet's feet.
- **Logs:** open the Hammerspoon Console from the menu bar.

## Uninstall

```bash
bash uninstall.sh
```

This removes the Spoon and the PetHome block from your `init.lua`, and backs up the file first.

## 🔒 Security

PetHome is built to be easy to audit:

- **No network access** and **no telemetry**.
- **No shell commands**: the Lua code never calls `hs.execute`, `os.execute` or `io.popen`.
- **Least privilege**: it reads only the position and size of small ChatGPT windows. It never reads their contents, your keystrokes or your screen.
- **Minimal data**: the only stored value is the home position, kept locally in Hammerspoon settings.
- **Safe installer**: no `sudo`, no downloads, writes only inside `~/.hammerspoon`, makes backups.

Please read `install.sh` before running it. As a rule, never pipe scripts from the internet into your shell. To report a vulnerability, see [SECURITY.md](SECURITY.md).

## Contributing

Issues and pull requests are welcome, for example new basket art, multi-monitor improvements or support for other pet apps. Please keep the "no network, no shell" principle.

## License

[MIT](LICENSE). This includes the bundled basket artwork.
