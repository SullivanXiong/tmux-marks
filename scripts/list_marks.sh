#!/usr/bin/env bash
#
# tmux-marks: list all marks
# Shows a popup table (tmux 3.2+) or display-message fallback
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/helpers.sh"

USE_POPUP=$(get_tmux_option "@marks-list-popup" "on")

build_marks_table() {
    local marks_found=0

    printf '%-5s %-7s %-20s %-15s %s\n' "Mark" "Pane" "Address" "Window" "Path"
    printf '%-5s %-7s %-20s %-15s %s\n' "----" "------" "-------" "------" "----"

    while IFS=' ' read -r letter value; do
        [ -z "$letter" ] && continue
        marks_found=1

        local pane_id="${value%%|*}"
        local rest="${value#*|}"
        local address="${rest%%|*}"
        rest="${rest#*|}"
        local window_name="${rest%%|*}"
        local pane_path="${rest#*|}"

        local status_char=" "
        if ! pane_exists "$pane_id"; then
            status_char="x"
        else
            local current_address
            current_address="$(resolve_pane_address "$pane_id")"
            if [ -n "$current_address" ] && [ "$current_address" != "$address" ]; then
                address="$current_address"
                status_char="~"
            fi
        fi

        local short_path="${pane_path/#$HOME/\~}"
        printf ' %s%s   %-7s %-20s %-15s %s\n' "$letter" "$status_char" "$pane_id" "$address" "$window_name" "$short_path"
    done < <(get_all_marks)

    if [ "$marks_found" -eq 0 ]; then
        echo ""
        echo "No marks set. Use prefix + m to set a mark."
    fi
}

TABLE="$(build_marks_table)"

if [ "$USE_POPUP" = "on" ]; then
    LINE_COUNT=$(echo "$TABLE" | wc -l | tr -d ' ')
    POPUP_HEIGHT=$(( LINE_COUNT + 4 ))
    [ "$POPUP_HEIGHT" -lt 8 ] && POPUP_HEIGHT=8
    [ "$POPUP_HEIGHT" -gt 30 ] && POPUP_HEIGHT=30

    # Try display-popup (tmux 3.2+), fall back to display-message
    if ! tmux display-popup -E -w 90 -h "$POPUP_HEIGHT" -T " Marks " \
        "echo '$TABLE'; echo ''; echo 'Press any key to close'; read -rsn1" 2>/dev/null; then
        display_message "$(echo "$TABLE" | head -3)"
    fi
else
    # Compact summary via display-message
    SUMMARY=""
    while IFS=' ' read -r letter value; do
        [ -z "$letter" ] && continue
        local pane_id="${value%%|*}"
        if pane_exists "$pane_id"; then
            SUMMARY+="$letter "
        else
            SUMMARY+="${letter}(x) "
        fi
    done < <(get_all_marks)

    if [ -z "$SUMMARY" ]; then
        display_message "tmux-marks: no marks set"
    else
        display_message "Marks: $SUMMARY"
    fi
fi

exit 0
