# slayz.claude-code — Claude Code bar critter

An Omarchy shell bar widget: the pixel Claude Code critter roams the top bar and acts out what Claude Code is doing (thinking, typing, reading, running, waiting), and sleeps when no session runs.

## Install on another machine

```bash
omarchy plugin add <this-repo-url> --enable     # pick section "right"
~/.config/omarchy/plugins/slayz.claude-code/install-hooks.sh
```

To put it just before the Agents widget, as on the desktop:

```bash
omarchy plugin enable slayz.claude-code --section right --before slayz.agents
```

Restart any running Claude Code sessions so they load the hooks.

## Update

```bash
omarchy plugin update slayz.claude-code
```

If a new version adds hook events, re-run `install-hooks.sh`. It is idempotent.

## Uninstall

```bash
~/.config/omarchy/plugins/slayz.claude-code/install-hooks.sh --remove
omarchy plugin remove slayz.claude-code
```

## Requirements

`jq`, Omarchy shell with plugin support, Claude Code.
