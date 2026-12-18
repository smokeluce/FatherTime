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
- **Sound themes:** swap the whole chime set with one command, or build your own. A theme can carry a description, its own pacing and its own volume (`theme.conf`). See the [Theme Guide](docs/THEMES.md) for the complete audio specification.
- **Choose what plays:** all chimes, hour chime plus strikes, strikes only, quarters only, or any combination (`--sounds`). Works with every theme.
- **Volume control:** one command scales playback (`--volume 0.5`).
- **Native scheduling:** a `launchd` LaunchAgent runs the script on the quarter hour. Nothing is running in between.
- **Included themes:** `default` (warm tubular bells), `grandsonwatch` (quiet, fast digital-watch beeps), `tracker` (Amiga-style 8-bit sampled bells), `psg` (Atari ST-style chip arpeggios) and `blackForest` (a Black Forest cuckoo clock: N cuckoos on the hour, one on the half hour, silent quarters). Use `chime.sh --theme` to list them and `chime.sh --preview NAME` to hear one.
- **Included tools:** Python synthesizers for the themes (`generate_chimes.py`, `generate_watch_theme.py`, `generate_retro_themes.py`, `generate_cuckoo_theme.py`) and a MIDI template (`midi/FatherTime_Westminster.mid`) for DAW work.

## Requirements

- macOS 10.13 High Sierra or later (uses the stock `bash` 3.2, `launchd` and `afplay`).
- *Optional, only to regenerate sounds:* Python 3. `generate_chimes.py` (default theme) also needs `numpy` and `scipy`; `generate_watch_theme.py` uses only the standard library.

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
| `chime.sh --theme` | List installed themes with a short description each, and mark the active one (`--themes` and `--theme list` work too) |
| `chime.sh --theme NAME` | Switch to theme `NAME` |
| `chime.sh --preview NAME [WHICH]` | Play a theme without switching to it: a short tour by default, or one of `q1`-`q4`, `gong`, `hour`. Press any key to stop (over ssh, use `ssh -t` so keys reach it) |
| `chime.sh --check [NAME]` | Verify a theme has all five sound files |
| `chime.sh --sounds WHICH` | Choose what plays on schedule: `all`, `hourly`, `bells`, `quarters`, `none`, or a list like `q2,q4,gong` |
| `chime.sh --sounds status` | Show what is currently enabled |
| `chime.sh --volume N\|reset\|status` | Playback volume, `1` = as recorded, `0.5` = half (max 3) |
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
SOUNDS="q1 q2 q3 q4 gong"   # which sounds play on schedule
GONG_GAP=1.5         # optional: pause after each hour strike (overrides the theme's value)
HOUR_DELAY=2         # optional: pause between the :00 chime and the first strike
VOLUME=1             # optional: playback volume multiplier (overrides the theme's value)
```

`GONG_GAP`, `HOUR_DELAY` and `VOLUME` only appear in the file if you set them. Otherwise each theme's own `theme.conf` (or the built-in defaults) applies.

**What plays (`SOUNDS`):**

| Command | Result |
|---------|--------|
| `chime.sh --sounds all` | Everything: quarters, hour chime and strikes (default) |
| `chime.sh --sounds hourly` | Only on the hour: the `q4` chime, then the strikes |
| `chime.sh --sounds bells` | Only the hour strikes (7 at seven o'clock, 8 at eight) |
| `chime.sh --sounds quarters` | Only the `:15`, `:30` and `:45` chimes |
| `chime.sh --sounds q2,q4` | Any combination of `q1 q2 q3 q4 gong` |
| `chime.sh --sounds none` | Nothing plays (without touching night silence) |

These apply to whichever theme is active. `--test` still plays whatever you ask for.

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

A theme may also contain a small `theme.conf` with its own pacing (`GONG_GAP`, `HOUR_DELAY`, `VOLUME`); see the [Theme Guide](docs/THEMES.md#themeconf-per-theme-pacing-and-volume). Anything a theme leaves out is played from the `default` theme, so partial themes work. Recommended audio format: **44.1 kHz, 16-bit, mono PCM WAV**, peaking no higher than -1 dBFS, with clean starts and fade-outs.

```bash
~/bin/chime.sh --theme                 # list themes
~/bin/chime.sh --check mytheme         # validate
~/bin/chime.sh --preview mytheme       # hear it without switching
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
- **Watch theme:** `python3 generate_watch_theme.py` rebuilds `grandsonwatch`; `--octaves` changes pitch, `--spacing` melody speed, `--on` and `--hour-beep` beep lengths, `--amp` the baked-in level.
- **Cuckoo theme:** `python3 generate_cuckoo_theme.py` rebuilds `blackForest`; `--pitch` shifts the call in semitones, `--interval` sets the gap between the two notes (3 = minor third, 4 = major third), and `--quarters knock` adds a soft wooden knock at :15 and :45 instead of silence.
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
sounds/themes/default/          the default sound theme (q1-q4, gong)
sounds/themes/grandsonwatch/    digital-watch beeps (quiet, fast) with its own theme.conf
sounds/themes/tracker/          Amiga-style 8-bit sampled bells (own theme.conf)
sounds/themes/psg/              Atari ST-style chip arpeggios (own theme.conf)
sounds/themes/blackForest/      Black Forest cuckoo clock (own theme.conf)
docs/THEMES.md                  sound specification and theme-making guide
generate_chimes.py              Python bell synthesizer (default theme)
generate_watch_theme.py         Python beep synthesizer (grandsonwatch theme, standard library only)
generate_retro_themes.py        Python synthesizer for the tracker and psg themes (standard library only)
generate_cuckoo_theme.py        Python synthesizer for the blackForest cuckoo theme (standard library only)
midi/FatherTime_Westminster.mid MIDI template
```

## License

MIT. See [LICENSE](LICENSE).
