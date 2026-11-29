#!/bin/bash
set -e

echo "Installing FatherTime..."

mkdir -p "$HOME/bin"
mkdir -p "$HOME/Music/ClockChimes/themes"
mkdir -p "$HOME/Library/LaunchAgents"

cp ./bin/chime.sh "$HOME/bin/chime.sh"
chmod +x "$HOME/bin/chime.sh"

if [ -d "./sounds/themes" ]; then
    cp -R ./sounds/themes/* "$HOME/Music/ClockChimes/themes/"
fi

sed "s|__HOME__|$HOME|g" ./LaunchAgents/com.paulswonger.fathertime.plist > "$HOME/Library/LaunchAgents/com.paulswonger.fathertime.plist"

launchctl unload "$HOME/Library/LaunchAgents/com.paulswonger.fathertime.plist" 2>/dev/null || true
launchctl load "$HOME/Library/LaunchAgents/com.paulswonger.fathertime.plist"

echo "Done! FatherTime is installed and scheduled."
echo "Sound themes installed to: $HOME/Music/ClockChimes/themes"
