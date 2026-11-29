#!/bin/bash

SOUND_DIR="$HOME/Music/ClockChimes"
CONFIG_FILE="$HOME/.config/fathertime/config"

# Default settings (Night Silence ON by default: 10:00 PM - 7:00 AM)
NIGHT_SILENCE=1
QUIET_START=22
QUIET_END=7

mkdir -p "$(dirname "$CONFIG_FILE")"
if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
fi

# Handle CLI toggle flags
case "$1" in
    --night-silence)
        case "$2" in
            on|true|1)
                NIGHT_SILENCE=1
                ;;
            off|false|0)
                NIGHT_SILENCE=0
                ;;
            status|"")
                if [ "$NIGHT_SILENCE" -eq 1 ]; then
                    echo "Night silence is ON (${QUIET_START}:00 to ${QUIET_END}:00)."
                else
                    echo "Night silence is OFF (chimes 24/7)."
                fi
                exit 0
                ;;
            *)
                echo "Usage: chime.sh [--night-silence on|off|status]"
                exit 1
                ;;
        esac
        printf "NIGHT_SILENCE=%s\nQUIET_START=%s\nQUIET_END=%s\n" "$NIGHT_SILENCE" "$QUIET_START" "$QUIET_END" > "$CONFIG_FILE"
        echo "Night silence updated: $([ "$NIGHT_SILENCE" -eq 1 ] && echo "ON (${QUIET_START}:00-${QUIET_END}:00)" || echo "OFF")"
        exit 0
        ;;
esac

HOUR=$(date +%I | sed 's/^0//')
HOUR_24=$(date +%H | sed 's/^0//')
MIN=$(date +%M)

# Enforce night silence if enabled
if [ "$NIGHT_SILENCE" -eq 1 ]; then
    if [ "$HOUR_24" -ge "$QUIET_START" ] || [ "$HOUR_24" -lt "$QUIET_END" ]; then
        exit 0
    fi
fi

case "$MIN" in
    15)
        afplay "$SOUND_DIR/q1.wav"
        ;;
    30)
        afplay "$SOUND_DIR/q2.wav"
        ;;
    45)
        afplay "$SOUND_DIR/q3.wav"
        ;;
    00)
        afplay "$SOUND_DIR/q4.wav"
        sleep 2
        for ((i=1; i<=HOUR; i++)); do
            afplay "$SOUND_DIR/gong.wav"
            sleep 1.5
        done
        ;;
esac
