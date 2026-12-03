#!/usr/bin/env python3
"""v10.4 original round / pack stingers. Numpy only. No third-party or CoD audio."""
import os, wave
import numpy as np

SR = 22050
rng = np.random.default_rng(104)
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
os.makedirs(OUT, exist_ok=True)

def t(d):
    return np.arange(int(SR * d)) / SR

def env(n, a=0.005, r=None):
    e = np.ones(n)
    ai = max(1, int(a * SR))
    e[:ai] = np.linspace(0, 1, ai)
    if r:
        e *= np.exp(-np.arange(n) / (r * SR))
    return e

def lp(x, k):
    y = np.zeros_like(x)
    for i in range(1, len(x)):
        y[i] = y[i-1] + k * (x[i] - y[i-1])
    return y

def save(name, x, gain=0.9):
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(d.tobytes())
    print("wrote", name, "samples", len(d))

def noise(d):
    return rng.uniform(-1, 1, int(SR * d))

# Round start: rising minor swell + neon-bright fifth, original.
x = t(2.4)
swell = (np.sin(2*np.pi*55*x) + 0.7*np.sin(2*np.pi*82.4*x) + 0.5*np.sin(2*np.pi*110*x*1.003))
swell *= (1 - np.cos(np.pi * np.clip(x / 2.4, 0, 1))) * 0.5
bell = np.sin(2*np.pi*784*x) * np.exp(-x*3.2)
click = lp(noise(2.4), 0.08) * np.exp(-x*5) * 0.25
save("round_start_v104", swell + 0.7*bell + click, 0.85)

# Round end: falling fifth + soft low pedal, a breath between waves.
x = t(2.1)
fall = (np.sin(2*np.pi*98*x) + 0.6*np.sin(2*np.pi*73.4*x) + 0.4*np.sin(2*np.pi*49*x))
fall *= np.exp(-x*1.1) * (1 - np.exp(-x*8))
chime = np.sin(2*np.pi*392*x) * np.exp(-x*2.4) + 0.5*np.sin(2*np.pi*523.25*x) * np.exp(-x*3.0)
save("round_end_v104", fall + 0.55*chime, 0.8)

# Pack sting: quicker, tighter, higher — a warning, not a copied motif.
x = t(1.6)
pulse = np.sign(np.sin(2*np.pi*(90 + 40*x)*x)) * np.exp(-x*2.2) * 0.35
body = np.sin(2*np.pi*(140 + 220*x)*x) * env(len(x), 0.01, 0.45)
shiver = lp(noise(1.6), 0.2) * env(len(x), 0.002, 0.2)
ping = np.sin(2*np.pi*1174*x) * np.exp(-x*6)
save("pack_sting_v104", body + pulse + 0.4*shiver + 0.6*ping, 0.82)
