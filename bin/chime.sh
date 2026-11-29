#!/bin/bash

BASE_SOUND_DIR="$HOME/Music/ClockChimes"
THEMES_DIR="$BASE_SOUND_DIR/themes"
CONFIG_FILE="$HOME/.config/fathertime/config"

NIGHT_SILENCE=1
QUIET_START=22
QUIET_END=7
THEME="default"

mkdir -p "$(dirname "$CONFIG_FILE")"
if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
fi

save_config() {
    printf "NIGHT_SILENCE=%s\nQUIET_START=%s\nQUIET_END=%s\nTHEME=\"%s\"\n" \
        "$NIGHT_SILENCE" "$QUIET_START" "$QUIET_END" "$THEME" > "$CONFIG_FILE"
}

case "$1" in
    --night-silence)
        case "$2" in
            on|true|1) NIGHT_SILENCE=1 ;;
            off|false|0) NIGHT_SILENCE=0 ;;
            status|"")
                echo "Night silence is $([ "$NIGHT_SILENCE" -eq 1 ] && echo "ON (${QUIET_START}:00 to ${QUIET_END}:00)" || echo "OFF (chimes 24/7)")."
                exit 0
                ;;
            *)
                echo "Usage: chime.sh --night-silence [on|off|status]"
                exit 1
                ;;
        esac
        save_config
        echo "Night silence updated: $([ "$NIGHT_SILENCE" -eq 1 ] && echo "ON (${QUIET_START}:00-${QUIET_END}:00)" || echo "OFF")"
        exit 0
        ;;
    --theme)
        if [ -z "$2" ] || [ "$2" = "list" ]; then
            echo "Active theme: $THEME"
            echo "Available themes:"
            if [ -d "$THEMES_DIR" ]; then
                for d in "$THEMES_DIR"/*/; do
                    [ -d "$d" ] && echo "  - $(basename "$d")"
                done
            fi
            exit 0
        fi
        if [ ! -d "$THEMES_DIR/$2" ]; then
            echo "Error: Theme '$2' not found in $THEMES_DIR"
            exit 1
        fi
        THEME="$2"
        save_config
        echo "Theme switched to: $THEME"
        exit 0
        ;;
esac

if [ -d "$THEMES_DIR/$THEME" ]; then
    SOUND_DIR="$THEMES_DIR/$THEME"
else
    SOUND_DIR="$BASE_SOUND_DIR"
fi

HOUR=$(date +%I | sed 's/^0//')
HOUR_24=$(date +%H | sed 's/^0//')
MIN=$(date +%M)

if [ "$NIGHT_SILENCE" -eq 1 ]; then
    if [ "$HOUR_24" -ge "$QUIET_START" ] || [ "$HOUR_24" -lt "$QUIET_END" ]; then
        exit 0
    fi
fi

case "$MIN" in
    15) afplay "$SOUND_DIR/q1.wav" ;;
    30) afplay "$SOUND_DIR/q2.wav" ;;
    45) afplay "$SOUND_DIR/q3.wav" ;;
    00)
        afplay "$SOUND_DIR/q4.wav"
        sleep 2
        for ((i=1; i<=HOUR; i++)); do
            afplay "$SOUND_DIR/gong.wav"
            sleep 1.5
        done
        ;;
esac
