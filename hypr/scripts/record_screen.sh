#!/usr/bin/env bash
OUT_DIR="$HOME/Videos/Recordings"
mkdir -p "$OUT_DIR"

if pgrep -x wf-recorder >/dev/null; then
    pkill -INT -x wf-recorder
    notify-send "Screen Recording" "Recording stopped and saved to $OUT_DIR"
    exit 0
fi

FILE="$OUT_DIR/rec-$(date +%Y%m%d-%H%M%S).mp4"
AUDIO_FLAG=""
if [[ "$*" == *"--audio"* ]]; then
    AUDIO_FLAG="--audio"
fi

if [[ "$*" == *"--fullscreen"* ]]; then
    notify-send "Screen Recording" "Recording fullscreen (press shortcut again to stop)"
    wf-recorder $AUDIO_FLAG -f "$FILE" &
else
    REGION=$(slurp)
    [[ -z "$REGION" ]] && exit 0
    notify-send "Screen Recording" "Recording region (press shortcut again to stop)"
    wf-recorder $AUDIO_FLAG -g "$REGION" -f "$FILE" &
fi
