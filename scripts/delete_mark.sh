#!/usr/bin/env bash
#
# tmux-marks: delete a mark
# Usage: delete_mark.sh <letter>  (or "*" to delete all)
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

LETTER="${1:-}"

if [ -z "$LETTER" ]; then
    exit 0
fi

# Special: "*" deletes all marks
if [ "$LETTER" = "*" ]; then
    ALLOWED=$(get_tmux_option "@marks-keys" "abcdefghijklmnopqrstuvwxyz")
    for (( i=0; i<${#ALLOWED}; i++ )); do
        delete_mark_option "${ALLOWED:$i:1}"
    done
    display_message "tmux-marks: all marks deleted"
    debug_log "Deleted all marks"
else
    if ! validate_mark_letter "$LETTER"; then
        display_message "tmux-marks: invalid mark '$LETTER'"
        exit 0
    fi

    VALUE="$(get_mark_option "$LETTER")"
    if [ -z "$VALUE" ]; then
        display_message "tmux-marks: mark '$LETTER' not set"
        exit 0
    fi

    delete_mark_option "$LETTER"
    display_message "tmux-marks: mark '$LETTER' deleted"
    debug_log "Deleted mark '$LETTER'"
fi

PERSIST=$(get_tmux_option "@marks-persist" "on")
if [ "$PERSIST" = "on" ]; then
    "$SCRIPT_DIR/persist_save.sh" &
fi

exit 0
