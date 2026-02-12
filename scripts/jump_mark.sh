#!/usr/bin/env bash
#
# tmux-marks: jump to a marked pane
# Usage: jump_mark.sh <letter>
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

VALUE="$(get_mark_option "$LETTER")"

if [ -z "$VALUE" ]; then
    display_message "tmux-marks: mark '$LETTER' not set"
    exit 0
fi

# Parse: pane_id|session:window.pane|window_name|pane_path
PANE_ID="${VALUE%%|*}"

debug_log "Jump to mark '$LETTER' -> pane $PANE_ID"

# Strategy 1: direct pane_id jump (most reliable, works cross-session)
if pane_exists "$PANE_ID"; then
    tmux switch-client -t "$PANE_ID" 2>/dev/null || \
        tmux select-pane -t "$PANE_ID" 2>/dev/null || true
    exit 0
fi

# Strategy 2: try stored address as fallback
STORED_ADDRESS="$(echo "$VALUE" | cut -d'|' -f2)"
if tmux switch-client -t "$STORED_ADDRESS" 2>/dev/null; then
    exit 0
fi

# Pane is gone
display_message "tmux-marks: mark '$LETTER' pane gone (was ${STORED_ADDRESS})"

# Auto-cleanup stale mark
CLEANUP=$(get_tmux_option "@marks-auto-cleanup" "on")
if [ "$CLEANUP" = "on" ]; then
    delete_mark_option "$LETTER"
    debug_log "Auto-cleaned stale mark '$LETTER'"

    PERSIST=$(get_tmux_option "@marks-persist" "on")
    if [ "$PERSIST" = "on" ]; then
        "$SCRIPT_DIR/persist_save.sh" &
    fi
fi

exit 0
