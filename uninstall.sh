#!/usr/bin/env bash
# Removes PetHome.spoon and the marked block from ~/.hammerspoon/init.lua.
set -euo pipefail
HS_DIR="$HOME/.hammerspoon"
INIT="$HS_DIR/init.lua"

rm -rf -- "$HS_DIR/Spoons/PetHome.spoon"
if [[ -f "$INIT" ]]; then
  cp -- "$INIT" "$INIT.pethome-backup"
  sed -i '' '/^-- >>> PetHome >>>$/,/^-- <<< PetHome <<<$/d' "$INIT"
fi
echo "PetHome removed. Reload Hammerspoon to finish."
