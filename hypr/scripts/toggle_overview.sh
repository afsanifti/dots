#!/usr/bin/env bash
FIFO="/tmp/qs_overview_fifo"
USED_FILE="/tmp/qs_super_used"
[ -p "$FIFO" ] || mkfifo "$FIFO" 2>/dev/null || true
if [ "${1:-}" = "--mark-used" ]; then
    : > "$USED_FILE"
    exit 0
fi
if [ "${1:-}" = "--close" ]; then
    rm -f "$USED_FILE"
    printf "close\n" > "$FIFO" &
    sleep 0.05
    exit 0
fi
if [ -f "$USED_FILE" ]; then
    rm -f "$USED_FILE"
    exit 0
fi
printf "toggle\n" > "$FIFO" &
sleep 0.05
