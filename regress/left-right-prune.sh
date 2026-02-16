#!/bin/sh

PATH=/bin:/usr/bin
TERM=screen

[ -z "$TEST_TMUX" ] && TEST_TMUX=$(readlink -f ../tmux)
TMUX="$TEST_TMUX -f/dev/null -Ltest"
$TMUX kill-server 2>/dev/null

$TMUX new -d -x40 -y10 \
      "cat copy-mode-test.txt; printf '\e[9;15H'; cat" || exit 1
$TMUX set -g window-size manual || exit 1

$TMUX set-window-option -g mode-keys vi

# Test left-prune on a single line.
# Line 1: "A line of words", prune at col 2 -> "line of words"
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X left-prune
$TMUX send-keys -X end-of-line
$TMUX send-keys -X copy-selection-and-cancel
EXPECTED="line of words"
[ "$($TMUX show-buffer)" = "$EXPECTED" ] || exit 1

# Test right-prune on a single line.
# Line 1: "A line of words", prune at col 5 -> "A line"
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X right-prune
$TMUX send-keys -X end-of-line
$TMUX send-keys -X copy-selection-and-cancel
EXPECTED="A line"
[ "$($TMUX show-buffer)" = "$EXPECTED" ] || exit 1

# Test both left-prune and right-prune on a single line.
# Line 1: "A line of words", prune cols 2-6 -> "line "
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X left-prune
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X right-prune
$TMUX send-keys -X end-of-line
$TMUX send-keys -X copy-selection-and-cancel
EXPECTED="line "
[ "$($TMUX show-buffer)" = "$EXPECTED" ] || exit 1

# Test left-prune across two non-tab lines.
# Line 3: "Another line..."
# Line 4: "... @nd then $ym_bols[]{}"
# Prune at col 4: "her line..." and "@nd then $ym_bols[]{}"
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X cursor-down
$TMUX send-keys -X cursor-down
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X cursor-right
$TMUX send-keys -X left-prune
$TMUX send-keys -X cursor-down
$TMUX send-keys -X end-of-line
$TMUX send-keys -X copy-selection-and-cancel
EXPECTED="$(printf "her line...\n@nd then \$ym_bols[]{}")"
[ "$($TMUX show-buffer)" = "$EXPECTED" ] || exit 1

$TMUX kill-server 2>/dev/null
exit 0
