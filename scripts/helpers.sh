#!/usr/bin/env bash
#
# tmux-marks: shared utility functions
#

# ---- Configuration ----

MARKS_OPTION_PREFIX="@marks-pane-"
MARKS_DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/tmux-marks"
MARKS_FILE="$MARKS_DATA_DIR/marks.tsv"
MARKS_DEBUG_LOG="/tmp/tmux-marks-debug.log"

get_tmux_option() {
    local option="$1"
    local default_value="$2"
    local value
    value=$(tmux show-option -gqv "$option" 2>/dev/null)
    if [ -z "$value" ]; then
        echo "$default_value"
    else
        echo "$value"
    fi
}

# ---- Debug Logging ----

debug_log() {
    local debug
    debug=$(get_tmux_option "@marks-debug" "off")
    if [ "$debug" = "on" ]; then
        echo "[$(date '+%H:%M:%S.%3N')] $*" >> "$MARKS_DEBUG_LOG"
    fi
}

# ---- Mark Storage (tmux global options) ----

set_mark_option() {
    local letter="$1"
    local value="$2"
    tmux set-option -g "${MARKS_OPTION_PREFIX}${letter}" "$value"
}

get_mark_option() {
    local letter="$1"
    tmux show-option -gqv "${MARKS_OPTION_PREFIX}${letter}" 2>/dev/null
}

delete_mark_option() {
    local letter="$1"
    tmux set-option -gu "${MARKS_OPTION_PREFIX}${letter}" 2>/dev/null || true
}

# Output: lines of "letter value" (sorted)
get_all_marks() {
    tmux show-options -g 2>/dev/null | \
        grep "^${MARKS_OPTION_PREFIX}" | \
        sed "s/^${MARKS_OPTION_PREFIX}//" | \
        while IFS= read -r line; do
            local letter="${line%% *}"
            local value="${line#* }"
            # Strip surrounding quotes
            value="${value%\"}"
            value="${value#\"}"
            echo "$letter $value"
        done | sort
}

# ---- Pane Validation ----

pane_exists() {
    local pane_id="$1"
    tmux list-panes -a -F '#{pane_id}' 2>/dev/null | grep -q "^${pane_id}$"
}

resolve_pane_address() {
    local pane_id="$1"
    tmux list-panes -a -F '#{pane_id} #{session_name}:#{window_index}.#{pane_index}' 2>/dev/null | \
        grep "^${pane_id} " | head -1 | awk '{print $2}'
}

# ---- Input Validation ----

validate_mark_letter() {
    local letter="$1"
    local allowed
    allowed=$(get_tmux_option "@marks-keys" "abcdefghijklmnopqrstuvwxyz")
    if [ ${#letter} -ne 1 ]; then
        return 1
    fi
    if [[ "$allowed" != *"$letter"* ]]; then
        return 1
    fi
    return 0
}

# ---- Display ----

display_message() {
    local message="$1"
    tmux display-message "$message" 2>/dev/null || true
}

# ---- Cross-Platform Utilities ----

file_age_seconds() {
    local file="$1"
    if [ ! -e "$file" ]; then
        echo "-1"
        return
    fi
    local now file_time
    now=$(date +%s)
    if [[ "$OSTYPE" == "darwin"* ]]; then
        file_time=$(stat -f %m "$file" 2>/dev/null || echo "0")
    else
        file_time=$(stat -c %Y "$file" 2>/dev/null || echo "0")
    fi
    echo $((now - file_time))
}
