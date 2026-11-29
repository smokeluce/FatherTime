#!/bin/bash
# Removes the launchd job and script. Add --purge to also delete themes and settings.
PLIST="$HOME/Library/LaunchAgents/com.paulswonger.fathertime.plist"

launchctl unload "$PLIST" 2>/dev/null || true
rm -f "$PLIST" "$HOME/bin/chime.sh" "$HOME/Library/Logs/fathertime.log"
echo "FatherTime job and script removed."

if [ "$1" = "--purge" ]; then
    rm -rf "$HOME/Music/ClockChimes" "$HOME/.config/fathertime"
    echo "Themes and settings removed."
else
    echo "Kept your themes (~/Music/ClockChimes) and settings (~/.config/fathertime). Use --purge to remove them."
fi
