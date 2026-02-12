# tmux-marks

Vim-style pane marks for tmux. Mark panes with letter keys and jump to them instantly — across windows and sessions.

## Features

- **Set marks** on any pane with `prefix + m + {letter}` (like vim's `ma`)
- **Jump to marks** with `prefix + ' + {letter}` (like vim's `'a`)
- **Cross-session** jumps — marks work across all tmux sessions
- **Per-window status** — window tabs show which marks are in that window (`a:c:`)
- **Persistence** — marks survive tmux server restarts via heuristic pane matching
- **List all marks** in a popup table with `prefix + M`
- **Auto-cleanup** — stale marks (closed panes) are removed automatically

## Installation

### With [TPM](https://github.com/tmux-plugins/tpm)

Add to `~/.tmux.conf`:

```tmux
set -g @plugin 'SullivanXiong/tmux-marks'
```

Then press `prefix + I` to install.

### Manual

```bash
git clone https://github.com/SullivanXiong/tmux-marks ~/.tmux/plugins/tmux-marks
```

Add to `~/.tmux.conf`:

```tmux
run-shell ~/.tmux/plugins/tmux-marks/tmux-marks.tmux
```

## Usage

| Action | Default Binding | Description |
|--------|----------------|-------------|
| Set mark | `prefix + m`, then letter | Mark current pane with a letter (a-z) |
| Jump to mark | `` prefix + ` ``, then letter | Jump to the marked pane |
| List marks | `prefix + M` | Show all marks in a popup table |
| Delete mark | `prefix + C-m`, then letter | Delete a specific mark |

### Example workflow

1. Working in your editor: `prefix + m`, then `e` — marks this pane as `e`
2. Switch to a shell: `prefix + m`, then `s` — marks this pane as `s`
3. Now from anywhere: `` prefix + ` ``, then `e` — jumps back to your editor
4. Or: `` prefix + ` ``, then `s` — jumps to your shell

## Configuration

All options are set via tmux options in `~/.tmux.conf`:

```tmux
# Change keybindings
set -g @marks-set-key 'm'       # Key to set a mark (default: m)
set -g @marks-jump-key '`'      # Key to jump to a mark (default: `)
set -g @marks-list-key 'M'      # Key to list marks (default: M)
set -g @marks-delete-key 'C-m'  # Key to delete a mark (default: C-m)

# Restrict allowed mark letters (default: a-z)
set -g @marks-keys 'abcdefghijklmnopqrstuvwxyz'

# Persistence across server restarts (default: on)
set -g @marks-persist 'on'
set -g @marks-persist-max-age '604800'  # Max age in seconds (default: 7 days)

# Auto-delete marks when their pane is gone (default: on)
set -g @marks-auto-cleanup 'on'

# Use popup for mark listing, falls back to display-message (default: on)
set -g @marks-list-popup 'on'

# Status segment colors
set -g @marks-segment-style-active 'fg=white,bold'
set -g @marks-segment-style-inactive 'fg=colour244'

# Debug logging to /tmp/tmux-marks-debug.log (default: off)
set -g @marks-debug 'off'
```

## How it works

- Marks are stored as tmux global options (`@marks-pane-{letter}`) for instant access
- Each mark stores the pane ID (primary), plus session:window.pane address, window name, and path as metadata
- Jumping uses `tmux switch-client -t {pane_id}` which handles cross-session navigation
- The status segment is injected into `window-status-format` before `#W` (compatible with themes like Dracula)
- Persistence saves marks to `~/.local/share/tmux-marks/marks.tsv` and restores them on startup by matching session name, window name, and working directory

## Key binding conflicts

| Binding | tmux Default | Notes |
|---------|-------------|-------|
| `prefix + m` | `select-pane -m` (mark for swap) | Overridden — use `@marks-set-key` to remap |
| `prefix + M` | `select-pane -M` (unmark) | Overridden — use `@marks-list-key` to remap |
| `` prefix + ` `` | None (unbound by default) | Use `@marks-jump-key` to remap |

## Requirements

- tmux 3.0+ (3.2+ recommended for popup support)
- POSIX shell (bash 3.2+)
- No external dependencies

## License

MIT
