#!/usr/bin/env bash
# PetHome installer — copies the Spoon into ~/.hammerspoon and adds a small,
# clearly marked block to ~/.hammerspoon/init.lua. No sudo, no downloads.
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "PetHome only runs on macOS." >&2
  exit 1
fi

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/PetHome.spoon"
HS_DIR="$HOME/.hammerspoon"
SPOONS_DIR="$HS_DIR/Spoons"
DEST="$SPOONS_DIR/PetHome.spoon"
INIT="$HS_DIR/init.lua"
MARK_BEGIN="-- >>> PetHome >>>"

[[ -f "$SRC/init.lua" ]] || { echo "Run this script from the PetHome folder." >&2; exit 1; }

mkdir -p "$SPOONS_DIR"
if [[ -d "$DEST" ]]; then
  echo "Updating existing PetHome.spoon"
  rm -rf -- "$DEST"
fi
cp -R -- "$SRC" "$DEST"

touch "$INIT"
if grep -qF "$MARK_BEGIN" "$INIT"; then
  echo "PetHome block already present in $INIT — your settings were left untouched."
else
  cp -- "$INIT" "$INIT.pethome-backup"
  cat >> "$INIT" <<'LUA'

-- >>> PetHome >>>
hs.loadSpoon("PetHome")
-- Personalize here (see README):
-- spoon.PetHome.idleSeconds = 30
-- spoon.PetHome.basketWidth = 180
-- spoon.PetHome.basketImage = os.getenv("HOME") .. "/.hammerspoon/my-basket.png"
spoon.PetHome:bindHotkeys({
  setHome   = { { "ctrl", "alt", "cmd" }, "H" },
  goHome    = { { "ctrl", "alt", "cmd" }, "G" },
  resetHome = { { "ctrl", "alt", "cmd" }, "R" },
  toggle    = { { "ctrl", "alt", "cmd" }, "P" },
})
spoon.PetHome:start()
-- <<< PetHome <<<
LUA
  echo "Added PetHome to $INIT (backup: $INIT.pethome-backup)"
fi

echo
echo "Done! Next steps:"
echo "  1. Open Hammerspoon and allow Accessibility access when asked."
echo "  2. Click the Hammerspoon menu bar icon → Reload Config."
echo "  3. Drag your pet to where it should live and press ⌃⌥⌘H."
