#!/usr/bin/env python3
"""v10.32 original tells for the crawler and the special (numpy/scipy DSP only: no samples, no
recordings, nothing from any other game). The voice helpers are the v10.6 ones (gen_audio_v106.py).
crawl_v1032_*: a low, raspy, breath-heavy rattle over a body dragging across the floor.
special_v1032_*: a resonant neon hum (beating partials with a slow shimmer) that tears into a short shriek.
Run: python3 tools/gen_audio_v1032.py  -> writes audio/crawl_v1032_{1,2,3}.wav, audio/special_v1032_{1,2,3}.wav"""
import os, wave
import numpy as np

# --- numpy-only DSP (this script needs no scipy) ---------------------------------------------------
def lfilter(b, a, x, zi=None):
    """Direct form II transposed IIR filter (short b/a only), like scipy.signal.lfilter."""
    b = np.asarray(b, float) / a[0]; a = np.asarray(a, float) / a[0]
    n = max(len(a), len(b)); b = np.pad(b, (0, n - len(b))); a = np.pad(a, (0, n - len(a)))
    z = np.zeros(n - 1) if zi is None else np.array(zi, float)
    y = np.empty(len(x))
    for i, xi in enumerate(x):
        yi = b[0] * xi + (z[0] if n > 1 else 0.0)
        for k in range(1, n - 1): z[k - 1] = b[k] * xi + z[k] - a[k] * yi
        if n > 1: z[n - 2] = b[n - 1] * xi - a[n - 1] * yi
        y[i] = yi
    return (y, z) if zi is not None else y

def butter(order, wn, btype="low"):
    """Second-order (RBJ cookbook) low/high/band-pass sections; wn as a fraction of Nyquist."""
    if btype == "band":
        lo, hi = wn; f0 = np.sqrt(lo * hi); bw = hi - lo
        w0 = np.pi * f0; q = f0 / bw; al = np.sin(w0) / (2 * q)
        return [al, 0.0, -al], [1 + al, -2 * np.cos(w0), 1 - al]
    w0 = np.pi * min(float(wn), 0.99); al = np.sin(w0) / (2 * 0.7071); c = np.cos(w0)
    if order == 1:   # one-pole
        k = 1 - np.exp(-w0)
        return ([k], [1, -(1 - k)]) if btype == "low" else ([1 - k / 2, -(1 - k / 2)], [1, -(1 - k)])
    if btype == "high": return [(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + al, -2 * c, 1 - al]
    return [(1 - c) / 2, 1 - c, (1 - c) / 2], [1 + al, -2 * c, 1 - al]

SR = 22050
rng = np.random.default_rng(1032)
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
        D = int(dly * SR); c = xp.copy()
        for i in range(D, len(c)): c[i] += g * c[i - D]
        y += c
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

def drag(dur, pulls):
    """Cloth and skin scraping over tile: band-passed noise swells, one per arm pull, with grit."""
    n = int(SR * dur); x = np.arange(n) / SR; s = np.zeros(n)
    band = lfilter(*butter(2, [120 / (SR / 2), 700 / (SR / 2)], "band"), rng.normal(0, 1, n))
    grit = lfilter(*butter(2, [1800 / (SR / 2), 4200 / (SR / 2)], "band"), rng.normal(0, 1, n))
    grit *= (rng.uniform(0, 1, n) > 0.985) * 1.2
    for at in pulls:
        e = np.exp(-((x - at - 0.18) / 0.13) ** 2)
        s += e * (band + 0.35 * grit)
    return s / (np.std(s) + 1e-9)

def hum(dur, f0, beat):
    """Detuned partials (1, 2, 3, 5) beating against each other, with a slow tremolo and a shimmer on top."""
    n = int(SR * dur); x = np.arange(n) / SR; s = np.zeros(n)
    for k, g in ((1, 1.0), (2, 0.55), (3, 0.32), (5, 0.16)):
        for det in (-beat, beat):
            f = f0 * k + det * k * 0.6 + wander(n, 0.8, 1.5)
            s += g * np.sin(2 * np.pi * np.cumsum(f) / SR + rng.uniform(0, 6.28))
    shimmer = lfilter(*butter(2, [2600 / (SR / 2), 5200 / (SR / 2)], "band"), rng.normal(0, 1, n))
    s = s / (np.std(s) + 1e-9) * (0.75 + 0.25 * np.sin(2 * np.pi * 4.6 * x)) + 0.07 * shimmer / (np.std(shimmer) + 1e-9)
    e = np.minimum(1, x / 0.25) * np.minimum(1, (dur - x) / 0.35)
    return s * np.clip(e, 0, 1)

# Crawler: deep fry-heavy rattle (lower and breathier than any walker), a hiss on the out-breath, floor drag under it.
for i, (d, lo, hi, va, vb, pulls) in enumerate([(2.2, 44, 58, OH, UU, (0.1, 0.95, 1.7)),
                                                (1.8, 50, 64, UU, UH, (0.05, 0.8)),
                                                (2.5, 40, 54, UH, OH, (0.2, 1.0, 1.85))], 1):
    v = voice(d, lo, hi, va, vb, fry=0.75, breath=0.65, att=0.2, throat=0.82, sat=1.8)
    n = int(SR * d)
    hiss = lfilter(*butter(2, [2200 / (SR / 2), 5000 / (SR / 2)], "band"), rng.normal(0, 1, n))
    hx = np.arange(n) / SR
    hiss *= np.exp(-((hx - d * 0.72) / (d * 0.14)) ** 2)
    dr = drag(d, pulls)
    m = max(len(v), n); out = np.zeros(m)
    out[:len(v)] += v / (np.std(v) + 1e-9)
    out[:n] += 0.45 * dr + 0.18 * hiss / (np.std(hiss) + 1e-9)
    out = lfilter(*butter(2, 50 / (SR / 2), "high"), out)
    out = lfilter(*butter(2, 3200 / (SR / 2)), out)
    save("crawl_v1032_%d" % i, room(out, 0.1), rms=0.15)

# Special: the neon hum swells, then a short rising shriek cuts through it.
for i, (d, f0, beat, sh) in enumerate([(1.8, 98, 2.2, (0.45, 330, 520, EH, AA)),
                                       (2.1, 87, 3.1, (0.5, 300, 470, AA, EH)),
                                       (1.6, 110, 1.6, (0.4, 360, 560, EH, UH))], 1):
    h = hum(d, f0, beat)
    sd, slo, shi, sva, svb = sh
    s = voice(sd, slo, shi, sva, svb, fry=0.15, breath=0.5, att=0.03, throat=1.0, sat=2.4)
    at = int(SR * d * 0.48)
    out = np.zeros(max(len(h), at + len(s)))
    out[:len(h)] += h
    out[at:at + len(s)] += 1.1 * s / (np.std(s) + 1e-9)
    out = lfilter(*butter(2, 4200 / (SR / 2)), out)
    save("special_v1032_%d" % i, room(out, 0.14), rms=0.15)
