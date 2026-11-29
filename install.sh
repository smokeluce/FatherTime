#!/bin/bash
set -e
cd "$(dirname "$0")"          # works no matter where you run it from

PLIST_NAME="com.paulswonger.fathertime.plist"
PLIST_DEST="$HOME/Library/LaunchAgents/$PLIST_NAME"

if [ "$(uname)" != "Darwin" ]; then
    echo "FatherTime only installs on macOS." >&2; exit 1
fi
command -v afplay >/dev/null || { echo "afplay not found - is this macOS?" >&2; exit 1; }

echo "Installing FatherTime..."

mkdir -p "$HOME/bin" "$HOME/Music/ClockChimes/themes" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"

cp ./bin/chime.sh "$HOME/bin/chime.sh"
chmod +x "$HOME/bin/chime.sh"

# Copies every theme from the repo. Your own themes with different names are left alone;
# a repo theme with the same name as an installed one is overwritten.
if [ -d "./sounds/themes" ]; then
    cp -R ./sounds/themes/* "$HOME/Music/ClockChimes/themes/"
fi

sed "s|__HOME__|$HOME|g" "./LaunchAgents/$PLIST_NAME" > "$PLIST_DEST"

launchctl unload "$PLIST_DEST" 2>/dev/null || true
launchctl load "$PLIST_DEST"

echo "Done! FatherTime is installed and scheduled."
echo "  Script:  $HOME/bin/chime.sh"
echo "  Themes:  $HOME/Music/ClockChimes/themes"
echo "  Log:     $HOME/Library/Logs/fathertime.log"
echo
echo "Try it now:   ~/bin/chime.sh --test hour 3"
echo "Help:         ~/bin/chime.sh --help"
