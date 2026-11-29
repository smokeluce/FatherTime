import os
import numpy as np
from scipy.io import wavfile

# FatherTime Chime Synthesizer by Paul Swonger ([email removed])
# Generates low-pitched, warm tubular bell Westminster chimes and hour gong.

SAMPLE_RATE = 44100

def synthesize_bell(freq, duration, decay_rate, strike_hardness=1.0, volume=0.75):
    t = np.linspace(0, duration, int(SAMPLE_RATE * duration), endpoint=False)
    partials = [
        (0.50, 0.35, decay_rate * 0.65),
        (1.00, 1.00, decay_rate * 0.85),
        (1.183, 0.25, decay_rate * 1.4),
        (1.506, 0.30, decay_rate * 1.6),
        (2.00, 0.45, decay_rate * 1.3),
        (2.514, 0.20, decay_rate * 2.2),
        (3.011, 0.15 * strike_hardness, decay_rate * 3.0),
        (4.16,  0.08 * strike_hardness, decay_rate * 4.5),
    ]
    signal = np.zeros_like(t)
    attack_samples = int(0.012 * SAMPLE_RATE)
    attack = np.ones_like(t)
    attack[:attack_samples] = np.linspace(0, 1, attack_samples) ** 1.5
    for ratio, amp, rate in partials:
        f = freq * ratio
        wave = np.sin(2 * np.pi * f * t) + 0.15 * np.sin(2 * np.pi * (f * 1.0012) * t)
        signal += amp * wave * np.exp(-rate * t)
    signal = np.tanh(signal * attack * 1.15)
    return signal / np.max(np.abs(signal) + 1e-9) * volume

def render_sequence(notes, note_spacing=0.85, tail=3.2):
    total_duration = len(notes) * note_spacing + tail
    buffer = np.zeros(int(SAMPLE_RATE * total_duration))
    for idx, freq in enumerate(notes):
        start_sample = int(idx * note_spacing * SAMPLE_RATE)
        note_dur = total_duration - (idx * note_spacing)
        bell = synthesize_bell(freq, note_dur, decay_rate=0.75, strike_hardness=0.85, volume=0.72)
        end_sample = min(len(buffer), start_sample + len(bell))
        buffer[start_sample:end_sample] += bell[:end_sample - start_sample]
    peak = np.max(np.abs(buffer))
    if peak > 0.92:
        buffer = buffer / peak * 0.92
    return (buffer * 32767).astype(np.int16)

if __name__ == "__main__":
    os.makedirs("sounds", exist_ok=True)
    # Key of C3/G2 (Low, warm register)
    E3, D3, C3, G2, C2 = 164.81, 146.83, 130.81, 98.00, 65.41
    P1 = [E3, D3, C3, G2]
    P2 = [C3, E3, D3, G2]
    P3 = [C3, D3, E3, C3]
    P4 = [E3, C3, D3, G2]

    wavfile.write("sounds/q1.wav", SAMPLE_RATE, render_sequence(P1))
    wavfile.write("sounds/q2.wav", SAMPLE_RATE, render_sequence(P1 + P2))
    wavfile.write("sounds/q3.wav", SAMPLE_RATE, render_sequence(P1 + P2 + P3))
    wavfile.write("sounds/q4.wav", SAMPLE_RATE, render_sequence(P1 + P2 + P3 + P4))

    gong_dur = 4.2
    gong = synthesize_bell(C3, gong_dur, 0.62, 0.75, 0.85) + synthesize_bell(C2, gong_dur, 0.55, 0.35, 0.55)
    gong = gong / np.max(np.abs(gong)) * 0.92
    wavfile.write("sounds/gong.wav", SAMPLE_RATE, (gong * 32767).astype(np.int16))
    print("Generated all 5 chime WAV files in ./sounds/")
