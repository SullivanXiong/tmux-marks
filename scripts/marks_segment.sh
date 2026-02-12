#!/usr/bin/env bash
#
# tmux-marks: per-window status segment
# Outputs mark letters for panes in the given window (e.g., "a:c:")
# Called by tmux via #(...) in window-status-format
#
# Usage: marks_segment.sh <window_id> <active|inactive>
#

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

WINDOW_ID="${1:-}"
CONTEXT="${2:-inactive}"

if [ -z "$WINDOW_ID" ]; then
    exit 0
fi

# Get all pane IDs in this window
WINDOW_PANES="$(tmux list-panes -t "$WINDOW_ID" -F '#{pane_id}' 2>/dev/null)" || exit 0

if [ -z "$WINDOW_PANES" ]; then
    exit 0
fi

# Find which marks point to panes in this window
MARK_LETTERS=""
while IFS=' ' read -r letter value; do
    [ -z "$letter" ] && continue
    local_pane_id="${value%%|*}"
    if echo "$WINDOW_PANES" | grep -q "^${local_pane_id}$"; then
        if [ -n "$MARK_LETTERS" ]; then
            MARK_LETTERS+=":"
        fi
        MARK_LETTERS+="$letter"
    fi
done < <(get_all_marks)

# Output nothing if no marks in this window
if [ -z "$MARK_LETTERS" ]; then
    exit 0
fi

# Add trailing colon for clean visual separation from window name
MARK_LETTERS+=":"

# Apply color based on active/inactive context
STYLE_ACTIVE=$(get_tmux_option "@marks-segment-style-active" "fg=white,bold")
STYLE_INACTIVE=$(get_tmux_option "@marks-segment-style-inactive" "fg=colour244")

if [ "$CONTEXT" = "active" ]; then
    echo "#[${STYLE_ACTIVE}]${MARK_LETTERS}#[default]"
else
    echo "#[${STYLE_INACTIVE}]${MARK_LETTERS}#[default]"
fi

exit 0
