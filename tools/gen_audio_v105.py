#!/usr/bin/env python3
"""v10.5 original undead voices + entry sounds. Numpy/scipy DSP only: a jittery glottal pulse
train through moving vocal-tract formants, breath noise and growl modulation. No samples, no
recordings, no third-party or CoD audio."""
import os, wave
import numpy as np
from scipy.signal import lfilter, butter

SR = 22050
rng = np.random.default_rng(105)
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")

def save(name, x, gain=0.9):
    x = np.asarray(x, dtype=float)
    fade = min(len(x), int(0.02 * SR))
    x[-fade:] *= np.linspace(1, 0, fade)
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())
    print("wrote", name, len(d))

def smooth_rand(n, rate, amt):
    """Slow random wander (rate Hz), amplitude amt."""
    k = max(2, int(n / SR * rate) + 2)
    pts = rng.uniform(-1, 1, k)
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), pts) * amt

def glottal(f0):
    """Band-limited-ish pulse train from an f0 curve (Rosenberg-like shaped saw)."""
    ph = np.cumsum(f0 / SR) % 1.0
    open_q = 0.6
    g = np.where(ph < open_q, 0.5 * (1 - np.cos(np.pi * ph / open_q)), np.cos(0.5 * np.pi * (ph - open_q) / (1 - open_q)))
    return np.diff(np.concatenate([[0], g]))

def formant(x, fc, bw):
    """Time-varying two-pole resonator, block-wise (fc/bw arrays)."""
    y = np.zeros_like(x); blk = 256; zi = np.zeros(2)
    for s in range(0, len(x), blk):
        f = float(np.mean(fc[s:s + blk])); b = float(np.mean(bw[s:s + blk]))
        r = np.exp(-np.pi * b / SR); th = 2 * np.pi * f / SR
        a = [1, -2 * r * np.cos(th), r * r]
        y[s:s + blk], zi = lfilter([1 - r], a, x[s:s + blk], zi=zi)
    return y

def envelope(n, att, rel_frac=0.35):
    e = np.ones(n); a = max(1, int(att * SR)); e[:a] = np.linspace(0, 1, a) ** 1.5
    r = int(n * rel_frac); e[-r:] *= np.linspace(1, 0, r) ** 1.3
    return e

def vowel_path(n, a, b):
    """Glide between two (F1, F2, F3) vowel targets with a little wobble."""
    k = np.clip(np.linspace(0, 1, n) + smooth_rand(n, 1.5, 0.12), 0, 1)
    return [np.array([a[i] + (b[i] - a[i]) * k]).ravel() for i in range(3)]

def voice(dur, f0_lo, f0_hi, v_a, v_b, growl=0.5, breath=0.25, att=0.12, rasp=0.3):
    n = int(SR * dur); x = np.linspace(0, 1, n)
    contour = f0_lo + (f0_hi - f0_lo) * np.sin(np.pi * np.clip(x * 1.1, 0, 1)) ** 0.7
    f0 = contour * (1 + smooth_rand(n, 7, 0.06) + smooth_rand(n, 31, 0.025 * (1 + rasp)))
    src = glottal(f0)
    # subharmonic growl: amplitude modulate at f0/2 + slow flutter (vocal-fry, not a recording)
    src *= 1 + growl * np.sin(np.cumsum(np.pi * f0 / SR)) * (0.6 + 0.4 * smooth_rand(n, 4, 1))
    src += rng.normal(0, 1, n) * 0.004 * rasp
    f1, f2, f3 = vowel_path(n, v_a, v_b)
    tract = formant(src, f1, 90 + 0 * f1) + 0.6 * formant(src, f2, 130 + 0 * f2) + 0.25 * formant(src, f3, 220 + 0 * f3)
    b, a = butter(2, [300 / (SR / 2), 2600 / (SR / 2)], "band")
    br = lfilter(b, a, rng.normal(0, 1, n)) * breath * (0.5 + 0.5 * np.abs(smooth_rand(n, 3, 1)))
    out = tract + br * np.std(tract) * 3
    return out * envelope(n, att)

UH = (560, 1050, 2400); AA = (720, 1150, 2500); OH = (480, 820, 2300); EH = (600, 1600, 2500); UU = (380, 900, 2200)

# Six idle groans, each its own "throat" so a crowd never sounds like one loop.
specs = [
    (1.9, 72, 96, UH, OH, 0.55, 0.20, 0.30),
    (2.3, 64, 84, AA, UU, 0.70, 0.30, 0.45),
    (1.6, 88, 120, EH, UH, 0.40, 0.25, 0.25),
    (2.6, 58, 78, OH, AA, 0.80, 0.35, 0.55),
    (1.4, 96, 132, UH, EH, 0.35, 0.18, 0.20),
    (2.1, 70, 110, UU, AA, 0.60, 0.40, 0.60),
]
for i, s in enumerate(specs, 1):
    g = voice(*s)
    if i in (2, 4):  # double-heave: a second, weaker moan rides the tail
        tail = voice(s[0] * 0.55, s[1] * 0.9, s[2] * 0.9, s[4], s[3], s[5], s[6], 0.08, s[7]) * 0.55
        g = np.concatenate([g[: int(len(g) * 0.7)], g[int(len(g) * 0.7):] + np.pad(tail, (0, max(0, len(g) - int(len(g) * 0.7) - len(tail))))[: len(g) - int(len(g) * 0.7)], tail[len(g) - int(len(g) * 0.7):]])
    save("groan_v105_%d" % i, g, 0.85)

# Three attack snarls: fast attack, higher pitch, heavy rasp, a sharp vowel snap.
for i, (dur, lo, hi, va, vb) in enumerate([(0.55, 150, 230, AA, EH), (0.7, 120, 190, EH, AA), (0.45, 170, 260, AA, UH)], 1):
    s = voice(dur, lo, hi, va, vb, growl=0.9, breath=0.6, att=0.015, rasp=1.2)
    n = len(s); hiss = lfilter(*butter(2, 1800 / (SR / 2), "high"), rng.normal(0, 1, n)) * np.exp(-np.linspace(0, 6, n))
    save("attack_v105_%d" % i, s + hiss * np.std(s) * 0.6, 0.9)

# Plank crack: dry wood fracture (filtered impulses) + a groaning nail pull.
n = int(SR * 0.7); x = np.arange(n) / SR
crack = np.zeros(n)
for k in range(9):
    at = int(rng.uniform(0.0, 0.18) * SR); L = int(0.03 * SR)
    burst = rng.normal(0, 1, L) * np.exp(-np.linspace(0, 8, L)); crack[at:at + L] += burst * rng.uniform(0.4, 1)
crack = lfilter(*butter(2, [700 / (SR / 2), 5000 / (SR / 2)], "band"), crack)
nail = np.sin(2 * np.pi * np.cumsum(900 + 600 * np.sin(np.pi * x / 0.7)) / SR) * np.exp(-((x - 0.3) / 0.12) ** 2) * 0.25
thud = np.sin(2 * np.pi * 90 * x) * np.exp(-x * 18) * (x > 0.12)
save("plank_crack_v105", crack + nail + thud * 0.8, 0.9)

# Rebuild hammer: two nail strikes on a board (metallic tick + wooden body).
n = int(SR * 0.5); x = np.arange(n) / SR; h = np.zeros(n)
for at in (0.0, 0.2):
    m = x >= at; tt = x[m] - at
    h[m] += (np.sin(2 * np.pi * 2400 * tt) * 0.5 + np.sin(2 * np.pi * 3700 * tt) * 0.3) * np.exp(-tt * 60) + np.sin(2 * np.pi * 180 * tt) * np.exp(-tt * 25)
save("hammer_v105", h, 0.85)

# Ground rise: wet dirt churn + a buried, muffled moan.
n = int(SR * 1.6)
dirt = lfilter(*butter(2, 900 / (SR / 2), "low"), rng.normal(0, 1, n)) * (0.4 + 0.6 * np.abs(smooth_rand(n, 9, 1)))
moan = voice(1.6, 55, 72, UU, UH, growl=0.7, breath=0.2, att=0.4, rasp=0.4)
moan = lfilter(*butter(2, 700 / (SR / 2), "low"), moan)
save("rise_v105", dirt * np.std(moan) * 4 + moan, 0.8)

# Burning barrel bed: crackle pops over a low roar (seamless-ish loop, 6 s).
n = int(SR * 6.0)
roar = lfilter(*butter(2, 400 / (SR / 2), "low"), rng.normal(0, 1, n)) * 0.6
pops = np.zeros(n)
for k in range(140):
    at = rng.integers(0, n - 400); L = rng.integers(30, 300)
    pops[at:at + L] += rng.normal(0, 1, L) * np.exp(-np.linspace(0, 6, L)) * rng.uniform(0.2, 1.5)
pops = lfilter(*butter(2, 1500 / (SR / 2), "high"), pops)
xf = int(0.3 * SR); bed = roar + pops * 0.2
bed[:xf] = bed[:xf] * np.linspace(0, 1, xf) + bed[-xf:] * np.linspace(1, 0, xf)
save("bed_embers_v105", bed[: n - xf], 0.6)
