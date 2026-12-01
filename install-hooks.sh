#!/bin/bash
# Wire the critter into Claude Code: add its hooks to ~/.claude/settings.json.
# Safe to re-run: earlier critter hooks are removed before the new ones go in,
# and every other hook (vault sync, claude-rpc, ...) is left alone.
#
#   ./install-hooks.sh            add or refresh the hooks
#   ./install-hooks.sh --remove   take them out again

set -euo pipefail

command -v jq >/dev/null || { echo "install-hooks: jq is required" >&2; exit 1; }

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
hook="$here/claude-hook.sh"
settings="$HOME/.claude/settings.json"
events=(SessionStart UserPromptSubmit PreToolUse PostToolUse PostToolUseFailure
        Notification Stop StopFailure SessionEnd)

chmod +x "$hook"
mkdir -p "$(dirname "$settings")"
[[ -s $settings ]] || echo '{}' >"$settings"
cp "$settings" "$settings.bak.$(date +%s)"

remove=false
[[ ${1:-} == --remove ]] && remove=true

events_json=$(printf '%s\n' "${events[@]}" | jq -R . | jq -s .)

tmp=$(mktemp "$settings.XXXXXX")
jq --arg hook "$hook" --argjson events "$events_json" --argjson remove "$remove" '
  def is_critter: (.command // "") | test("slayz\\.claude-code/claude-hook\\.sh");
  # 1. Drop every existing critter hook, then any entry or event left empty.
  .hooks = ((.hooks // {})
    | map_values(map(.hooks |= map(select(is_critter | not)))
                 | map(select((.hooks | length) > 0)))
    | with_entries(select((.value | length) > 0)))
  # 2. Add one fresh async hook per event.
  | if $remove then . else
      reduce $events[] as $e (.;
        .hooks[$e] += [{matcher: "", hooks: [{type: "command",
          command: "\($hook) \($e)", timeout: 5, async: true}]}])
    end
' "$settings" >"$tmp"
mv "$tmp" "$settings"

if $remove; then
  echo "Removed the critter hooks from $settings"
else
  echo "Added critter hooks for ${#events[@]} events to $settings"
  echo "Restart running Claude Code sessions so they pick them up."
fi
