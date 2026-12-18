# FatherTime Sound Theme Guide

A **theme** is a folder of five WAV files. FatherTime plays them at the quarter hours and on the hour. Anyone can make a theme with a DAW, a synthesizer, field recordings of a real clock, or the included Python generator. No code changes are needed.

- [Quick start](#quick-start)
- [Folder layout](#folder-layout)
- [The five files](#the-five-files)
- [Audio format specification](#audio-format-specification)
- [How the files are played](#how-the-files-are-played)
- [theme.conf: per-theme pacing and volume](#themeconf-per-theme-pacing-and-volume)
- [Musical reference](#musical-reference)
- [Default theme reference](#default-theme-reference)
- [Method A: generate with Python](#method-a-generate-with-python)
- [Method B: build in a DAW or from recordings](#method-b-build-in-a-daw-or-from-recordings)
- [Testing your theme](#testing-your-theme)
- [Pre-release checklist](#pre-release-checklist)

---

## Quick start

```bash
# 1. Create a folder named after your theme and put the five WAVs in it
mkdir -p ~/Music/ClockChimes/themes/mytheme
cp q1.wav q2.wav q3.wav q4.wav gong.wav ~/Music/ClockChimes/themes/mytheme/

# 2. Check it
~/bin/chime.sh --check mytheme

# 3. Hear it without switching (a short tour, or: --preview mytheme q2 / hour); any key stops it
~/bin/chime.sh --preview mytheme

# 4. Switch to it
~/bin/chime.sh --theme mytheme
```

No restart or `launchd` reload is needed. The theme is read every time a chime fires.

To share a theme, put the folder in this repository under `sounds/themes/<name>/` (the installer copies everything there) or zip the folder and send it to people to drop into `~/Music/ClockChimes/themes/`.

## Folder layout

```
~/Music/ClockChimes/themes/
├── default/            <- ships with FatherTime; also the fallback for missing files
│   ├── q1.wav
│   ├── q2.wav
│   ├── q3.wav
│   ├── q4.wav
│   └── gong.wav
└── mytheme/            <- your theme: the folder name is the theme name
    ├── q1.wav
    ├── q2.wav
    ├── q3.wav
    ├── q4.wav
    └── gong.wav
```

**Theme names** may contain letters, digits, `.`, `_` and `-` only (no spaces) and may not start with a dot. **File names are exact and lowercase**: `q1.wav`, `q2.wav`, `q3.wav`, `q4.wav`, `gong.wav`.

A theme folder may also hold an optional `theme.conf` for its own pacing and volume (see [theme.conf](#themeconf-per-theme-pacing-and-volume)).

A theme does not have to be complete. Any file it lacks is played from the `default` theme instead, so you can replace just the gong, for example. `chime.sh --check` tells you what is missing.

## The five files

| File | Played at | What it should contain | Default theme |
|------|-----------|------------------------|---------------|
| `q1.wav` | `:15` | Quarter-hour chime: **4 notes** | 5.77 s |
| `q2.wav` | `:30` | Half-hour chime: **8 notes** | 9.54 s |
| `q3.wav` | `:45` | Three-quarter chime: **12 notes** | 13.31 s |
| `q4.wav` | `:00` | Full-hour chime: **16 notes**, played before the hour strikes | 17.08 s |
| `gong.wav` | `:00`, after `q4` | **One single hour strike.** It is played once per hour (1 to 12 times) | 4.20 s |

The note counts are a convention of the Westminster chime, not something the software checks. A theme could play bird calls or a cuckoo clock if you want. The only hard requirements are the file names and format below.

`gong.wav` is repeated, not stretched: at 3 o'clock FatherTime plays the same file three times. Record or render **one** strike.

## Audio format specification

### Required

| Property | Requirement |
|----------|-------------|
| Container | Standard **PCM WAV** (RIFF). Do not rename other formats (MP3, AIFF, ...) to `.wav`; convert them properly |
| Compatibility target | macOS 10.13 High Sierra and later (`afplay`) |
| Names | `q1.wav`, `q2.wav`, `q3.wav`, `q4.wav`, `gong.wav` |

### Recommended (matches the default theme)

| Property | Value | Why |
|----------|-------|-----|
| Sample rate | **44,100 Hz** | Same as the default theme |
| Bit depth | **16-bit PCM** | Smallest size with no audible loss for chimes |
| Channels | **Mono** | Plays on both speakers; half the file size. Stereo is fine if you want width |
| Peak level | **no higher than -1 dBFS** (the default theme peaks at about -1.5 dBFS, or 0.84 linear) | Headroom so nothing clips |
| Average loudness | about **-14 to -15 dBFS RMS** (default theme: 0.18 to 0.20 linear) | Keep all five files at a matching loudness so the gong is not suddenly louder than the chime |
| Start | Begins at (or very near) **zero amplitude** | Avoids a click at the start. Short fade-in of 5 to 15 ms is ideal |
| End | **Fades fully to silence** before the file ends | Avoids a click at the end. Let the bell ring out naturally |
| Leading silence | **None.** Trim it | The chime should start the instant the file starts |
| Trailing silence | A short ring-out tail is good; trim long silence | See [timing](#how-the-files-are-played) |
| File size | Keep each under about 5 MB | The default theme totals about 4 MB |

### Length guidelines

There is no maximum, but remember that the Mac is busy playing until the file ends:

- Keep **`q4.wav` + the gong sequence** short enough to finish well before the next quarter hour (15 minutes). At 12 o'clock with the defaults the whole sequence takes about 88 seconds.
- Keep **`gong.wav` to about 5 seconds or less**. Every second of tail is multiplied by up to 12 strikes.

## How the files are played

For each quarter hour `launchd` runs `chime.sh`, which plays files **one at a time** with `afplay`, waiting for each file to finish before the next begins:

```
:15  q1.wav
:30  q2.wav
:45  q3.wav
:00  q4.wav  ->  HOUR_DELAY (2 s) ->  gong.wav -> pause -> gong.wav -> pause -> ... (once per hour, 1 to 12)
```

- The pause after each gong strike is `GONG_GAP`, **1.5 seconds by default**. A theme can set its own in `theme.conf`, and a user can override it in `~/.config/fathertime/config` (`GONG_GAP=1.0`).
- Because files do not overlap, the spacing between strikes is **`length of gong.wav + GONG_GAP`**. With the default theme that is 4.2 + 1.5 = 5.7 s. For a tighter, more realistic strike rhythm, make your gong shorter (trim the tail) and/or lower `GONG_GAP`.
- The hour is read on the 12-hour clock: 12:00 and 00:00 give 12 strikes, 1:00 and 13:00 give 1.
- Quiet hours (default 22:00 to 07:00) skip everything, including `q4` and the gongs.
- Sounds the user has switched off with `chime.sh --sounds` are skipped. If `q4` is off but the gong is on, the strikes start immediately with no `HOUR_DELAY`.

## theme.conf: per-theme pacing and volume

A theme folder may contain an optional text file named `theme.conf`. It lets a theme set its own pacing and loudness, so a fast beeping theme does not have to wait for a slow bell's gaps. It is plain `KEY=VALUE` text, never executed as code; unknown or invalid lines are ignored. Do not put comments on the same line as a value (whole-line `#` comments are fine).

| Key | Meaning | Default |
|-----|---------|---------|
| `DESCRIPTION` | One short line shown by `chime.sh --theme list` (cut at 70 characters) | none |
| `GONG_GAP` | Seconds of pause after each hour strike | `1.5` |
| `HOUR_DELAY` | Seconds between the `q4` chime and the first strike | `2` |
| `VOLUME` | Playback volume multiplier (`1` = as recorded, max `3`) | `1` |

```
# grandsonwatch/theme.conf
DESCRIPTION=Quiet, fast digital-watch beeps, one beep per hour
GONG_GAP=0.5
HOUR_DELAY=0.75
VOLUME=0.35
```

Precedence: built-in default, then the theme's `theme.conf`, then anything the user has set in `~/.config/fathertime/config` (the user always wins). Which sounds play at all (`chime.sh --sounds`) is the user's choice and works with every theme.

The shipped `default` theme sets `VOLUME=0.2`: its bells are recorded loud (peak about -1.5 dBFS) and are meant to be heard in the background. Raise it with `chime.sh --volume 0.5` or by editing its `theme.conf` if you want it louder.

## Musical reference

The Westminster Quarters are built from short four-note phrases ("changes"). The default theme is in **C**, in a low, warm register.

| Phrase | Notes | Scale degrees | Frequencies (Hz) |
|--------|-------|---------------|------------------|
| P1 | E3 D3 C3 G2 | 3 2 1 5(low) | 164.81, 146.83, 130.81, 98.00 |
| P2 | C3 E3 D3 G2 | 1 3 2 5(low) | 130.81, 164.81, 146.83, 98.00 |
| P3 | C3 D3 E3 C3 | 1 2 3 1 | 130.81, 146.83, 164.81, 130.81 |
| P4 | E3 C3 D3 G2 | 3 1 2 5(low) | 164.81, 130.81, 146.83, 98.00 |

Gong: **C3 (130.81 Hz) + C2 (65.41 Hz)** struck together. C2 is quieter (about 0.55 vs 0.85 volume) to give weight without muddiness.

**The default theme builds the chimes progressively:**

| File | Phrases |
|------|---------|
| `q1` | P1 |
| `q2` | P1 + P2 |
| `q3` | P1 + P2 + P3 |
| `q4` | P1 + P2 + P3 + P4 |

You are free to use any melody. If you want a more traditional ordering, the common Westminster arrangement uses five changes (the same four phrases plus a fifth, `G2 D3 E3 C3`, scale degrees 5 2 3 1) in the order 1 | 2 3 | 4 5 1 | 2 3 4 5 for the quarter, half, three-quarter and hour. Check this against a recording before relying on it.

## Default theme reference

The default theme is synthesized, not sampled. These are the exact values, which are also the starting point for your own sound design.

**Global:** 44.1 kHz, 16-bit, mono. Notes start `0.9425 s` apart and every note rings until the end of the file. After the last note the file rings out for a further `2.0 s` tail. Sequences are scaled down if the peak exceeds the ceiling.

**Each bell strike** is a sum of 8 decaying partials. The base decay rate is `0.75` for chimes; each partial decays at `base x multiplier`:

| Partial | Frequency ratio | Amplitude | Decay multiplier |
|---------|-----------------|-----------|------------------|
| 1 | 0.50 (sub-octave) | 0.35 | 0.65 |
| 2 | 1.00 (fundamental) | 1.00 | 0.85 |
| 3 | 1.183 | 0.25 | 1.4 |
| 4 | 1.506 | 0.30 | 1.6 |
| 5 | 2.00 | 0.45 | 1.3 |
| 6 | 2.514 | 0.20 | 2.2 |
| 7 | 3.011 | 0.15 x hardness | 3.0 |
| 8 | 4.16 | 0.08 x hardness | 4.5 |

- Every partial is a sine plus a second sine **0.12% sharp** at 15% amplitude. That tiny detune produces the slow shimmer ("beating") of a real bell.
- Attack: **12 ms** ramp (`t^1.5` curve) to avoid a click.
- Saturation: the sum is passed through `tanh(x * 1.15)` for warmth.
- Chime notes use **strike hardness 0.85** and volume 0.72. The gong uses decay `0.62` / hardness `0.75` (C3) plus decay `0.55` / hardness `0.35` / volume `0.55` (C2), 4.2 s long.

## The grandsonwatch theme

`sounds/themes/grandsonwatch/` is a second shipped theme, made by `generate_watch_theme.py` (standard library only). It plays the same Westminster notes in a digital watch's beeper range (G7 to E8, about 3.1 to 5.3 kHz; `--octaves 0` gives the lower 1.6 to 2.6 kHz version) as fast, quiet beeps:

| File | Length | Content |
|------|--------|---------|
| `q1` / `q2` / `q3` / `q4` | 0.46 / 0.96 / 1.46 / 1.96 s | 4 / 8 / 12 / 16 beeps, 8 per second |
| `gong` | 0.50 s | one C8 beep, repeated once per hour at one per second (`GONG_GAP=0.5`) |

Level is about a quarter of the default theme's amplitude (peak -24.4 dBFS), and the theme ships with `VOLUME=0.35` in its `theme.conf`: it is meant as ambience, not an alert. High beeps sound louder than their level suggests, so adjust it with `chime.sh --volume 0.2` (quieter) or `chime.sh --volume 0.6` (louder), or edit `VOLUME=` in `theme.conf`. Rebuild or tweak it with `--spacing`, `--on`, `--amp` and `--hour-beep`; `--octaves` for pitch; see `python3 generate_watch_theme.py --help`.

## The tracker and psg themes

Two retro themes made by `generate_retro_themes.py` (standard library only, original synthesis, no samples from any game, song or machine):

| Theme | Idea | Chimes (`q1` to `q4`) | Strike (`gong`) |
|-------|------|-----------------------|-----------------|
| `tracker` | Amiga-style: an FM bell sampled the way a tracker would, low sample rate, 8-bit, soft fixed low-pass, a slightly detuned twin voice | 2.4, 3.9, 5.3 and 6.8 s | a bright, crunchy 8-bit strike, 1.7 s (fundamental 784 Hz) |
| `psg` | Atari ST-style: three-voice square waves, each note a fast 50 Hz major-chord arpeggio over a square bass, 16 stepped volume levels | 1, 2, 3 and 4 s | a buzzy square-plus-saw bass that slides down, 0.94 s |

**Why they are quiet.** Both ship with `VOLUME=0.3` in their `theme.conf` on purpose. Chip and low-sample-rate sounds are harsh and cut through a room, so they can be jarring at full volume. If they sound too quiet on your setup, that is the default doing its job: raise it with `chime.sh --volume 0.5` (or edit `VOLUME=` in the theme's `theme.conf`), and `chime.sh --volume reset` goes back to the theme's own level. The same note applies to any theme with sharp, high or square-wave sounds. Rebuild with `python3 generate_retro_themes.py` (pitch of the tracker strike is `TRACKER_GONG_HZ` in the script).

## The blackForest theme

`sounds/themes/blackForest/` imitates a traditional Black Forest cuckoo clock rather than a chiming one, and is made by `generate_cuckoo_theme.py` (standard library only; all sounds synthesized, no recordings). A real cuckoo clock calls the hour and the half hour and says nothing on the quarters, so the theme does the same:

| When | What you hear |
|------|---------------|
| `:00` | two wooden knocks as the strike releases, then the cuckoo calls the hour, 1 to 12 times |
| `:30` | two wooden knocks, then one cuckoo |
| `:15`, `:45` | nothing |

How that maps onto the five files:

| File | Length | Content |
|------|--------|---------|
| `q4` | 0.30 s | the two knocks only; the hour's cuckoos follow it |
| `gong` | 0.79 s | **one cuckoo call**, repeated once per hour by FatherTime |
| `q2` | 1.09 s | the two knocks, then one cuckoo |
| `q1` / `q3` | 0.05 s | digital silence: FatherTime always plays these files at :15 and :45, so a theme that wants quiet quarters ships silent ones |

The call is modelled on a clock's two stopped wooden pipes: a higher, shorter "cu" (G5, 784 Hz, 0.20 s) and a lower, longer "ckoo" (E5, 659 Hz, 0.42 s) a minor third below, each a nearly pure hollow tone (odd harmonics only: the 3rd is about -14 dB and the 5th about -27 dB below the fundamental), with a puff of breath noise at the start of each note, a tiny pitch overshoot as the pipe speaks, a slight sag as the bellows empties, and a little wooden-case resonance. The pitches are a best estimate of a typical clock; change them with `--pitch` (semitones) or `--interval`.

`theme.conf` sets the rhythm and level: `GONG_GAP=1.1` (each call is 0.79 s, so one cuckoo every 1.9 s; 12 o'clock takes about 23 seconds), `HOUR_DELAY=0.05` and `VOLUME=0.075`. The theme ships quiet on purpose: a cuckoo is a sustained, nearly pure tone around 700 to 800 Hz, where hearing is most sensitive, so it sounds much louder than a bell with the same peak level. At that volume the loudest peak is about -26.9 dBFS and the call measures about -32 dBFS while sounding, roughly 6 dB below the default theme's chimes. Raise it with `chime.sh --volume 0.2` (or edit `VOLUME=` in the theme's `theme.conf`) and `chime.sh --volume reset` returns to the theme's own level. This is also the example to copy for any theme with silent quarters, a single-sound strike, or a different idea of what an "hour" sounds like.

## Method A: generate with Python

```bash
pip3 install numpy scipy
cp generate_chimes.py my_chimes.py        # optional: keep the original untouched
# edit pitches (E3, D3...), PARTIALS, DEFAULT_SPACING, DEFAULT_TAIL, or the phrase lists
python3 my_chimes.py --out sounds/themes/mytheme
```

Useful tweaks:

| Want | Change |
|------|--------|
| Brighter, more "clangy" | Raise `strike_hardness` (e.g. 1.0) or the amplitudes of partials 7 and 8 |
| Longer, singing ring | Lower the base `decay_rate` (e.g. 0.5) |
| Faster or slower rhythm | `--spacing 0.7` or `--spacing 1.2` |
| Higher or lower pitch | Change the note frequencies (multiply by 2 for one octave up) |
| Different melody | Edit the `P1`-`P4` lists and the `sequences` dict in `main()` |

## Method B: build in a DAW or from recordings

A MIDI template, `midi/FatherTime_Westminster.mid`, is included.

- **Format:** MIDI type 1, 3 tracks, 480 ticks per quarter note, 4/4, **66 BPM**.
- **Tracks:** `FatherTime Master` (tempo), `Westminster Chimes (Q1-Q4)`, `Hour Gong (C3 + C2)`.
- **Instrument:** General MIDI program 14 (Tubular Bells).
- **Pitch:** the chime track is written in **octave 4** (E4 D4 C4 G3), one octave above the default WAVs. The gong track is C3 + C2, the same as the default gong. Transpose to taste.
- **Arrangement:** the MIDI is a **template, not a transcript** of the shipped WAVs. Its phrase order differs from the default theme's progressive build (see [Musical reference](#musical-reference)), and all four chimes and the gong are laid out in one long timeline, so you will need to cut them into separate files.

Workflow:

1. Import the MIDI and assign your instrument (sampled bells, tubular bell VST, a real clock recording).
2. Render **each chime as its own file**: `q1` is 4 notes, `q2` is 8, `q3` is 12, `q4` is 16. Render the gong as a **single strike**.
3. Export as **WAV, 44.1 kHz, 16-bit, mono**, with dither off and "normalize" set to about -1.5 dBFS.
4. Trim leading silence, make sure the end fades out, match the loudness of the five files.
5. Name the files exactly (`q1.wav` ...) and [test](#testing-your-theme).

If you start from a recording of a real clock, record the room's quiet noise first and remove it, or the hiss will be audible at every quarter hour.

## Testing your theme

```bash
~/bin/chime.sh --check mytheme       # lists the five files and their format/duration
~/bin/chime.sh --theme mytheme       # make it the active theme
~/bin/chime.sh --test q1             # play one file (also q2, q3, q4, gong)
~/bin/chime.sh --test hour 12        # q4 + 12 gong strikes: the longest sequence
~/bin/chime.sh --theme default       # switch back
```

On a Mac, `afinfo ~/Music/ClockChimes/themes/mytheme/q1.wav` prints the exact format and duration of any file.

## Pre-release checklist

- [ ] Folder name uses only letters, digits, `.`, `_`, `-`
- [ ] All five files present and named exactly right
- [ ] 44.1 kHz / 16-bit PCM WAV (mono recommended)
- [ ] Peak at or below -1 dBFS; all five files at a similar loudness
- [ ] No click at the start or end of any file
- [ ] No leading silence; no long trailing silence
- [ ] `gong.wav` is one strike, about 5 s or less
- [ ] `chime.sh --test hour 12` sounds right and finishes in a sensible time
- [ ] The theme has a `theme.conf` with a `DESCRIPTION=` line (it shows in `chime.sh --theme list`)
- [ ] `theme.conf` uses only `DESCRIPTION`, `GONG_GAP`, `HOUR_DELAY` and `VOLUME`; the last three are plain numbers, and no value has an inline comment
- [ ] You have the right to share the audio (own work, or a compatible licence). Add a `LICENSE` or `CREDITS.txt` to your theme folder if it differs from the repository's MIT licence
