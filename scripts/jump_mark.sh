#!/bin/sh
#
# tmux-marks: jump to a marked pane (hot path — no helpers sourced)
# Usage: jump_mark.sh <letter>
#
# Optimized for speed: 2 tmux calls in the success case
# (show-option + switch-client), no helpers.sh overhead.
#

VALUE=$(tmux show-option -gqv "@marks-pane-$1" 2>/dev/null)

# Mark not set
[ -z "$VALUE" ] && { tmux display-message "tmux-marks: mark '$1' not set" 2>/dev/null; exit 0; }

# Extract pane_id (everything before first |)
PANE_ID="${VALUE%%|*}"

# Try direct pane_id jump — handles cross-session
tmux switch-client -t "$PANE_ID" 2>/dev/null && exit 0
tmux select-pane -t "$PANE_ID" 2>/dev/null && exit 0

# Fallback: try stored session:window.pane address
ADDR=$(echo "$VALUE" | cut -d'|' -f2)
tmux switch-client -t "$ADDR" 2>/dev/null && exit 0

# Pane is gone — auto-cleanup
tmux set-option -gu "@marks-pane-$1" 2>/dev/null
tmux display-message "tmux-marks: mark '$1' cleaned up (pane gone)" 2>/dev/null
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
"$SCRIPT_DIR/persist_save.sh" >/dev/null 2>&1 &
exit 0
