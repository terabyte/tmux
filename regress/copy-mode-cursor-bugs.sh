#!/bin/sh

# Regression tests for copy mode cursor positioning and end-of-line copy.

PATH=/bin:/usr/bin
TERM=screen

[ -z "$TEST_TMUX" ] && TEST_TMUX=$(readlink -f ../tmux)
TMUX="$TEST_TMUX -f/dev/null -Ltest"
$TMUX kill-server 2>/dev/null

# Use lines of different lengths to test cursor column preservation.
# Line 1 (row 0): "short" (5 chars)
# Line 2 (row 1): "a longer line here" (18 chars)
# Line 3 (row 2): "mid length" (10 chars)
$TMUX new -d -x40 -y10 \
      "printf 'short\na longer line here\nmid length\n'; printf '\e[4;12H'; cat" || exit 1
$TMUX set -g window-size manual || exit 1
$TMUX set-window-option -g mode-keys vi

# Wait for content to render.
sleep 0.3

# -------------------------------------------------------------------
# Test 1: cursor-up should preserve column when moving to shorter line.
# Start on row 1 col 10 ("l" in "line"), move up to row 0.
# Row 0 "short" has length 5, so cursor should clamp to col 5 (end).
# -------------------------------------------------------------------
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
# Move down to row 1.
$TMUX send-keys -X cursor-down
# Move right 10 times to col 10.
for i in 1 2 3 4 5 6 7 8 9 10; do
	$TMUX send-keys -X cursor-right
done
# Select from col 10, move up (should clamp to col 5 on "short").
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-up
$TMUX send-keys -X copy-selection
# In vi mode, selection is inclusive. Cursor on row 0 ends at col 5 (past
# last char of "short"), so row 0 contributes nothing. Row 1 from col 0
# to col 10 inclusive (vi +1) = "a longer li". Result: "\na longer li".
EXPECTED="$(printf '\na longer li')"
ACTUAL="$($TMUX show-buffer)"
[ "$ACTUAL" = "$EXPECTED" ] || { echo "Test 1 fail: expected '$EXPECTED' got '$ACTUAL'"; exit 1; }

# -------------------------------------------------------------------
# Test 2: cursor-up then cursor-down should restore original column.
# Start on row 1 col 10, go up to row 0 (clamps to 5), go back down.
# Column should restore to 10, not stay at 5.
# -------------------------------------------------------------------
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X cursor-down
for i in 1 2 3 4 5 6 7 8 9 10; do
	$TMUX send-keys -X cursor-right
done
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-up
$TMUX send-keys -X cursor-down
$TMUX send-keys -X copy-selection
# After up+down, cursor should be back at row 1 col 10.
# Selection from col 10 to col 10 in vi mode = "i" (single char at col 10).
EXPECTED="i"
ACTUAL="$($TMUX show-buffer)"
[ "$ACTUAL" = "$EXPECTED" ] || { echo "Test 2 fail: expected '$EXPECTED' got '$ACTUAL'"; exit 1; }

# -------------------------------------------------------------------
# Test 3: end-of-line copy should not include trailing newline.
# Select from col 0 on row 0 to end-of-line, copy. Should be "short".
# -------------------------------------------------------------------
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X begin-selection
$TMUX send-keys -X end-of-line
$TMUX send-keys -X copy-selection
EXPECTED="short"
ACTUAL="$($TMUX show-buffer)"
[ "$ACTUAL" = "$EXPECTED" ] || { echo "Test 3 fail: expected '$EXPECTED' got '$ACTUAL'"; exit 1; }

# -------------------------------------------------------------------
# Test 4: same test using start-or-copy-selection instead of
# begin-selection / copy-selection.
# -------------------------------------------------------------------
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X start-or-copy-selection
$TMUX send-keys -X end-of-line
$TMUX send-keys -X start-or-copy-selection
EXPECTED="short"
ACTUAL="$($TMUX show-buffer)"
[ "$ACTUAL" = "$EXPECTED" ] || { echo "Test 4 fail: expected '$EXPECTED' got '$ACTUAL'"; exit 1; }

# -------------------------------------------------------------------
# Test 5: cursor-up from end-of-line should not snap to column 0.
# This tests that lastcx/lastsx are properly initialized. Move to
# end-of-line on row 1, then cursor-up should clamp to end of "short"
# (col 5), not snap to col 0.
# -------------------------------------------------------------------
$TMUX copy-mode
$TMUX send-keys -X history-top
$TMUX send-keys -X start-of-line
$TMUX send-keys -X cursor-down
$TMUX send-keys -X end-of-line
# Now at end of row 1. Cursor-up should go to end of row 0 (col 5).
$TMUX send-keys -X begin-selection
$TMUX send-keys -X cursor-up
$TMUX send-keys -X copy-selection
# Cursor was at col 17 on row 1 (last char of "a longer line here").
# After cursor-up to row 0 ("short", length 5), should clamp to col 5.
# Selection from (row 0, col 5) to (row 1, col 17): row 0 contributes
# nothing past col 5, then "\n", then row 1 from col 0 to col 17
# inclusive (vi +1) = "a longer line here" (18 chars). Result: "\na longer line here".
EXPECTED="$(printf '\na longer line here')"
ACTUAL="$($TMUX show-buffer)"
[ "$ACTUAL" = "$EXPECTED" ] || { echo "Test 5 fail: expected '$EXPECTED' got '$ACTUAL'"; exit 1; }

$TMUX kill-server 2>/dev/null
exit 0
