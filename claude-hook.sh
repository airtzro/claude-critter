#!/bin/bash
# Claude Code hook -> mood file for the slayz.claude-code bar critter.
#
# Called as `claude-hook.sh <HookEvent>` with the hook's JSON on stdin. Each
# session gets one file in $XDG_RUNTIME_DIR/claude-critter/ holding a single
# word: idle, thinking, typing, reading, running, working, waiting or done.
# The bar widget reads them all and shows the busiest one.

event="${1:-}"
dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/claude-critter"
input=$(cat)

sid=$(jq -r '.session_id // empty' <<<"$input" 2>/dev/null)
[[ $sid =~ ^[A-Za-z0-9_-]{1,128}$ ]] || exit 0

mkdir -p "$dir" && chmod 700 "$dir" || exit 0
file="$dir/$sid"

case "$event" in
  SessionStart)
    find "$dir" -maxdepth 1 -type f -mmin +720 -delete 2>/dev/null
    state=idle
    ;;
  UserPromptSubmit | PostToolUse | PostToolUseFailure)
    state=thinking
    ;;
  PreToolUse)
    case "$(jq -r '.tool_name // ""' <<<"$input")" in
      Edit | Write | MultiEdit | NotebookEdit)
        state=typing
        # Writing code lasts longer than the tool call: Claude composes the
        # next edit while "thinking". The widget keeps coding for a while
        # after this stamp.
        printf 'wrote %s\n' "$(date +%s)" >"$file.wrote"
        ;;
      Read | Grep | Glob | WebFetch | WebSearch | ToolSearch) state=reading ;;
      Bash | Monitor) state=running ;;
      AskUserQuestion | ExitPlanMode) state=waiting ;;
      *) state=working ;;
    esac
    ;;
  Notification)
    # Only a prompt that needs the user; the "waiting for your input" nudge
    # after a quiet minute is just idling.
    type=$(jq -r '.notification_type // ""' <<<"$input")
    message=$(jq -r '.message // ""' <<<"$input")
    if [[ $type == permission_prompt || $type == elicitation_dialog || $message =~ [Pp]ermission ]]; then
      state=waiting
    else
      exit 0
    fi
    ;;
  Stop) state=done ;;
  StopFailure) state=idle ;;
  SessionEnd)
    rm -f "$file" "$file.wrote"
    exit 0
    ;;
  *) exit 0 ;;
esac

printf '%s\n' "$state" >"$file.tmp" && mv -f "$file.tmp" "$file"
exit 0
