#!/usr/bin/env python3
"""FatherTime chime synthesizer.

Generates a complete sound theme (q1.wav, q2.wav, q3.wav, q4.wav, gong.wav):
low-pitched, warm tubular-bell Westminster chimes plus an hour gong.

Usage:
    python3 generate_chimes.py                        # writes sounds/themes/default/
    python3 generate_chimes.py --out sounds/themes/mytheme
    python3 generate_chimes.py --out sounds/themes/mytheme --spacing 1.1 --tail 3

Requires: numpy, scipy   (pip3 install numpy scipy)

Author: Paul Swonger (https://github.com/smokeluce)
See docs/THEMES.md for the full sound specification.
"""
import argparse
import os

import numpy as np
from scipy.io import wavfile

SAMPLE_RATE = 44100          # Hz  - theme spec: 44.1 kHz, 16-bit, mono
DEFAULT_SPACING = 0.9425     # seconds between notes (matches the shipped default theme)
DEFAULT_TAIL = 2.0           # seconds of ring-out after the last note
PEAK_LIMIT = 0.84            # linear; about -1.5 dBFS, same headroom as the shipped default theme

# Pitches (Hz) - low, warm register in C. Westminster "mi re do sol(low)" family.
E3, D3, C3, G2, C2 = 164.81, 146.83, 130.81, 98.00, 65.41

# The four melodic phrases ("changes") used by the default theme.
P1 = [E3, D3, C3, G2]
P2 = [C3, E3, D3, G2]
P3 = [C3, D3, E3, C3]
P4 = [E3, C3, D3, G2]

# Bell partials: (frequency ratio, amplitude, decay-rate multiplier)
PARTIALS = [
    (0.50,  0.35, 0.65),
    (1.00,  1.00, 0.85),
    (1.183, 0.25, 1.4),
    (1.506, 0.30, 1.6),
    (2.00,  0.45, 1.3),
    (2.514, 0.20, 2.2),
    (3.011, 0.15, 3.0),   # amplitude also scaled by strike_hardness
    (4.16,  0.08, 4.5),   # amplitude also scaled by strike_hardness
]


def synthesize_bell(freq, duration, decay_rate, strike_hardness=1.0, volume=0.75):
    """One bell strike: summed decaying partials, soft attack, gentle saturation."""
    t = np.linspace(0, duration, int(SAMPLE_RATE * duration), endpoint=False)
    signal = np.zeros_like(t)
    attack_samples = int(0.012 * SAMPLE_RATE)
    attack = np.ones_like(t)
    attack[:attack_samples] = np.linspace(0, 1, attack_samples) ** 1.5
    for i, (ratio, amp, rate_mult) in enumerate(PARTIALS):
        if i >= 6:                      # the two highest partials depend on strike hardness
            amp *= strike_hardness
        f = freq * ratio
        # a slightly detuned twin gives the characteristic slow "beating" shimmer
        wave = np.sin(2 * np.pi * f * t) + 0.15 * np.sin(2 * np.pi * (f * 1.0012) * t)
        signal += amp * wave * np.exp(-decay_rate * rate_mult * t)
    signal = np.tanh(signal * attack * 1.15)
    return signal / np.max(np.abs(signal) + 1e-9) * volume


def render_sequence(notes, note_spacing=DEFAULT_SPACING, tail=DEFAULT_TAIL):
    """Place each note at note_spacing intervals; every note rings until the end."""
    total_duration = len(notes) * note_spacing + tail
    buffer = np.zeros(int(SAMPLE_RATE * total_duration))
    for idx, freq in enumerate(notes):
        start = int(idx * note_spacing * SAMPLE_RATE)
        note_dur = total_duration - idx * note_spacing
        bell = synthesize_bell(freq, note_dur, decay_rate=0.75, strike_hardness=0.85, volume=0.72)
        end = min(len(buffer), start + len(bell))
        buffer[start:end] += bell[:end - start]
    peak = np.max(np.abs(buffer))
    if peak > PEAK_LIMIT:
        buffer = buffer / peak * PEAK_LIMIT
    return (buffer * 32767).astype(np.int16)


def render_gong(duration=4.2):
    gong = (synthesize_bell(C3, duration, 0.62, 0.75, 0.85)
            + synthesize_bell(C2, duration, 0.55, 0.35, 0.55))
    gong = gong / np.max(np.abs(gong)) * PEAK_LIMIT
    return (gong * 32767).astype(np.int16)


def main():
    ap = argparse.ArgumentParser(description="Generate a FatherTime sound theme.")
    ap.add_argument("--out", default=os.path.join("sounds", "themes", "default"),
                    help="output theme folder (default: sounds/themes/default)")
    ap.add_argument("--spacing", type=float, default=DEFAULT_SPACING,
                    help="seconds between notes (default: %(default)s)")
    ap.add_argument("--tail", type=float, default=DEFAULT_TAIL,
                    help="seconds of ring-out after the last note (default: %(default)s)")
    args = ap.parse_args()

    os.makedirs(args.out, exist_ok=True)
    kw = dict(note_spacing=args.spacing, tail=args.tail)
    sequences = {"q1": P1, "q2": P1 + P2, "q3": P1 + P2 + P3, "q4": P1 + P2 + P3 + P4}
    for name, notes in sequences.items():
        wavfile.write(os.path.join(args.out, name + ".wav"), SAMPLE_RATE, render_sequence(notes, **kw))
    wavfile.write(os.path.join(args.out, "gong.wav"), SAMPLE_RATE, render_gong())
    print("Generated q1-q4.wav and gong.wav in %s" % args.out)


if __name__ == "__main__":
    main()
