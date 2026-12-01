#!/bin/sh
# Bring the Claude Code window to the front (clicking the critter's bed runs
# this).
#
# Picks the busiest live session (same ranking as the bar: waiting first),
# newest on a tie, and finds the terminal window it is shown in:
#   - plain terminal: walk up from the `claude` pid to the process that owns
#     a Hyprland window;
#   - tmux / zellij / screen: the multiplexer's server has no window, so the
#     walk starts from its attached clients instead (tmux also switches to
#     the session's window and pane);
#   - a terminal running all its windows in one process (ghostty, foot
#     server, kitty --single-instance): the session's tty briefly gets a
#     unique title to tell which of that process's windows is the one, then
#     its title is put back.
# Exits 0 once it focused a window, 1 when no live session has one (the
# widget then gives a "nothing to focus" nudge).

dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/claude-critter"
[ -d "$dir" ] || exit 1
command -v hyprctl >/dev/null && command -v jq >/dev/null || exit 1

rank() {
  case "$1" in
    waiting) echo 0 ;; typing) echo 1 ;; running) echo 2 ;; reading) echo 3 ;;
    working) echo 4 ;; thinking) echo 5 ;; done) echo 6 ;; *) echo 7 ;;
  esac
}

# The parent pid. Read from status, not stat: in stat the process name comes
# first and may contain spaces (tmux's server is "tmux: server").
ppid_of() { awk '/^PPid:/ { print $2; exit }' "/proc/$1/status" 2>/dev/null; }

# One variable from a process's environment.
env_of() {
  tr '\0' '\n' <"/proc/$1/environ" 2>/dev/null | sed -n "s/^$2=//p" | head -n1
}

# The terminal device a process draws on (its stdin, else stdout/stderr).
tty_of() {
  for fd in 0 1 2; do
    t=$(readlink "/proc/$1/fd/$fd" 2>/dev/null)
    case "$t" in /dev/pts/[0-9]*) echo "$t"; return ;; esac
  done
}

clients=$(hyprctl clients -j 2>/dev/null) || exit 1

# Bring window $1 forward the way the dock does: one minimized from the dock
# comes back to the current workspace first, then it is focused and raised.
# Fails when Hyprland didn't focus it.
#
# Hyprland 0.56+ takes Lua dispatches (hl.dsp.*); older releases, which most
# distros still ship, take the classic `dispatch focuswindow address:...`.
# The Lua form is tried first and the classic one if it isn't understood.
focus() {
  target="window = \"address:$1\""
  ws=$(printf '%s' "$clients" | jq -r --arg a "$1" \
    'map(select(.address == $a)) | .[0].workspace.name // ""')
  case "$ws" in special:*)
    # In a scratchpad / minimized special workspace: bring it to this one.
    cur=$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id // empty')
    if [ "$cur" -ge 1 ] 2>/dev/null; then
      [ "$(hyprctl dispatch "hl.dsp.window.move({ workspace = \"$cur\", $target })" 2>&1)" = ok ] ||
        hyprctl dispatch movetoworkspacesilent "$cur,address:$1" >/dev/null 2>&1
    fi
    ;;
  esac
  if [ "$(hyprctl dispatch "hl.dsp.focus({ $target })" 2>&1)" = ok ]; then
    hyprctl dispatch "hl.dsp.window.alter_zorder({ mode = \"top\", $target })" >/dev/null
    return 0
  fi
  [ "$(hyprctl dispatch focuswindow "address:$1" 2>&1)" = ok ] || return 1
  hyprctl dispatch alterzorder "top,address:$1" >/dev/null 2>&1
  return 0
}

# Windows of one pid, most recently focused first, one address per line.
windows_of() {
  printf '%s' "$clients" | jq -r --argjson p "$1" \
    'map(select(.pid == $p)) | sort_by(.focusHistoryID) | .[].address'
}

# Focus the window that process $1 (drawing on tty $2) is shown in.
focus_from() {
  pid=$1 tty=$2
  while [ -n "$pid" ] && [ "$pid" -gt 1 ] 2>/dev/null; do
    addrs=$(windows_of "$pid")
    if [ -n "$addrs" ]; then
      set -- $addrs
      if [ $# -gt 1 ] && [ -n "$tty" ] && [ -w "$tty" ]; then
        pick=$(tag_window "$tty" "$addrs")
        [ -n "$pick" ] && { focus "$pick"; return; }
      fi
      # One window, or the session's couldn't be told apart: the one used
      # most recently.
      focus "$1"
      return
    fi
    pid=$(ppid_of "$pid")
  done
  return 1
}

# Several windows share one terminal process: give the session's tty a
# unique title, see which of them takes it, then put its old title back.
# Prints the window's address, or nothing if the mark never showed up (then
# the tty keeps the mark until the program on it sets a title again, which
# Claude Code soon does; no other window's title is written onto it).
tag_window() {
  tty=$1 addrs=$2
  mark="claude-critter-$$-$(date +%s%N)"
  printf '\033]2;%s\007' "$mark" >"$tty" 2>/dev/null || return
  hit="" i=0
  while [ $i -lt 20 ]; do
    sleep 0.05
    hit=$(hyprctl clients -j 2>/dev/null | jq -r --arg m "$mark" \
      'map(select(.title == $m)) | .[0].address // empty')
    [ -n "$hit" ] && break
    i=$((i + 1))
  done
  [ -n "$hit" ] || return
  # The old title comes from the snapshot taken before the mark.
  old=$(printf '%s' "$clients" | jq -r --arg a "$hit" \
    'map(select(.address == $a)) | .[0].title // ""')
  printf '\033]2;%s\007' "$old" >"$tty" 2>/dev/null
  printf '%s\n' "$addrs" | grep -qxF "$hit" && echo "$hit"
}

# Focus the terminal of session process $1 (a live `claude`).
focus_session() {
  spid=$1

  tmux=$(env_of "$spid" TMUX)
  if [ -n "$tmux" ]; then
    command -v tmux >/dev/null || return 1
    sock=${tmux%%,*}
    pane=$(env_of "$spid" TMUX_PANE)
    [ -n "$pane" ] || return 1
    session=$(tmux -S "$sock" display-message -p -t "$pane" '#{session_id}' 2>/dev/null)
    [ -n "$session" ] || return 1
    # Its attached clients, most recently active first.
    list=$(tmux -S "$sock" list-clients -t "$session" \
      -F '#{client_activity} #{client_pid} #{client_tty}' 2>/dev/null | sort -rn)
    [ -n "$list" ] || return 1
    # Switch the tmux view only once a window really came forward, so a
    # failed click doesn't move it under someone attached elsewhere (ssh).
    while read -r _ cpid ctty; do
      if focus_from "$cpid" "$ctty"; then
        tmux -S "$sock" select-window -t "$pane" \; select-pane -t "$pane" 2>/dev/null
        return 0
      fi
    done <<EOF
$list
EOF
    return 1
  fi

  zj=$(env_of "$spid" ZELLIJ_SESSION_NAME)
  sty=$(env_of "$spid" STY)
  if [ -n "$zj" ] || [ -n "$sty" ]; then
    if [ -n "$zj" ]; then name=$zj comm=zellij server=""
    else name=${sty#*.} comm=screen server=${sty%%.*}
    fi
    # The multiplexer's client processes (not its server): the ones naming
    # this session as a whole argument first, then the ones naming no
    # session (e.g. a plain `zellij`); clients naming another session are
    # skipped. Best effort: neither tool says which session an unnamed
    # client shows.
    list=$(for c in $(pgrep -x "$comm"); do
      [ "$c" = "$server" ] && continue
      args=$(tr '\0' '\n' <"/proc/$c/cmdline" 2>/dev/null | tail -n +2)
      printf '%s\n' "$args" | grep -qx -- '--server' && continue
      if printf '%s\n' "$args" | grep -qxF -- "$name" ||
         { [ -n "$sty" ] && printf '%s\n' "$args" | grep -qxF -- "$sty"; }; then echo "0 $c"
      elif printf '%s\n' "$args" | grep -qvE '^-'; then continue
      else echo "1 $c"
      fi
    done | sort -n)
    [ -n "$list" ] || return 1
    while read -r _ cpid; do
      focus_from "$cpid" "$(tty_of "$cpid")" && return 0
    done <<EOF
$list
EOF
    return 1
  fi

  focus_from "$spid" "$(tty_of "$spid")"
}

# One line per live session: "<rank> <mtime> <claude pid>", best first.
candidates=$(
  for p in "$dir"/*.pid; do
    [ -f "$p" ] || continue
    s=${p%.pid}
    pid=$(cat "$p" 2>/dev/null)
    case "$pid" in ''|*[!0-9]*) continue ;; esac
    [ "$(cat "/proc/$pid/comm" 2>/dev/null)" = claude ] || continue
    mood=$(cat "$s" 2>/dev/null)
    echo "$(rank "$mood") $(stat -c %Y "$s" 2>/dev/null || echo 0) $pid"
  done | sort -k1,1n -k2,2nr
)
[ -n "$candidates" ] || exit 1

while read -r _ _ cand; do
  focus_session "$cand" && exit 0
done <<EOF
$candidates
EOF
exit 1
