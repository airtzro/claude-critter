#!/bin/bash
# Set up claude-critter on a Hyprland desktop without Omarchy (any distro).
#   ./install.sh            check deps, write a config, install the hooks
#   ./install.sh --remove   take the hooks out again (config is kept)
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
repo=$(cd "$here/../.." && pwd)
conf_dir="${XDG_CONFIG_HOME:-$HOME/.config}/claude-critter"

if [[ ${1:-} == --remove ]]; then
  "$repo/install-hooks.sh" --remove
  echo "Also remove the exec-once line from your Hyprland config."
  exit 0
fi

missing=()
for cmd in quickshell jq hyprctl; do command -v "$cmd" >/dev/null || missing+=("$cmd"); done
if ((${#missing[@]})); then
  echo "Missing: ${missing[*]}" >&2
  echo "  Arch:    sudo pacman -S jq, plus quickshell (official repos or the AUR, see quickshell.org)" >&2
  echo "  Fedora:  sudo dnf copr enable errornointernet/quickshell && sudo dnf install quickshell jq" >&2
  echo "  NixOS:   add pkgs.quickshell and pkgs.jq" >&2
  exit 1
fi

chmod +x "$here/focus-claude.sh" "$repo/claude-hook.sh" "$repo/install-hooks.sh"
mkdir -p "$conf_dir"
if [[ ! -f $conf_dir/config.json ]]; then
  cp "$here/config.example.json" "$conf_dir/config.json"
  echo "Wrote $conf_dir/config.json (tune barHeight, homeFromRight, leftMargin, centerGap)"
fi

"$repo/install-hooks.sh"

cat <<MSG

Start it now:
  quickshell -p "$here/shell.qml" &
Start it with Hyprland, in ~/.config/hypr/hyprland.conf:
  exec-once = quickshell -p "$here/shell.qml"
MSG
