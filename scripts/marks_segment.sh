#!/bin/sh
#
# tmux-marks: per-window status segment
# Outputs mark letters for panes in the given window (e.g., "a:b:")
# Called by tmux via #(...) in window-status-format
#
# Outputs plain text only — no #[color] codes — so it inherits
# the surrounding format's colors and doesn't break powerline themes.
#

WINDOW_ID="${1:-}"
[ -z "$WINDOW_ID" ] && exit 0

WINDOW_PANES="$(tmux list-panes -t "$WINDOW_ID" -F '#{pane_id}' 2>/dev/null)" || exit 0
[ -z "$WINDOW_PANES" ] && exit 0

# Collect mark letters whose pane_id is in this window
LETTERS="$(tmux show-options -g 2>/dev/null | grep '^@marks-pane-' | sed 's/^@marks-pane-//' | sort | while IFS=' ' read -r letter value; do
    [ -z "$letter" ] && continue
    value="${value%\"}"
    value="${value#\"}"
    pane_id="${value%%|*}"
    echo "$WINDOW_PANES" | grep -q "^${pane_id}$" && printf '%s' "$letter"
done)"

[ -n "$LETTERS" ] && printf '%s:' "$LETTERS"

exit 0
