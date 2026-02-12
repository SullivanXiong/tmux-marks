#!/usr/bin/env bash
#
# tmux-marks: Vim-style pane marks for tmux
# Main TPM entry point
#
set -euo pipefail

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$CURRENT_DIR/scripts/helpers.sh"

SEGMENT="$CURRENT_DIR/scripts/marks_segment.sh"

# ---- Read user configuration ----

MARK_KEY=$(get_tmux_option "@marks-set-key" "m")
JUMP_KEY=$(get_tmux_option "@marks-jump-key" '`')
LIST_KEY=$(get_tmux_option "@marks-list-key" "M")
DELETE_KEY=$(get_tmux_option "@marks-delete-key" "C-m")
PERSIST=$(get_tmux_option "@marks-persist" "on")

# ---- Register keybindings ----

# Set mark: prefix + m, then single keypress for letter
tmux bind-key "$MARK_KEY" command-prompt -1 -p "(mark)" \
    "run-shell '$CURRENT_DIR/scripts/set_mark.sh \"%%\"'"

# Jump to mark: prefix + ', then single keypress for letter
tmux bind-key "$JUMP_KEY" command-prompt -1 -p "(jump)" \
    "run-shell '$CURRENT_DIR/scripts/jump_mark.sh \"%%\"'"

# List marks: prefix + M
tmux bind-key "$LIST_KEY" run-shell "$CURRENT_DIR/scripts/list_marks.sh"

# Delete mark: prefix + C-m, then single keypress for letter
tmux bind-key "$DELETE_KEY" command-prompt -1 -p "(del mark)" \
    "run-shell '$CURRENT_DIR/scripts/delete_mark.sh \"%%\"'"

# ---- Inject marks segment into window-status-format ----

SEGMENT_INACTIVE="#($SEGMENT '#{window_id}' inactive)"
SEGMENT_ACTIVE="#($SEGMENT '#{window_id}' active)"

inject_before_window_name() {
    local fmt="$1"
    local insert="$2"

    # Avoid double-inject
    if [[ "$fmt" == *"marks_segment.sh"* ]]; then
        echo "$fmt"
        return
    fi

    if [[ "$fmt" == *"#W"* ]]; then
        echo "${fmt/\#W/${insert}#W}"
        return
    fi

    if [[ "$fmt" == *"#{window_name}"* ]]; then
        echo "$fmt" | sed "s|#{window_name}|${insert}#{window_name}|"
        return
    fi

    # Fallback: append
    echo "${fmt}${insert}"
}

fmt="$(tmux show-option -gqv window-status-format)"
cur="$(tmux show-option -gqv window-status-current-format)"

new_fmt="$(inject_before_window_name "$fmt" "${SEGMENT_INACTIVE} ")"
new_cur="$(inject_before_window_name "$cur" "${SEGMENT_ACTIVE} ")"

tmux set-option -gq window-status-format "$new_fmt"
tmux set-option -gq window-status-current-format "$new_cur"

# ---- Load persisted marks on startup ----

if [ "$PERSIST" = "on" ]; then
    "$CURRENT_DIR/scripts/persist_load.sh" &
fi

debug_log "tmux-marks initialized (mark=$MARK_KEY jump=$JUMP_KEY list=$LIST_KEY delete=$DELETE_KEY)"
