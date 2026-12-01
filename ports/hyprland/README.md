# claude-critter for Hyprland (any distro)

The Omarchy plugin lives in Omarchy's own bar. This port runs **without Omarchy**: Arch, Fedora, NixOS, openSUSE, or anything else running **Hyprland**, whatever bar you use (waybar, ...).

It is a small [Quickshell](https://quickshell.org) program that lays a transparent, click-through strip over the top of each screen, right on top of your bar, and the critter lives there. It acts the same way: moods, fake code trail, subagent critters, portals over the clock, and click-to-focus.

## Requirements
- Hyprland. Any version works: click-to-focus handles both the new Lua dispatch (0.56+) and the classic `focuswindow`.
- Quickshell 0.2 or later, `jq`
- Claude Code

## Install
```bash
git clone https://github.com/airtzro/claude-critter
claude-critter/ports/hyprland/install.sh
```
This writes `~/.config/claude-critter/config.json` and adds the Claude Code hooks (shared with the Omarchy version). It then prints the `exec-once` line for `hyprland.conf`. Restart any running Claude Code sessions afterwards.

## Fitting it to your bar
The critter can't see your bar's widgets, so you tell it where things are in `~/.config/claude-critter/config.json`. Changes apply live.

| key | what |
|---|---|
| `barHeight` | your bar's height in px (the critter is centred in it) |
| `position` / `offsetY` | `top` or `bottom`, plus the bar's margin from the edge |
| `homeFromRight` | where its 36px bed sits: px from the bed's right edge to the right of the screen. Leave that spot of your bar empty, e.g. with a waybar spacer (below) |
| `leftMargin` | it never walks left of this (keep it off your workspace numbers) |
| `centerGap` | width of your centred clock module; it crosses that zone through portals. `0` = no portals |
| `clickCritter` | `true` makes the roaming critter itself clickable; by default only the bed is, so it never steals clicks from your bar |
| `screens` | monitor names to show it on, `[]` = all |
| `layer` | `top` (default) or `overlay` if your bar draws over it |
| `themeFile` | syntax colours for its code: a `colors.toml` or JSON palette. Default: pywal's `~/.cache/wal/colors.json` if present |
| `foreground`, `urgent` | the "z" and "!" colours |

A waybar spacer for the bed:
```jsonc
"modules-right": ["custom/critter-bed", "pulseaudio", ...],
"custom/critter-bed": { "format": "      ", "tooltip": false }
```
Then set `homeFromRight` to the distance from that spacer's right edge to the right of the screen.

## Uninstall
`ports/hyprland/install.sh --remove`, then delete the `exec-once` line and `~/.config/claude-critter/`.

## Known limits
- Positions are set by hand, not measured from the bar.
- No tooltip on the bed.
