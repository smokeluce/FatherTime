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
HOUR_DELAY=2        # seconds between the :00 chime (q4) and the first hour strike
VOLUME=1            # playback volume multiplier passed to afplay -v (1 = as recorded)
SOUNDS="$SOUND_NAMES"   # which sounds play on schedule (default: all five)

# GONG_GAP, HOUR_DELAY and VOLUME may also be set per theme in <theme>/theme.conf.
# A value you set yourself in the config file always wins over the theme's value.
USER_GONG_GAP=""; USER_HOUR_DELAY=""; USER_VOLUME=""

is_int()     { case "$1" in ''|*[!0-9]*) return 1 ;; esac; return 0; }
is_number()  { [[ "$1" =~ ^[0-9]+(\.[0-9]+)?$ ]]; }
valid_name() { case "$1" in ''|.*|*[!A-Za-z0-9._-]*) return 1 ;; esac; return 0; }
is_volume()  { is_number "$1" && [ "${1%%.*}" -le 3 ]; }

# Turn a preset or a list (commas or spaces) into PARSED_SOUNDS, in canonical order.
# Presets: all | hourly (q4 + gong) | bells (gong only) | quarters (q1 q2 q3) | none
parse_sounds() {
    local arg tok n out=""
    arg="$(printf '%s' "$1" | tr 'A-Z,' 'a-z ')"
    case "$arg" in
        all)      arg="$SOUND_NAMES" ;;
        hourly)   arg="q4 gong" ;;
        bells)    arg="gong" ;;
        quarters) arg="q1 q2 q3" ;;
        none|off) arg="" ;;
    esac
    for tok in $arg; do
        case " $SOUND_NAMES " in *" $tok "*) ;; *) return 1 ;; esac
    done
    for n in $SOUND_NAMES; do
        case " $arg " in *" $n "*) out="$out${out:+ }$n" ;; esac
    done
    PARSED_SOUNDS="$out"
}

has_sound() { case " $SOUNDS " in *" $1 "*) return 0 ;; esac; return 1; }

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
            GONG_GAP)      is_number "$val" && { GONG_GAP="$val"; USER_GONG_GAP=1; } ;;
            HOUR_DELAY)    is_number "$val" && { HOUR_DELAY="$val"; USER_HOUR_DELAY=1; } ;;
            VOLUME)        is_volume "$val" && { VOLUME="$val"; USER_VOLUME=1; } ;;
            SOUNDS)        parse_sounds "$val" && SOUNDS="$PARSED_SOUNDS" ;;
        esac
    done < "$CONFIG_FILE"
}

# Per-theme timing and volume (optional file <theme>/theme.conf, plain KEY=VALUE,
# never executed). Only fills in what the user has not set in their own config.
load_theme_conf() {
    local f="$THEMES_DIR/$THEME/theme.conf" key val
    [ -f "$f" ] || return 0
    while IFS='=' read -r key val || [ -n "$key" ]; do
        val="${val%$'\r'}"; val="${val%\"}"; val="${val#\"}"
        case "$key" in
            GONG_GAP)   is_number "$val" && [ -z "$USER_GONG_GAP" ]   && GONG_GAP="$val" ;;
            HOUR_DELAY) is_number "$val" && [ -z "$USER_HOUR_DELAY" ] && HOUR_DELAY="$val" ;;
            VOLUME)     is_volume "$val" && [ -z "$USER_VOLUME" ]      && VOLUME="$val" ;;
        esac
    done < "$f"
}

save_config() {
    mkdir -p "$(dirname "$CONFIG_FILE")"
    {
        printf 'NIGHT_SILENCE=%s\nQUIET_START=%s\nQUIET_END=%s\nTHEME="%s"\nSOUNDS="%s"\n' \
            "$NIGHT_SILENCE" "$QUIET_START" "$QUIET_END" "$THEME" "$SOUNDS"
        # timing/volume are saved only when you set them, so each theme keeps its own defaults
        [ -n "$USER_GONG_GAP" ]   && printf 'GONG_GAP=%s\n' "$GONG_GAP"
        [ -n "$USER_HOUR_DELAY" ] && printf 'HOUR_DELAY=%s\n' "$HOUR_DELAY"
        [ -n "$USER_VOLUME" ]     && printf 'VOLUME=%s\n' "$VOLUME"
        return 0
    } > "$CONFIG_FILE"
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
    afplay -v "$VOLUME" "$f"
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

# One-line description of a theme (DESCRIPTION= in its theme.conf), cut to 70 characters.
theme_desc() {
    local f="$THEMES_DIR/$1/theme.conf" key val
    [ -f "$f" ] || return 0
    while IFS='=' read -r key val || [ -n "$key" ]; do
        if [ "$key" = "DESCRIPTION" ]; then
            val="${val%$'\r'}"; val="${val%\"}"; val="${val#\"}"
            [ "${#val}" -gt 70 ] && val="${val:0:67}..."
            printf '%s' "$val"
            return 0
        fi
    done < "$f"
}

list_themes() {
    local d desc mark
    for d in "$THEMES_DIR"/*/; do
        [ -d "$d" ] || continue
        d="${d%/}"; d="${d##*/}"
        desc="$(theme_desc "$d")"; [ -n "$desc" ] || desc="(no description)"
        if [ "$d" = "$THEME" ]; then mark="*"; else mark=" "; fi
        printf '  %s %-16s %s\n' "$mark" "$d" "$desc"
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
    [ -f "$dir/theme.conf" ] && echo "  OK       theme.conf (this theme's own timing/volume)"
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
  --preview NAME [WHICH]         Play a theme without switching to it (WHICH: q1-q4, gong, hour; default is a short tour)
  --check [NAME]                 Verify a theme has all five sound files (default: active theme)
  --sounds [WHICH]               Choose which sounds play on schedule. WHICH is one of:
                                   all | hourly | bells | quarters | none | status
                                   or a list such as q2,q4,gong
                                   hourly = q4 + hour strikes, bells = hour strikes only,
                                   quarters = q1 q2 q3 only
  --volume [N|reset|status]      Playback volume, 1 = as recorded, 0.5 = half (max 3)
  --test q1|q2|q3|q4|gong        Play one sound from the active theme now
  --test hour [N]                Play the full hour sequence (q4 + N gong strikes, default 3)
  --status                       Show current settings
  --help                         Show this help

Config file: $CONFIG_FILE
Themes:      $THEMES_DIR
A theme may include theme.conf (GONG_GAP, HOUR_DELAY, VOLUME) for its own pacing.
USAGE
}

load_config
load_theme_conf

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
    --sounds)
        case "$2" in
            status|"")
                echo "Sounds played on schedule: ${SOUNDS:-none}"
                exit 0 ;;
        esac
        if ! parse_sounds "$2"; then
            echo "Usage: chime.sh --sounds all|hourly|bells|quarters|none|status|LIST (LIST of q1,q2,q3,q4,gong)"
            exit 1
        fi
        SOUNDS="$PARSED_SOUNDS"
        save_config
        echo "Sounds played on schedule: ${SOUNDS:-none}"
        exit 0 ;;
    --volume)
        case "$2" in
            status|"") echo "Volume: $VOLUME$([ -n "$USER_VOLUME" ] && echo ' (set by you)' || echo ' (theme/default)')"; exit 0 ;;
            reset) USER_VOLUME=""; save_config; echo "Volume override removed; the theme's own volume applies."; exit 0 ;;
        esac
        if ! is_volume "$2"; then echo "Usage: chime.sh --volume N|reset|status   (N from 0 to 3, e.g. 0.5)"; exit 1; fi
        VOLUME="$2"; USER_VOLUME=1
        save_config
        echo "Volume set to $VOLUME"
        exit 0 ;;
    --theme|--themes)
        if [ -z "$2" ] || [ "$2" = "list" ]; then
            echo "Active theme: $THEME"
            echo "Installed themes:"
            list_themes
            echo
            echo "Switch:   chime.sh --theme NAME"
            echo "Preview:  chime.sh --preview NAME      (plays it without switching)"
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
    --preview)
        if [ -z "$2" ] || ! valid_name "$2" || [ ! -d "$THEMES_DIR/$2" ]; then
            echo "Usage: chime.sh --preview NAME [q1|q2|q3|q4|gong|hour]   (see: chime.sh --theme)"
            exit 1
        fi
        THEME="$2"
        # use the previewed theme's own pacing; your explicit config values still win
        [ -z "$USER_GONG_GAP" ]   && GONG_GAP=1.5
        [ -z "$USER_HOUR_DELAY" ] && HOUR_DELAY=2
        [ -z "$USER_VOLUME" ]     && VOLUME=1
        load_theme_conf
        what="${3:-tour}"
        case "$what" in
            q1|q2|q3|q4|gong|hour|tour) ;;
            *) echo "Usage: chime.sh --preview NAME [q1|q2|q3|q4|gong|hour]"; exit 1 ;;
        esac
        preview_run() {
            case "$1" in
                q1|q2|q3|q4|gong) play "$1" ;;
                hour) play q4; sleep "$HOUR_DELAY"; strike_hour 3 ;;
                tour)
                    echo "Previewing '$THEME': :15, :30, :45, then 3 o'clock"
                    for n in q1 q2 q3; do play "$n"; sleep 1; done
                    play q4; sleep "$HOUR_DELAY"; strike_hour 3 ;;
            esac
        }
        if [ -t 0 ] && [ -t 1 ]; then
            # interactive terminal: any key stops the preview
            preview_run "$what" &
            pid=$!
            echo "Press any key to stop."
            while kill -0 "$pid" 2>/dev/null; do
                if read -r -s -n 1 -t 1 _key; then
                    pkill -P "$pid" 2>/dev/null; kill "$pid" 2>/dev/null
                    wait "$pid" 2>/dev/null
                    echo "Stopped."
                    exit 0
                fi
            done
            wait "$pid" 2>/dev/null
        else
            preview_run "$what"
        fi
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
                play q4; sleep "$HOUR_DELAY"; strike_hour "$n"; exit 0 ;;
            *) echo "Usage: chime.sh --test q1|q2|q3|q4|gong|hour [N]"; exit 1 ;;
        esac ;;
    --status)
        echo "Theme:         $THEME"
        echo "Night silence: $([ "$NIGHT_SILENCE" -eq 1 ] && echo "ON (${QUIET_START}:00 to ${QUIET_END}:00)" || echo OFF)"
        echo "Sounds:        ${SOUNDS:-none}"
        echo "Volume:        $VOLUME"
        echo "Hour delay:    ${HOUR_DELAY}s (after the :00 chime)"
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
    15) has_sound q1 && play q1 ;;
    30) has_sound q2 && play q2 ;;
    45) has_sound q3 && play q3 ;;
    0)
        if has_sound q4; then
            play q4
            has_sound gong && sleep "$HOUR_DELAY"
        fi
        has_sound gong && strike_hour "$H12" ;;
esac
