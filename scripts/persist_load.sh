#!/usr/bin/env bash
#
# tmux-marks: load persisted marks from disk on startup
# Uses heuristic matching: session + window_name + path -> pane_id
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

PERSIST=$(get_tmux_option "@marks-persist" "on")
if [ "$PERSIST" != "on" ]; then
    exit 0
fi

if [ ! -f "$MARKS_FILE" ]; then
    debug_log "No persisted marks file at $MARKS_FILE"
    exit 0
fi

# Check file age
MAX_AGE=$(get_tmux_option "@marks-persist-max-age" "604800")
AGE=$(file_age_seconds "$MARKS_FILE")
if [ "$AGE" -gt "$MAX_AGE" ]; then
    debug_log "Persisted marks too old (${AGE}s > ${MAX_AGE}s), skipping"
    exit 0
fi

# Build lookup of current panes
# Key: session|window_name|path  Value: pane_id
ALL_PANES="$(tmux list-panes -a -F '#{pane_id}	#{session_name}	#{window_name}	#{pane_current_path}' 2>/dev/null)" || exit 0

RESTORED=0

while IFS=$'\t' read -r letter session window_name pane_path pane_cmd; do
    [ -z "$letter" ] && continue

    PANE_ID=""

    # Strategy 1: exact match (session + window_name + path)
    PANE_ID="$(echo "$ALL_PANES" | awk -F'\t' -v s="$session" -v w="$window_name" -v p="$pane_path" \
        '$2 == s && $3 == w && $4 == p { print $1; exit }')"

    # Strategy 2: match by path only (pane may have moved sessions)
    if [ -z "$PANE_ID" ]; then
        PANE_ID="$(echo "$ALL_PANES" | awk -F'\t' -v p="$pane_path" \
            '$4 == p { print $1; exit }')"
    fi

    if [ -n "$PANE_ID" ]; then
        SESSION_NOW="$(tmux display-message -t "$PANE_ID" -p '#{session_name}' 2>/dev/null || echo "")"
        WINDOW_NOW="$(tmux display-message -t "$PANE_ID" -p '#{window_index}' 2>/dev/null || echo "")"
        PANE_INDEX="$(tmux display-message -t "$PANE_ID" -p '#{pane_index}' 2>/dev/null || echo "")"
        WNAME_NOW="$(tmux display-message -t "$PANE_ID" -p '#{window_name}' 2>/dev/null || echo "")"
        PPATH_NOW="$(tmux display-message -t "$PANE_ID" -p '#{pane_current_path}' 2>/dev/null || echo "")"

        VALUE="${PANE_ID}|${SESSION_NOW}:${WINDOW_NOW}.${PANE_INDEX}|${WNAME_NOW}|${PPATH_NOW}"
        set_mark_option "$letter" "$VALUE"
        RESTORED=$((RESTORED + 1))
        debug_log "Restored mark '$letter' -> $PANE_ID"
    else
        debug_log "Could not restore mark '$letter' (session=$session window=$window_name path=$pane_path)"
    fi
done < "$MARKS_FILE"

debug_log "Restored $RESTORED marks from disk"

exit 0
