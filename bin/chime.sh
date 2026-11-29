#!/bin/bash
# FatherTime - Westminster chime player for macOS (launchd + afplay).
# Run by launchd at :00 :15 :30 :45. Also usable from Terminal: chime.sh --help
# Compatible with the stock bash 3.2 that ships with macOS High Sierra.

BASE_DIR="$HOME/Music/ClockChimes"
THEMES_DIR="$BASE_DIR/themes"
CONFIG_FILE="$HOME/.config/fathertime/config"
DEFAULT_THEME="default"
SOUND_NAMES="q1 q2 q3 q4 gong"

# Defaults (overridden by the config file)
NIGHT_SILENCE=1     # 1 = quiet hours on, 0 = chime 24/7
QUIET_START=22      # first silent hour (0-23)
QUIET_END=7         # first audible hour again (0-23)
THEME="$DEFAULT_THEME"
GONG_GAP=1.5        # seconds of pause after each hour strike

is_int()     { case "$1" in ''|*[!0-9]*) return 1 ;; esac; return 0; }
is_number()  { [[ "$1" =~ ^[0-9]+(\.[0-9]+)?$ ]]; }
valid_name() { case "$1" in ''|.*|*[!A-Za-z0-9._-]*) return 1 ;; esac; return 0; }

# Read the config as plain KEY=VALUE text (it is never executed as code).
load_config() {
    [ -f "$CONFIG_FILE" ] || return 0
    local key val
    while IFS='=' read -r key val || [ -n "$key" ]; do
        val="${val%$'\r'}"; val="${val%\"}"; val="${val#\"}"
        case "$key" in
            NIGHT_SILENCE) { [ "$val" = 0 ] || [ "$val" = 1 ]; } && NIGHT_SILENCE="$val" ;;
            QUIET_START)   is_int "$val" && [ "$val" -le 23 ] && QUIET_START="$val" ;;
            QUIET_END)     is_int "$val" && [ "$val" -le 23 ] && QUIET_END="$val" ;;
            THEME)         valid_name "$val" && THEME="$val" ;;
            GONG_GAP)      is_number "$val" && GONG_GAP="$val" ;;
        esac
    done < "$CONFIG_FILE"
}

save_config() {
    mkdir -p "$(dirname "$CONFIG_FILE")"
    printf 'NIGHT_SILENCE=%s\nQUIET_START=%s\nQUIET_END=%s\nTHEME="%s"\nGONG_GAP=%s\n' \
        "$NIGHT_SILENCE" "$QUIET_START" "$QUIET_END" "$THEME" "$GONG_GAP" > "$CONFIG_FILE"
}

# Path of a sound in the active theme; any file the theme lacks falls back to
# the same file in the "default" theme, so a partial theme still works.
sound_path() {
    local f="$THEMES_DIR/$THEME/$1.wav"
    [ -f "$f" ] || f="$THEMES_DIR/$DEFAULT_THEME/$1.wav"
    printf '%s' "$f"
}

play() {
    local f
    f="$(sound_path "$1")"
    if [ ! -f "$f" ]; then
        echo "FatherTime: sound '$1.wav' not found (theme '$THEME' or '$DEFAULT_THEME')" >&2
        return 1
    fi
    afplay "$f"
}

strike_hour() {   # $1 = number of strikes
    local i
    for ((i = 1; i <= $1; i++)); do
        play gong
        sleep "$GONG_GAP"
    done
}

in_quiet_hours() {   # $1 = hour 0-23; handles ranges that cross midnight
    [ "$NIGHT_SILENCE" -eq 1 ] || return 1
    [ "$QUIET_START" -ne "$QUIET_END" ] || return 1
    if [ "$QUIET_START" -lt "$QUIET_END" ]; then
        [ "$1" -ge "$QUIET_START" ] && [ "$1" -lt "$QUIET_END" ]
    else
        [ "$1" -ge "$QUIET_START" ] || [ "$1" -lt "$QUIET_END" ]
    fi
}

list_themes() {
    local d
    for d in "$THEMES_DIR"/*/; do
        [ -d "$d" ] || continue
        d="${d%/}"; d="${d##*/}"
        if [ "$d" = "$THEME" ]; then echo "  * $d (active)"; else echo "    $d"; fi
    done
}

check_theme() {   # $1 = theme name; returns 1 if any file is missing
    local name="$1" dir="$THEMES_DIR/$1" n f missing=0
    if [ ! -d "$dir" ]; then echo "Theme '$name' not found in $THEMES_DIR"; return 1; fi
    echo "Checking theme '$name' ($dir)"
    for n in $SOUND_NAMES; do
        f="$dir/$n.wav"
        if [ -f "$f" ]; then
            echo "  OK       $n.wav"
            if command -v afinfo >/dev/null 2>&1; then
                afinfo "$f" 2>/dev/null | grep -E 'Data format|estimated duration' | sed 's/^/             /'
            fi
        else
            echo "  MISSING  $n.wav  (falls back to the '$DEFAULT_THEME' theme)"
            missing=1
        fi
    done
    return $missing
}

usage() {
    cat <<USAGE
FatherTime chime player

Usage: chime.sh [option]
  (no option)                    Chime if the time is a quarter hour (what launchd runs)
  --night-silence on|off|status  Turn quiet hours on/off, or show them
  --theme [list]                 Show the active theme and the installed themes
  --theme NAME                   Switch to theme NAME
  --check [NAME]                 Verify a theme has all five sound files (default: active theme)
  --test q1|q2|q3|q4|gong        Play one sound from the active theme now
  --test hour [N]                Play the full hour sequence (q4 + N gong strikes, default 3)
  --status                       Show current settings
  --help                         Show this help

Config file: $CONFIG_FILE
Themes:      $THEMES_DIR
USAGE
}

load_config

case "$1" in
    --night-silence)
        case "$2" in
            on|true|1)   NIGHT_SILENCE=1 ;;
            off|false|0) NIGHT_SILENCE=0 ;;
            status|"")
                if [ "$NIGHT_SILENCE" -eq 1 ]; then
                    echo "Night silence is ON (${QUIET_START}:00 to ${QUIET_END}:00)."
                else
                    echo "Night silence is OFF (chimes 24/7)."
                fi
                exit 0 ;;
            *) echo "Usage: chime.sh --night-silence [on|off|status]"; exit 1 ;;
        esac
        save_config
        if [ "$NIGHT_SILENCE" -eq 1 ]; then
            echo "Night silence updated: ON (${QUIET_START}:00-${QUIET_END}:00)"
        else
            echo "Night silence updated: OFF"
        fi
        exit 0 ;;
    --theme)
        if [ -z "$2" ] || [ "$2" = "list" ]; then
            echo "Active theme: $THEME"
            echo "Installed themes:"
            list_themes
            exit 0
        fi
        if ! valid_name "$2" || [ ! -d "$THEMES_DIR/$2" ]; then
            echo "Error: theme '$2' not found in $THEMES_DIR"
            exit 1
        fi
        THEME="$2"
        save_config
        echo "Theme switched to: $THEME"
        check_theme "$THEME" >/dev/null || echo "Note: this theme is incomplete; missing sounds fall back to '$DEFAULT_THEME'. Run: chime.sh --check $THEME"
        exit 0 ;;
    --check)
        name="${2:-$THEME}"
        valid_name "$name" || { echo "Error: invalid theme name '$name'"; exit 1; }
        check_theme "$name"; exit $? ;;
    --test)
        case "$2" in
            q1|q2|q3|q4|gong) play "$2"; exit $? ;;
            hour)
                n="${3:-3}"
                is_int "$n" && [ "$n" -ge 1 ] && [ "$n" -le 12 ] || { echo "Usage: chime.sh --test hour [1-12]"; exit 1; }
                play q4; sleep 2; strike_hour "$n"; exit 0 ;;
            *) echo "Usage: chime.sh --test q1|q2|q3|q4|gong|hour [N]"; exit 1 ;;
        esac ;;
    --status)
        echo "Theme:         $THEME"
        echo "Night silence: $([ "$NIGHT_SILENCE" -eq 1 ] && echo "ON (${QUIET_START}:00 to ${QUIET_END}:00)" || echo OFF)"
        echo "Gong gap:      ${GONG_GAP}s"
        echo "Config file:   $CONFIG_FILE"
        exit 0 ;;
    --help|-h) usage; exit 0 ;;
    "") ;;
    *) usage; exit 1 ;;
esac

# ---- Scheduled run ----------------------------------------------------------
read -r H24 H12 MIN <<< "$(date '+%H %I %M')"   # one call so the minute can't change mid-read
H24=$((10#$H24)); H12=$((10#$H12)); MIN=$((10#$MIN))

in_quiet_hours "$H24" && exit 0

# launchd can start a job a few seconds late. Accept up to 2 minutes of slack,
# but ignore stale runs (e.g. a catch-up run after the Mac wakes from sleep).
OFFSET=$((MIN % 15))
[ "$OFFSET" -le 2 ] || exit 0

case $((MIN - OFFSET)) in
    15) play q1 ;;
    30) play q2 ;;
    45) play q3 ;;
    0)  play q4; sleep 2; strike_hour "$H12" ;;
esac
