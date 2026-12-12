#!/usr/bin/env python3
"""v10.6 original undead voices, smoother than v10.5. Numpy/scipy DSP only, no samples or recordings,
nothing from any other game. Changes vs v10.5: per-32-sample formant updates (no zipper buzz), five
formants with natural bandwidths and a longer "big throat" tract, slow jitter instead of 31 Hz wobble,
period-doubling vocal fry instead of hard AM, pitch-synchronous breath, spectral tilt, gentle tanh
saturation, a short room tail and RMS levelling. Also: the sill-grab cue for the window climb."""
import os, wave
import numpy as np
from scipy.signal import lfilter, butter

SR = 22050
rng = np.random.default_rng(106)
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")

def save(name, x, rms=0.16, peak=0.92):
    x = np.asarray(x, dtype=float)
    f_in = min(len(x), int(0.012 * SR)); f_out = min(len(x), int(0.06 * SR))
    x[:f_in] *= np.linspace(0, 1, f_in); x[-f_out:] *= np.linspace(1, 0, f_out) ** 1.5
    x = x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * rms
    if np.max(np.abs(x)) > peak: x = x / np.max(np.abs(x)) * peak
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())
    print("wrote", name, len(d))

def wander(n, rate, amt):
    k = max(4, int(n / SR * rate) + 4)
    pts = rng.uniform(-1, 1, k)
    y = np.interp(np.linspace(0, k - 1, n), np.arange(k), pts)
    b, a = butter(1, min(0.99, rate * 2 / SR * 4)); y = lfilter(b, a, y)
    return y / (np.max(np.abs(y)) + 1e-9) * amt

def source(f0, fry):
    ph = np.cumsum(f0 / SR); cyc = np.floor(ph).astype(int); p = ph % 1.0
    oq = 0.62
    g = np.where(p < oq, 0.5 * (1 - np.cos(np.pi * p / oq)), np.cos(0.5 * np.pi * (p - oq) / (1 - oq)) ** 2)
    amp = 1.0 - fry * 0.5 * (cyc % 2) * (0.6 + 0.4 * np.abs(wander(len(f0), 3, 1)))
    d = np.diff(np.concatenate([[0], g * amp]))
    d = lfilter([1.0], [1.0, -0.94], d) * 0.08          # spectral tilt: softer top end
    breath = lfilter(*butter(2, [400 / (SR / 2), 3500 / (SR / 2)], "band"), rng.normal(0, 1, len(f0)))
    breath *= (0.35 + 0.65 * g)                          # pitch-synchronous aspiration
    return d, breath

def tract(x, fs, bws, gains, blk=32):
    y = np.zeros_like(x)
    for fc, bw, gn in zip(fs, bws, gains):
        out = np.zeros_like(x); zi = np.zeros(2)
        for s in range(0, len(x), blk):
            f = float(fc[min(s, len(fc) - 1)]); r = np.exp(-np.pi * bw / SR); th = 2 * np.pi * f / SR
            out[s:s + blk], zi = lfilter([1 - r], [1, -2 * r * np.cos(th), r * r], x[s:s + blk], zi=zi)
        y += out * gn
    return y

def room(x, mix=0.12):
    y = np.zeros(len(x) + int(0.25 * SR)); xp = np.pad(x, (0, len(y) - len(x)))
    for dly, g in ((0.029, 0.5), (0.037, 0.45), (0.043, 0.4), (0.051, 0.35)):
        D = int(dly * SR); a = np.zeros(D + 1); a[0] = 1; a[D] = -g
        y += lfilter([1.0], a, xp)
    y = lfilter(*butter(2, 2500 / (SR / 2)), y)
    return xp + mix * y / 4

def voice(dur, f0_lo, f0_hi, va, vb, fry=0.35, breath=0.22, att=0.15, throat=0.86, sat=1.4):
    n = int(SR * dur); x = np.linspace(0, 1, n)
    contour = f0_lo + (f0_hi - f0_lo) * np.sin(np.pi * np.clip(x * 1.05, 0, 1)) ** 0.8
    f0 = contour * (1 + wander(n, 2.5, 0.05) + 0.012 * np.sin(2 * np.pi * 5.2 * x * dur))
    src, br = source(f0, fry)
    k = np.clip(x + wander(n, 1.2, 0.08), 0, 1); k = k * k * (3 - 2 * k)
    fs = [(va[i] + (vb[i] - va[i]) * k) * throat for i in range(3)] + [np.full(n, 3300 * throat), np.full(n, 3900 * throat)]
    v = tract(src, fs, [70, 95, 140, 200, 260], [1.0, 0.7, 0.32, 0.12, 0.06])
    b = tract(br, fs[:3], [140, 180, 240], [1.0, 0.6, 0.3])
    out = v / (np.std(v) + 1e-9) + breath * b / (np.std(b) + 1e-9)
    out = np.tanh(out * sat / 3) * 3 / sat
    out = lfilter(*butter(2, 60 / (SR / 2), "high"), out)
    out = lfilter(*butter(2, 4300 / (SR / 2)), out)
    e = np.ones(n); a = max(1, int(att * SR)); e[:a] = (np.linspace(0, 1, a)) ** 2
    r = int(n * 0.4); e[-r:] *= np.linspace(1, 0, r) ** 1.6
    return room(out * e)

UH = (560, 1050, 2400); AA = (720, 1150, 2500); OH = (480, 820, 2300); EH = (600, 1600, 2500); UU = (380, 900, 2200)
specs = [
    (1.9, 74, 94, UH, OH, 0.30, 0.20),
    (2.3, 66, 82, AA, UU, 0.45, 0.26),
    (1.6, 90, 116, EH, UH, 0.25, 0.22),
    (2.6, 58, 76, OH, AA, 0.55, 0.30),
    (1.4, 98, 128, UH, EH, 0.20, 0.18),
    (2.1, 72, 104, UU, AA, 0.40, 0.32),
]
for i, (d, lo, hi, va, vb, fry, br) in enumerate(specs, 1):
    g = voice(d, lo, hi, va, vb, fry, br)
    if i in (2, 4):  # a second, weaker heave on the tail
        t = voice(d * 0.5, lo * 0.92, hi * 0.9, vb, va, fry, br, 0.1) * 0.5
        at = int(len(g) * 0.62); g = np.pad(g, (0, max(0, at + len(t) - len(g)))); g[at:at + len(t)] += t
    save("groan_v106_%d" % i, g)
for i, (d, lo, hi, va, vb) in enumerate([(0.55, 140, 210, AA, EH), (0.7, 115, 175, EH, AA), (0.45, 160, 235, AA, UH)], 1):
    s = voice(d, lo, hi, va, vb, fry=0.5, breath=0.55, att=0.02, throat=0.9, sat=2.2)
    save("attack_v106_%d" % i, s, rms=0.2)
# Sill grab: two hands slap wet wood + a creak of the frame.
n = int(SR * 0.6); x = np.arange(n) / SR; s = np.zeros(n)
for at, g in ((0.0, 1.0), (0.09, 0.8)):
    m = x >= at; tt = x[m] - at
    s[m] += g * (lfilter(*butter(2, [300 / (SR / 2), 2500 / (SR / 2)], "band"), rng.normal(0, 1, m.sum())) * np.exp(-tt * 45) + 0.6 * np.sin(2 * np.pi * 140 * tt) * np.exp(-tt * 30))
creak = np.sin(2 * np.pi * np.cumsum(320 + 120 * np.sin(np.pi * x / 0.6)) / SR) * np.exp(-((x - 0.35) / 0.1) ** 2) * 0.15
save("sill_grab_v106", s + creak, rms=0.18)
