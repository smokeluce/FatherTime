#!/usr/bin/env python3
"""FatherTime digital-watch theme generator ("grandsonwatch").

Writes q1.wav, q2.wav, q3.wav, q4.wav, gong.wav and theme.conf: the same
Westminster notes as the default theme, moved up into the 3-5 kHz range of
a digital watch beeper (use --octaves 0 for the lower 1.6-2.6 kHz version) and played as fast, quiet beeps.

Usage:
    python3 generate_watch_theme.py                       # sounds/themes/grandsonwatch/
    python3 generate_watch_theme.py --out sounds/themes/other --amp 0.03

Pure standard library (no numpy). Original tones, not modelled on any brand.
Author: Paul Swonger (https://github.com/smokeluce)
"""
import argparse, math, os, struct, wave

RATE = 44100
# Westminster phrases (E D C G / C E D G / C D E C / E C D G), written at octave 7
# (four octaves above the default theme's C3 register); --octaves shifts them up further.
E7, D7, C7, G6 = 2637.02, 2349.32, 2093.00, 1567.98
P1, P2, P3, P4 = [E7, D7, C7, G6], [C7, E7, D7, G6], [C7, D7, E7, C7], [E7, C7, D7, G6]
SEQUENCES = {"q1": P1, "q2": P1 + P2, "q3": P1 + P2 + P3, "q4": P1 + P2 + P3 + P4}

def beep(freq, dur, amp):
    """Band-limited square wave (odd harmonics up to 10 kHz), 1 ms attack, 2 ms release."""
    n = int(dur * RATE)
    harms = [h for h in range(1, 200, 2) if freq * h <= 10000]
    atk, rel = int(0.001 * RATE), int(0.002 * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        v = sum(math.sin(2 * math.pi * freq * h * t) / h for h in harms) * 4 / math.pi
        g = min(1.0, i / atk, (n - 1 - i) / rel)
        out.append(v * g * amp)
    return out

def sequence(notes, spacing, on, amp):
    total = int(((len(notes) - 1) * spacing + on) * RATE)
    buf = [0.0] * total
    for k, f in enumerate(notes):
        start = int(k * spacing * RATE)
        for i, v in enumerate(beep(f, on, amp)):
            buf[start + i] += v
    return buf

def save(path, x):
    pcm = b"".join(struct.pack("<h", max(-32768, min(32767, int(round(v * 32767))))) for v in x)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(pcm)
    print(f"{os.path.basename(path):9s} {len(x)/RATE:5.2f} s  peak {20*math.log10(max(abs(v) for v in x)):6.1f} dBFS")

def shifted(notes, octaves):
    return [f * 2 ** octaves for f in notes]

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default="sounds/themes/grandsonwatch")
    ap.add_argument("--spacing", type=float, default=0.125, help="seconds from one note to the next (default 0.125 = 8 beeps/s)")
    ap.add_argument("--on", type=float, default=0.09, help="length of each melody beep in seconds")
    ap.add_argument("--amp", type=float, default=0.0475, help="beep amplitude, 0-1 (default is about 1/4 of the default theme's level)")
    ap.add_argument("--octaves", type=float, default=1, help="shift all pitches up by this many octaves (default 1: G7-E8, about 3.1-5.3 kHz; 0 = G6-E7)")
    ap.add_argument("--volume", type=float, default=0.9, help="default playback volume written to theme.conf (default 0.9: ambience, not an alert)")
    ap.add_argument("--hour-beep", type=float, default=0.5, help="length of one hour-strike beep in seconds")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    for name, notes in SEQUENCES.items():
        save(os.path.join(a.out, name + ".wav"), sequence(shifted(notes, a.octaves), a.spacing, a.on, a.amp))
    save(os.path.join(a.out, "gong.wav"), beep(C7 * 2 ** a.octaves, a.hour_beep, a.amp))
    with open(os.path.join(a.out, "theme.conf"), "w") as f:
        f.write("# Pacing for this theme. Anything you set yourself in ~/.config/fathertime/config wins.\n"
                "# Hour strikes come one per second: 0.5 s beep + GONG_GAP.\n"
                "DESCRIPTION=Quiet, fast digital-watch beeps, one beep per hour\n"
                f"GONG_GAP={max(0.0, 1.0 - a.hour_beep):g}\n"
                "HOUR_DELAY=0.75\n"
                f"VOLUME={a.volume:g}\n")
    print("wrote", a.out)

if __name__ == "__main__":
    main()
