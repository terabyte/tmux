#!/bin/sh

PATH=/bin:/usr/bin
TERM=screen

[ -z "$TEST_TMUX" ] && TEST_TMUX=$(readlink -f ../tmux)
TMUX="$TEST_TMUX -f/dev/null -Ltest"
$TMUX kill-server 2>/dev/null

$TMUX new -d -x40 -y10 \
      "cat copy-mode-test.txt; printf '\e[9;15H'; cat" || exit 1
$TMUX set -g window-size manual || exit 1

# Enter copy mode and go to the first column of the first row.
$TMUX set-window-option -g mode-keys vi

# Test default joinmode (NEWLINE): normal newline-separated copy.
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-down
$TMUX send-keys -X end-of-line
$TMUX send-keys -X copy-selection-and-cancel
EXPECTED="$(printf "A line of words\n\tIndented line")"
[ "$($TMUX show-buffer)" = "$EXPECTED" ] || exit 1

# Test joinmode=NONE (cycle once from NEWLINE): lines joined with nothing.
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X change-joinmode
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-down
$TMUX send-keys -X end-of-line
$TMUX send-keys -X copy-selection-and-cancel
EXPECTED="$(printf "A line of words\tIndented line")"
[ "$($TMUX show-buffer)" = "$EXPECTED" ] || exit 1

# Test joinmode=SPACE (cycle twice): lines joined with space.
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X change-joinmode
$TMUX send-keys -X change-joinmode
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-down
$TMUX send-keys -X end-of-line
$TMUX send-keys -X copy-selection-and-cancel
EXPECTED="$(printf "A line of words \tIndented line")"
[ "$($TMUX show-buffer)" = "$EXPECTED" ] || exit 1

# Test joinmode=COMMA (cycle three times): lines joined with comma.
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X change-joinmode
$TMUX send-keys -X change-joinmode
$TMUX send-keys -X change-joinmode
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-down
$TMUX send-keys -X end-of-line
$TMUX send-keys -X copy-selection-and-cancel
EXPECTED="$(printf "A line of words,\tIndented line")"
[ "$($TMUX show-buffer)" = "$EXPECTED" ] || exit 1

$TMUX kill-server 2>/dev/null
exit 0
