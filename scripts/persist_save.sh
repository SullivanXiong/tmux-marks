#!/usr/bin/env bash
#
# tmux-marks: save marks to disk for persistence across server restarts
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

PERSIST=$(get_tmux_option "@marks-persist" "on")
if [ "$PERSIST" != "on" ]; then
    exit 0
fi

mkdir -p "$MARKS_DATA_DIR"

TMP_FILE="$(mktemp "${MARKS_FILE}.tmp.XXXXXX")"

while IFS=' ' read -r letter value; do
    [ -z "$letter" ] && continue

    PANE_ID="${value%%|*}"

    # Only persist marks for panes that still exist
    if pane_exists "$PANE_ID"; then
        PANE_CMD="$(tmux display-message -t "$PANE_ID" -p '#{pane_current_command}' 2>/dev/null || echo "")"
        PANE_PATH="$(tmux display-message -t "$PANE_ID" -p '#{pane_current_path}' 2>/dev/null || echo "")"
        SESSION="$(tmux display-message -t "$PANE_ID" -p '#{session_name}' 2>/dev/null || echo "")"
        WINDOW_NAME="$(tmux display-message -t "$PANE_ID" -p '#{window_name}' 2>/dev/null || echo "")"

        # TSV: letter, session, window_name, pane_path, pane_command
        printf '%s\t%s\t%s\t%s\t%s\n' "$letter" "$SESSION" "$WINDOW_NAME" "$PANE_PATH" "$PANE_CMD" >> "$TMP_FILE"
    fi
done < <(get_all_marks)

mv "$TMP_FILE" "$MARKS_FILE"
debug_log "Persisted marks to $MARKS_FILE"

exit 0
