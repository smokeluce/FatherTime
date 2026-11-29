# FatherTime

![FatherTime Banner](assets/social-preview.jpg)

[![License: MIT](https://img.shields.io/github/license/smokeluce/FatherTime)](LICENSE)
[![Platform: macOS 10.13+](https://img.shields.io/badge/platform-macOS%2010.13%2B-lightgrey?logo=apple&logoColor=white)](#requirements)
[![Shell: Bash](https://img.shields.io/badge/shell-bash-4EAA25?logo=gnubash&logoColor=white)](bin/chime.sh)
[![Sound generator: Python 3](https://img.shields.io/badge/sound%20generator-python%203-3776AB?logo=python&logoColor=white)](generate_chimes.py)
[![Last commit](https://img.shields.io/github/last-commit/smokeluce/FatherTime)](https://github.com/smokeluce/FatherTime/commits/main)

A lightweight Westminster chime and grandfather clock for macOS. It uses only `launchd` and the built-in `afplay`, so there is nothing to install besides FatherTime itself: no background app, no dependencies.

**Author:** Paul Swonger ([GitHub](https://github.com/smokeluce)) &nbsp;|&nbsp; **License:** MIT

---

## Features

- **Westminster quarters:** progressive 4-, 8-, 12- and 16-note chimes at `:15`, `:30`, `:45` and `:00`.
- **Hour strikes:** after the `:00` chime, a deep gong strikes the hour (1 to 12 times).
- **Night silence (on by default):** quiet from 10:00 PM to 7:00 AM, with a single command to switch it off or change the hours.
- **Sound themes:** swap the whole chime set with one command, or build your own. See the [Theme Guide](docs/THEMES.md) for the complete audio specification.
- **Native scheduling:** a `launchd` LaunchAgent runs the script on the quarter hour. Nothing is running in between.
- **Included tools:** a Python synthesizer that generates themes (`generate_chimes.py`) and a MIDI template (`midi/FatherTime_Westminster.mid`) for DAW work.

## Requirements

- macOS 10.13 High Sierra or later (uses the stock `bash` 3.2, `launchd` and `afplay`).
- *Optional, only to regenerate sounds:* Python 3 with `numpy` and `scipy`.

**Tested on:** macOS 10.13.6 High Sierra (iMac 27"), with the stock `bash` 3.2. Verified there: install, `--check`, `--test`, and the scheduled `launchd` quarter-hour chime. Reports from newer macOS versions are welcome.

## Installation

```bash
git clone https://github.com/smokeluce/FatherTime.git
cd FatherTime
chmod +x install.sh
./install.sh
```

The installer:

| What | Where |
|------|-------|
| Chime script | `~/bin/chime.sh` |
| Sound themes | `~/Music/ClockChimes/themes/` |
| LaunchAgent | `~/Library/LaunchAgents/com.paulswonger.fathertime.plist` |
| Log file | `~/Library/Logs/fathertime.log` |
| Settings (created on first change) | `~/.config/fathertime/config` |

Then try it immediately without waiting for the quarter hour:

```bash
~/bin/chime.sh --test hour 3     # full-hour chime followed by 3 strikes
```

> **Tip:** macOS can also announce the time by voice. If you don't want both, turn that off under **System Preferences > Date & Time > Clock > Announce the time**.

## Usage

Everything is controlled with `~/bin/chime.sh`:

| Command | What it does |
|---------|--------------|
| `chime.sh --help` | Show all options |
| `chime.sh --status` | Show the current theme and settings |
| `chime.sh --night-silence on\|off\|status` | Turn quiet hours on or off, or show them |
| `chime.sh --theme` | List installed themes and show the active one |
| `chime.sh --theme NAME` | Switch to theme `NAME` |
| `chime.sh --check [NAME]` | Verify a theme has all five sound files |
| `chime.sh --test q1\|q2\|q3\|q4\|gong` | Play one sound now |
| `chime.sh --test hour [N]` | Play the full hour sequence with `N` strikes (default 3) |

Changes take effect at the next chime. There is no need to reload `launchd`.

If `~/bin` is on your `PATH` you can drop the `~/bin/` prefix.

## Configuration

Settings live in `~/.config/fathertime/config`. The file is created the first time you change a setting from the command line. It is plain `KEY=VALUE` text and is never executed as code; invalid values are ignored.

```bash
NIGHT_SILENCE=1      # 1 = quiet hours on, 0 = chime 24/7
QUIET_START=22       # first silent hour, 0-23
QUIET_END=7          # chimes resume at this hour, 0-23
THEME="default"      # theme folder name
GONG_GAP=1.5         # seconds of pause after each hour strike
```

**Quiet hours** are whole hours on the 24-hour clock. With `QUIET_START=22` and `QUIET_END=7` the chimes are silent from 22:00 through 06:45 and resume at 07:00. Ranges that do not cross midnight work too (for example `QUIET_START=13`, `QUIET_END=15` for a quiet afternoon). If both are equal there are no quiet hours.

## Sound themes

A theme is a folder of five WAV files in `~/Music/ClockChimes/themes/<name>/`:

| File | Played at | Content |
|------|-----------|---------|
| `q1.wav` | `:15` | 4-note quarter chime |
| `q2.wav` | `:30` | 8-note half-hour chime |
| `q3.wav` | `:45` | 12-note three-quarter chime |
| `q4.wav` | `:00` | 16-note full-hour chime |
| `gong.wav` | after `q4` | one hour strike, repeated once per hour |

Anything a theme leaves out is played from the `default` theme, so partial themes work. Recommended audio format: **44.1 kHz, 16-bit, mono PCM WAV**, peaking no higher than -1 dBFS, with clean starts and fade-outs.

```bash
~/bin/chime.sh --theme                 # list themes
~/bin/chime.sh --check mytheme         # validate
~/bin/chime.sh --theme mytheme         # switch
~/bin/chime.sh --test hour 12          # audition the longest sequence
```

**Making your own?** The **[Theme Guide](docs/THEMES.md)** has the complete specification: file names, audio format, loudness, timing, note frequencies, the default theme's synthesis recipe, MIDI template details and a pre-release checklist.

## Customizing the default sounds

- **Re-synthesize:** edit pitches, tempo or the bell's harmonic content in `generate_chimes.py`, then:
  ```bash
  pip3 install numpy scipy
  python3 generate_chimes.py --out sounds/themes/mytheme
  ```
  Run with no arguments to regenerate `sounds/themes/default`. See `--help` for `--spacing` and `--tail`.
- **DAW:** import `midi/FatherTime_Westminster.mid` (66 BPM, 4/4, tubular bells) and render your own sounds. See the [Theme Guide](docs/THEMES.md#method-b-build-in-a-daw-or-from-recordings).

## Troubleshooting

| Symptom | Check |
|---------|-------|
| No sound at all | Run `~/bin/chime.sh --test q1`. If that plays, scheduling is the issue: `launchctl list \| grep fathertime` should show a line. If not, re-run `./install.sh` |
| Silent at certain times | You are probably inside quiet hours: `~/bin/chime.sh --night-silence status` |
| Theme sounds wrong or missing | `~/bin/chime.sh --check THEMENAME` |
| Errors from the scheduled run | `cat ~/Library/Logs/fathertime.log` |
| Chimes skipped after the Mac sleeps | Expected: a run that starts more than 2 minutes after the quarter hour is ignored, so you never hear a stale chime. Macs that are asleep do not chime |
| `Permission denied` running a script | `chmod +x install.sh ~/bin/chime.sh` |

## Uninstall

```bash
./uninstall.sh            # removes the LaunchAgent and ~/bin/chime.sh, keeps your themes and settings
./uninstall.sh --purge    # also deletes ~/Music/ClockChimes and ~/.config/fathertime
```

## Repository layout

```
bin/chime.sh                    the chime player and command-line tool
install.sh / uninstall.sh       installer and remover
LaunchAgents/*.plist            launchd schedule (:00 :15 :30 :45)
sounds/themes/default/          the shipped sound theme (q1-q4, gong)
docs/THEMES.md                  sound specification and theme-making guide
generate_chimes.py              Python bell synthesizer
midi/FatherTime_Westminster.mid MIDI template
```

## License

MIT. See [LICENSE](LICENSE).
