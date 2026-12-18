#!/usr/bin/env python3
"""FatherTime Black Forest cuckoo-clock theme ("blackForest").

Mimics a traditional Black Forest cuckoo clock instead of a chiming clock:

    :00   a wooden knock as the strike releases, then the cuckoo calls the hour (1 to 12 times)
    :30   a wooden knock, then ONE cuckoo
    :15   silent  (a classic cuckoo clock does nothing on the quarters)
    :45   silent

How it maps onto FatherTime's five files:

    q4.wav    the wooden knocks only (the strike releasing); the hour's cuckoos follow it
    gong.wav  ONE cuckoo call; FatherTime repeats it once per hour
    q2.wav    knocks + one cuckoo
    q1, q3    short silences  (or a soft single knock with --quarters knock)

The cuckoo is modelled on a real clock's two stopped wooden pipes fed by bellows:
a high short "cu" and a lower, longer "ckoo" a minor third apart, a nearly pure hollow tone
(odd harmonics), a puff of breath noise at the start of each note, a tiny pitch overshoot as
the pipe "speaks", a slight droop as the bellows empties, and a little wooden-case resonance.
All sounds are synthesized from scratch; no recordings are used.

Usage:
    python3 generate_cuckoo_theme.py                         # sounds/themes/blackForest/
    python3 generate_cuckoo_theme.py --pitch 2               # whole call two semitones higher
    python3 generate_cuckoo_theme.py --interval 4            # major third instead of minor
    python3 generate_cuckoo_theme.py --quarters knock        # soft knock at :15 and :45

Pure standard library. Author: Paul Swonger (https://github.com/smokeluce)
"""
import argparse, math, os, random, struct, wave

RATE = 44100
TAU = 2 * math.pi
G5 = 783.99                 # "cu" (first, higher pipe); "ckoo" is --interval semitones below
CALL_PEAK = 0.60            # about -4.4 dBFS; theme.conf ships VOLUME=0.075 on top of this
KNOCK_PEAK = 0.45
THEME_VOLUME = 0.075        # chosen by ear: a cuckoo is a sustained tone and sounds loud, so it ships quiet
GONG_GAP = 1.1              # pause after each cuckoo: call (~0.8 s) + gap = about 1.9 s per cuckoo
HOUR_DELAY = 0.05           # q4 already ends right where the first cuckoo should begin


def smooth(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def rms(x):
    return math.sqrt(sum(v * v for v in x) / len(x)) if x else 0.0


def scaled_to(x, target_rms):
    r = rms(x)
    return [v * target_rms / r for v in x] if r else x


def band_noise(n, rng, low_hz, high_hz):
    """White noise band-limited between two one-pole low-passes (cheap band-pass)."""
    a_hi = 1 - math.exp(-TAU * high_hz / RATE)
    a_lo = 1 - math.exp(-TAU * low_hz / RATE)
    p1 = p2 = 0.0
    out = []
    for _ in range(n):
        w = rng.uniform(-1, 1)
        p1 += a_hi * (w - p1)
        p2 += a_lo * (w - p2)
        out.append(p1 - p2)
    return scaled_to(out, 1.0)


def pipe_note(freq, dur, attack, release, rng, droop=0.0, flutter=0.0):
    """One stopped-wooden-pipe note: hollow tone + chiff of breath + slight pitch behaviour."""
    n = int(dur * RATE)
    breath = band_noise(n, rng, freq * 0.5, freq * 2.0)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / RATE
        f = freq * (1 + 0.03 * math.exp(-t / 0.010))                 # pipe "speaks": small overshoot
        f *= 1 - droop * smooth((t / dur - 0.55) / 0.45)              # bellows running out: sag
        phase += TAU * f / RATE
        tone = (math.sin(phase) + 0.18 * math.sin(3 * phase)          # stopped pipe: odd harmonics
                + 0.06 * math.sin(5 * phase) + 0.03 * math.sin(2 * phase))
        chiff = 0.30 * math.exp(-t / 0.030) + 0.045                   # breath: strong at start, faint after
        env = smooth(t / attack) * smooth((dur - t) / release)
        env *= 1 + flutter * math.sin(TAU * 6.5 * t)                  # faint bellows flutter
        out.append((tone * 0.7 + breath[i] * chiff) * env)
    return out


def room(x, tail=0.12):
    """A little wooden-case resonance: three soft, darkened early reflections."""
    n = len(x) + int(tail * RATE)
    y = x + [0.0] * (n - len(x))
    dark = 0.0
    for delay_ms, gain in ((9, 0.22), (17, 0.14), (29, 0.08)):
        d = int(delay_ms * RATE / 1000)
        for i in range(len(x)):
            dark += 0.35 * (x[i] - dark)
            y[i + d] += gain * dark
    return y


def cuckoo(pitch_shift, interval, rng):
    hi = G5 * 2 ** (pitch_shift / 12)
    lo = hi * 2 ** (-interval / 12)
    cu = pipe_note(hi, 0.20, 0.020, 0.045, rng)
    gap = [0.0] * int(0.05 * RATE)
    koo = pipe_note(lo, 0.42, 0.025, 0.120, rng, droop=0.02, flutter=0.03)
    return room(cu + gap + koo)


def knock(freq, rng):
    """A dry wooden knock: damped body resonance plus a short click of band-limited noise."""
    n = int(0.12 * RATE)
    click = band_noise(n, rng, 900, 3500)
    out = []
    for i in range(n):
        t = i / RATE
        body = math.sin(TAU * freq * t) * math.exp(-t / 0.014)
        out.append((body * 0.8 + click[i] * 0.5 * math.exp(-t / 0.004)) * min(1.0, i / 15))  # 0.3 ms fade-in: no pop
    return out


def place(buf, clip, at_s):
    start = int(at_s * RATE)
    if start + len(clip) > len(buf):
        buf.extend([0.0] * (start + len(clip) - len(buf)))
    for i, v in enumerate(clip):
        buf[start + i] += v


def knocks(rng):
    """Lever then door: two knocks, 0.11 s apart, ending 0.30 s after the start."""
    buf = [0.0] * int(0.30 * RATE)
    place(buf, knock(380, rng), 0.0)
    place(buf, [v * 0.75 for v in knock(520, rng)], 0.11)
    return buf


def peak_to(x, peak):
    m = max(abs(v) for v in x)
    return [v * peak / m for v in x] if m else x


def save(path, x):
    pcm = b"".join(struct.pack("<h", max(-32768, min(32767, int(round(v * 32767))))) for v in x)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(pcm)
    m = max(abs(v) for v in x)
    print("%-9s %5.2f s  peak %s" % (os.path.basename(path), len(x) / RATE,
          "%6.1f dBFS" % (20 * math.log10(m)) if m else "  silent"))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default=os.path.join("sounds", "themes", "blackForest"))
    ap.add_argument("--pitch", type=float, default=0.0, help="shift the whole call by this many semitones (default 0 = G5 then E5)")
    ap.add_argument("--interval", type=float, default=3.0, help="semitones between the two notes (3 = minor third, 4 = major third)")
    ap.add_argument("--quarters", choices=("silent", "knock"), default="silent", help="what :15 and :45 do (default: nothing, like a real clock)")
    ap.add_argument("--seed", type=int, default=7, help="noise seed (same seed = identical files)")
    args = ap.parse_args()

    rng = random.Random(args.seed)
    os.makedirs(args.out, exist_ok=True)
    call = peak_to(cuckoo(args.pitch, args.interval, rng), CALL_PEAK)
    kn = peak_to(knocks(rng), KNOCK_PEAK)

    one_cuckoo = list(call)
    half = list(kn)
    place(half, call, 0.30)
    if args.quarters == "knock":
        soft = [v * 0.5 for v in knock(450, rng)]
        quarter = peak_to(soft + [0.0] * int(0.05 * RATE), KNOCK_PEAK * 0.5)
    else:
        quarter = [0.0] * int(0.05 * RATE)

    for name, x in (("q1", quarter), ("q2", half), ("q3", quarter), ("q4", kn), ("gong", one_cuckoo)):
        save(os.path.join(args.out, name + ".wav"), x)

    conf = ("# Black Forest cuckoo clock: the hour is called N times, the half hour once, the quarters are silent.\n"
            "# Each cuckoo is about 0.8 s long, so GONG_GAP sets the rhythm (call + gap = about 1.9 s).\n"
            "DESCRIPTION=Black Forest cuckoo clock: N cuckoos on the hour, one on the half\n"
            "GONG_GAP=%s\nHOUR_DELAY=%s\nVOLUME=%s\n" % (GONG_GAP, HOUR_DELAY, THEME_VOLUME))
    with open(os.path.join(args.out, "theme.conf"), "w", newline="\n") as f:
        f.write(conf)
    print("Wrote theme to %s" % args.out)


if __name__ == "__main__":
    main()
