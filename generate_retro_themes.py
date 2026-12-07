#!/usr/bin/env python3
"""FatherTime retro themes: "tracker" (Amiga flavour) and "psg" (Atari ST flavour).

Original synthesis in the style of early-90s home-computer audio; no samples
from any game, demo, song or machine ROM are used.

  tracker  FM-style bell sampled the way a tracker would: low sample rate sample-and-hold,
           8-bit quantisation, a gentle fixed low-pass (like the Amiga's output filter) and a
           slightly detuned second voice. Strike: a low, crunchy 8-bit gong.
  psg      Three-voice square-wave chip sound: every note is a fast 50 Hz chord arpeggio over a
           square bass with a tiny noise tick, amplitude in 16 stepped levels (4-bit, like a YM
           chip). Strike: a buzzy square-wave bass that slides down.

Usage: python3 generate_retro_themes.py [--out sounds/themes] [--only tracker|psg]
Both themes ship with VOLUME=0.3 in theme.conf on purpose: chip and low-sample-rate
sounds cut through a room and can be jarring at full volume.
Pure standard library. Author: Paul Swonger (https://github.com/smokeluce)
"""
import argparse, math, os, random, struct, wave

R = 44100
TAU = 2 * math.pi
TARGET_RMS = 0.10   # about -20 dBFS, quieter than the default theme
PEAK_CEIL = 0.80    # about -2 dBFS
THEME_VOLUME = 0.30  # default playback volume written to each theme.conf (afplay -v)

# Westminster phrases (E D C G / C E D G / C D E C / E C D G) around E5
E5, D5, C5, G4 = 659.26, 587.33, 523.25, 392.00
P = [[E5, D5, C5, G4], [C5, E5, D5, G4], [C5, D5, E5, C5], [E5, C5, D5, G4]]
SEQ = {"q1": 1, "q2": 2, "q3": 3, "q4": 4}

def write_wav(path, x):
    pcm = b"".join(struct.pack("<h", max(-32768, min(32767, int(round(v * 32767))))) for v in x)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(pcm)

def finish(x, name, outdir):
    # trim silence tail, fade, level to RMS target with a peak ceiling, write 16-bit WAV
    pk = max(abs(v) for v in x)
    end = len(x) - 1
    while end > 0 and abs(x[end]) < pk * 0.003: end -= 1
    x = x[:end + 1]
    fo = min(len(x), int(0.04 * R))
    for i in range(fo): x[len(x) - 1 - i] *= i / fo
    rms = math.sqrt(sum(v * v for v in x) / len(x))
    g = min(TARGET_RMS / rms, PEAK_CEIL / max(abs(v) for v in x))
    x = [v * g for v in x]
    write_wav(os.path.join(outdir, name + ".wav"), x)
    r2 = math.sqrt(sum(v * v for v in x) / len(x))
    print(f"  {name:5s} {len(x)/R:5.2f} s  peak {20*math.log10(max(abs(v) for v in x)):6.1f}  rms {20*math.log10(r2):6.1f} dBFS")

def place(buf, start_s, samples):
    s = int(start_s * R)
    need = s + len(samples)
    if len(buf) < need: buf.extend([0.0] * (need - len(buf)))
    for i, v in enumerate(samples): buf[s + i] += v

def timeline(count, spacing, phrase_gap):
    """(start seconds, freq, held) for the first `count` phrases; last note of a phrase is held longer."""
    out = []
    for k in range(count):
        base = k * (4 * spacing + phrase_gap)
        for j, f in enumerate(P[k]):
            out.append((base + j * spacing, f, j == 3))
    return out

# ---------------------------------------------------------------- tracker (Amiga)
def fm_bell(f, dur):
    n = int(dur * R); out = []
    for i in range(n):
        t = i / R
        env = math.exp(-t * 3.0) * (1 - math.exp(-t * 500))
        idx = 3.2 * math.exp(-t * 6)
        a = math.sin(TAU * f * t + idx * math.sin(TAU * f * 3.5 * t))
        b = math.sin(TAU * f * 1.004 * t + idx * math.sin(TAU * f * 1.004 * 3.5 * t))  # tracker-style detuned twin
        out.append((a + 0.6 * b + 0.25 * math.sin(TAU * f * 2 * t)) * env)
    return out

TRACKER_GONG_HZ = 784.0   # first draft was 98.0; now three octaves up

def amiga_gong(dur=1.7):
    n = int(dur * R); out = []
    rnd = random.Random(7)
    parts = [(1.0, 1.0, 2.6), (1.59, 0.7, 3.4), (2.14, 0.5, 4.6), (2.92, 0.35, 6.0), (4.1, 0.2, 9.0)]
    for i in range(n):
        t = i / R
        v = sum(a * math.sin(TAU * TRACKER_GONG_HZ * r * t) * math.exp(-t * d) for r, a, d in parts)
        if t < 0.03: v += (rnd.random() * 2 - 1) * (1 - t / 0.03) * 0.8
        out.append(v * (1 - math.exp(-t * 800)))
    return out

def amigaize(x, hold, cutoff=5000.0):
    pk = max(abs(v) for v in x) or 1
    x = [v / pk * 0.95 for v in x]
    y = [x[i - (i % hold)] for i in range(len(x))]            # sample-and-hold = low sample rate
    y = [round(v * 127) / 127 for v in y]                     # 8-bit
    a = 1 - math.exp(-TAU * cutoff / R); s = 0.0; out = []   # fixed output low-pass
    for v in y:
        s += a * (v - s); out.append(s)
    return out

def build_tracker(outdir):
    sp, pg = 0.30, 0.25
    bell_cache = {}
    for name, count in SEQ.items():
        buf = []
        for t0, f, held in timeline(count, sp, pg):
            if f not in bell_cache: bell_cache[f] = fm_bell(f, 1.5)
            place(buf, t0, bell_cache[f])
        finish(amigaize(buf, 4), name, outdir)
    finish(amigaize(amiga_gong(), 5, 4200.0), "gong", outdir)
    conf(outdir, "Amiga-style 8-bit sampled bells, crunchy and warm", gap=0.5, delay=1.0)

# ---------------------------------------------------------------- psg (Atari ST)
def ym_level(l):  # 4-bit log DAC, about 3 dB per step
    return 0.0 if l <= 0 else 10 ** (-(15 - l) * 3 / 20)

def psg_note(f, dur, rnd):
    n = int(dur * R); out = []
    ratios = [1.0, 2 ** (4 / 12), 2 ** (7 / 12)]            # major-chord arpeggio
    for i in range(n):
        t = i / R
        lv = round(15 * max(0.0, 1 - t / dur) ** 1.4)
        amp = ym_level(lv)
        fl = f * ratios[int(t / 0.02) % 3]                  # 50 Hz arpeggio, one step per frame
        duty = 0.5 if int(t / 0.02) % 2 == 0 else 0.25
        lead = 1.0 if (fl * t) % 1 < duty else -1.0
        bass = 1.0 if (f * 0.5 * t) % 1 < 0.5 else -1.0
        v = amp * (0.6 * lead + 0.4 * bass)
        if t < 0.006: v += (rnd.random() * 2 - 1) * 0.5     # noise tick on the attack
        out.append(v)
    return out

def psg_gong(dur=1.0):
    n = int(dur * R); out = []; rnd = random.Random(3); ph1 = ph2 = 0.0
    for i in range(n):
        t = i / R
        lv = round(15 * max(0.0, 1 - t / dur) ** 1.2)
        amp = ym_level(lv)
        f = 65.41 * (1 - 0.18 * t)                          # slides down like a buzzer
        ph1 = (ph1 + f / R) % 1; ph2 = (ph2 + f * 1.5 / R) % 1
        v = amp * (0.55 * (1.0 if ph1 < 0.5 else -1.0) + 0.3 * (1.0 if ph2 < 0.5 else -1.0)
                   + 0.3 * (2 * ph1 - 1))                   # square, fifth, plus a saw "buzz"
        if t < 0.03: v += (rnd.random() * 2 - 1) * (1 - t / 0.03) * 0.5
        out.append(v)
    return out

def build_psg(outdir):
    sp, pg = 0.20, 0.20
    rnd = random.Random(11)
    for name, count in SEQ.items():
        buf = []
        for t0, f, held in timeline(count, sp, pg):
            place(buf, t0, psg_note(f, sp * (2.2 if held else 1.1), rnd))
        finish(buf, name, outdir)
    finish(psg_gong(), "gong", outdir)
    conf(outdir, "Atari ST-style chip arpeggios, buzzy bass strike", gap=0.4, delay=0.8)

def conf(outdir, desc, gap, delay):
    with open(os.path.join(outdir, "theme.conf"), "w") as f:
        f.write(f"DESCRIPTION={desc}\nGONG_GAP={gap}\nHOUR_DELAY={delay}\nVOLUME={THEME_VOLUME}\n")

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default="sounds/themes")
    ap.add_argument("--only", choices=["tracker", "psg"])
    a = ap.parse_args()
    for name, fn in (("tracker", build_tracker), ("psg", build_psg)):
        if a.only and a.only != name: continue
        d = os.path.join(a.out, name); os.makedirs(d, exist_ok=True)
        print(name); fn(d)
    print("done ->", a.out)

if __name__ == "__main__":
    main()
