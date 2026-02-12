#!/usr/bin/env bash
#
# tmux-marks: set a mark on the current pane
# Usage: set_mark.sh <letter>
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

LETTER="${1:-}"

if [ -z "$LETTER" ]; then
    exit 0
fi

if ! validate_mark_letter "$LETTER"; then
    display_message "tmux-marks: invalid mark '$LETTER'"
    exit 0
fi

# Capture current pane info
PANE_ID="$(tmux display-message -p '#{pane_id}')"
SESSION="$(tmux display-message -p '#{session_name}')"
WINDOW="$(tmux display-message -p '#{window_index}')"
PANE_INDEX="$(tmux display-message -p '#{pane_index}')"
WINDOW_NAME="$(tmux display-message -p '#{window_name}')"
PANE_PATH="$(tmux display-message -p '#{pane_current_path}')"

# Store: pane_id|session:window.pane|window_name|pane_path
VALUE="${PANE_ID}|${SESSION}:${WINDOW}.${PANE_INDEX}|${WINDOW_NAME}|${PANE_PATH}"

set_mark_option "$LETTER" "$VALUE"
debug_log "Set mark '$LETTER' -> $VALUE"

# Auto-persist
PERSIST=$(get_tmux_option "@marks-persist" "on")
if [ "$PERSIST" = "on" ]; then
    "$SCRIPT_DIR/persist_save.sh" &
fi

display_message "mark $LETTER → ${SESSION}:${WINDOW}.${PANE_INDEX} (${WINDOW_NAME})"

exit 0
