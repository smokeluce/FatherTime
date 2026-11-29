# FatherTime

![FatherTime Banner](assets/social-preview.jpg)

A lightweight Westminster chime and grandfather clock daemon for macOS (`launchd` + `afplay`), complete with synthesized baritone chime audio and a multi-track MIDI template for custom sound design.

**Author:** Paul Swonger ([GitHub](https://github.com/smokeluce))

---

## Features
- **Authentic Westminster Quarters:** Plays progressive 4-, 8-, 12-, and 16-note chime phrases at `:15`, `:30`, `:45`, and `:00`.
- **Top-of-the-Hour Gong:** Follows the `:00` melody with deep hour strikes (1–12).
- **Toggleable Night Silence (On by Default):** Mutes chimes between **10:00 PM (`22:00`) and 7:00 AM (`07:00`)** out of the box, with a single CLI command to toggle on/off or customize quiet hours.
- **Native macOS Scheduling:** Uses `launchd` (`LaunchAgents`) and built-in `afplay`—zero third-party runtime dependencies required on macOS.
- **Audio & MIDI Included:** Ships with pre-synthesized `.wav` chimes (`sounds/`), a standalone Python synthesizer (`generate_chimes.py`), and a multi-track `.mid` file (`midi/FatherTime_Westminster.mid`) for DAW customization.

---

## Installation (macOS)

1. Clone the repository:
   ```bash
   git clone https://github.com/smokeluce/FatherTime.git
   cd FatherTime
   ```
2. Run the installer:
   ```bash
   chmod +x install.sh
   ./install.sh
   ```
3. *(Optional)* Disable macOS's built-in spoken clock under **System Preferences > Date & Time > Clock > Announce the time**.

---

## Night Silence Configuration

Night Silence is **enabled by default** (`10:00 PM` to `7:00 AM`). You can toggle it anytime from Terminal without reloading `launchd`:

```bash
# Check current status
~/bin/chime.sh --night-silence status

# Turn Night Silence OFF (chime 24/7)
~/bin/chime.sh --night-silence off

# Turn Night Silence ON
~/bin/chime.sh --night-silence on
```

To customize the quiet hours, edit `~/.config/fathertime/config`:
```bash
NIGHT_SILENCE=1
QUIET_START=22
QUIET_END=7
```

---

## Customizing Sounds
- **Replace WAVs directly:** Drop your own `q1.wav`, `q2.wav`, `q3.wav`, `q4.wav`, and `gong.wav` files into `~/Music/ClockChimes/`. No `launchd` reload is needed.
- **Re-synthesize via Python:** Edit pitch, tempo, or harmonic decay in `generate_chimes.py` and run `python3 generate_chimes.py`.
- **DAW / FL Studio:** Import `midi/FatherTime_Westminster.mid` (66 BPM, 4/4) to render custom orchestral tubular bells or chimes.

---

## Uninstall
```bash
launchctl unload ~/Library/LaunchAgents/com.paulswonger.fathertime.plist
rm -f ~/Library/LaunchAgents/com.paulswonger.fathertime.plist ~/bin/chime.sh
rm -rf ~/Music/ClockChimes ~/.config/fathertime
```


