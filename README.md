# claude-critter

A bar widget for the [Omarchy](https://omarchy.org) shell: the little pixel critter from Claude Code's welcome screen lives in your top bar and acts out what Claude Code is doing.

![The critter writing code across the bar while two subagent critters follow it](preview.png)

| Claude Code is…              | The critter…                                          |
|------------------------------|-------------------------------------------------------|
| not running                  | walks back to its bed in the bar and sleeps           |
| idle, waiting for a prompt   | wanders, looks around, sits, blinks, hops             |
| thinking                     | paces slowly, eyes up, with Claude's spinner          |
| reading (Read, Grep, web)    | walks slowly, eyes down                               |
| writing code (Edit, Write)   | walks right leaving fake code behind it, then eats it |
| running a command (Bash)     | sprints back and forth                                |
| using another tool           | trots about                                           |
| asking for permission        | faces you, waves and hops with a `!`                  |
| finished a turn              | does a little arms-up double hop                      |

Each subagent Claude Code starts pops out of the critter as a smaller critter in that agent's colour, the same colour Claude Code gives the agent in the terminal. The little ones don't write code: they think (pacing, with a spinner) or run around while their agent works, then run back into the big critter and vanish when it finishes. Agents that Claude Code leaves uncoloured (`general-purpose`, and built-ins such as Explore and Plan) get a colour no other running subagent is using. To give an agent a fixed colour in both places, set `color:` (red, blue, green, yellow, purple, orange, pink or cyan) in its agent definition.

It roams the whole bar, crosses the centre (clock, weather) through a pair of portals, and never covers the workspace numbers. Clicking it, or its bed, brings the Claude Code window to the front (while it stands on another widget, the click goes to that widget instead): the busiest session's, found through tmux, zellij or screen too, and the right window even when one terminal process owns several (ghostty, foot server, `kitty --single-instance`). If the window can't be found, it dims for a moment; asleep, it just opens its eyes. With reduced motion turned on, it stays in its bed.

## Requirements

- Omarchy with shell plugin support (the `omarchy plugin` command)
- [Claude Code](https://claude.com/claude-code)
- `jq` (used by the hook and the hook installer)

No other dependencies: nothing is downloaded, no packages are installed, no root access is needed.

## Install

1. Add the plugin and enable it on the bar (pick the `right` section when asked):

   ```bash
   omarchy plugin add https://github.com/airtzro/claude-critter --enable
   ```

2. Install the Claude Code hooks that tell the critter what Claude is doing:

   ```bash
   ~/.config/omarchy/plugins/airtzro.claude-critter/install-hooks.sh
   ```

   This step is opt-in: the plugin never edits your Claude Code settings on its own. It adds one async hook per event to `~/.claude/settings.json`. Your other hooks are not touched, and a backup of the file is saved next to it (`settings.json.bak.<timestamp>`).

3. Restart any Claude Code sessions that are already running so they load the hooks.

To choose exactly where the widget sits, enable it with a placement, for example:

```bash
omarchy plugin enable airtzro.claude-critter --section right --before <other-widget-id>
```

## Update

```bash
omarchy plugin update airtzro.claude-critter
```

If an update adds hook events, run `install-hooks.sh` again. It is safe to re-run: it replaces its own hooks and leaves the rest alone.

## Uninstall

```bash
~/.config/omarchy/plugins/airtzro.claude-critter/install-hooks.sh --remove
omarchy plugin remove airtzro.claude-critter
```

## How it works

- `claude-hook.sh` runs on Claude Code hook events and writes one word (the session's current mood) to `$XDG_RUNTIME_DIR/claude-critter/<session-id>`.
- Each running subagent gets its own file, `<session-id>.sub.<agent-id>`, holding its colour (from the `color:` in its agent definition) and its mood.
- `BarWidget.qml` checks once a second whether a `claude` process is running and reads those files. With several sessions open, the busiest mood wins.
- The fake code it writes takes its syntax colours from your current Omarchy theme.

## Troubleshooting

- **It sleeps while Claude Code is running:** check that the hooks are in `~/.claude/settings.json` (search for `claude-hook.sh`), then restart the session.
- **It's awake but never changes mood:** make sure `jq` is installed. The hook needs it to read the event data.

## License

[GPL-3.0](LICENSE).

claude-critter is a fan-made widget. It is not affiliated with or endorsed by Anthropic. Claude and Claude Code are trademarks of Anthropic.
