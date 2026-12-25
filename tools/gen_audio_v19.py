#!/usr/bin/env python3
"""v10.19 gunshots for VICTOR ZOMBIES, synthesised from scratch (numpy only, no samples, no recordings).

The v2 shots were 22 kHz noise bursts whose room tail was low-passed at 3.5 kHz, so every gun sounded like the same
muffled puff. These are 44.1 kHz and built from five layers per shot:
  1. crack   - a 1-2 ms broadband snap (high-passed noise + a one-sample click) for the attack you feel
  2. blast   - noise through two resonant band-passes (body + bark) with a fast exponential decay
  3. boom    - a falling sine for weight, sized per gun
  4. mech    - short metallic clicks (slide / bolt) a few ms after the blast, from inharmonic partials
  5. tail    - early reflections plus a diffuse decaying-noise reverb that darkens as it fades (street / alley)
then a soft tanh saturation and a peak normalise. Three variants per gun (different noise seeds, small pitch and
tail changes) so automatic fire does not repeat one sample.

Run: python3 tools/gen_audio_v19.py   -> writes audio/shot_<gun>_v19_<1..3>.wav
"""
import numpy as np, wave, os

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
os.makedirs(OUT, exist_ok=True)


def t(d):
    return np.arange(int(SR * d)) / SR


def save(name, x, gain=0.92):
    x = x - np.mean(x)
    x = x / (np.max(np.abs(x)) + 1e-9) * gain
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())


def biquad(x, b, a):
    """Direct form I biquad (RBJ cookbook coefficients, a[0] normalised)."""
    y = np.zeros_like(x)
    x1 = x2 = y1 = y2 = 0.0
    b0, b1, b2 = b; _, a1, a2 = a
    for i in range(len(x)):
        xi = x[i]
        yi = b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, xi, y1, yi
        y[i] = yi
    return y


def _coef(kind, f, q):
    w0 = 2 * np.pi * f / SR; al = np.sin(w0) / (2 * q); c = np.cos(w0)
    if kind == "bp":
        b = [al, 0.0, -al]
    elif kind == "hp":
        b = [(1 + c) / 2, -(1 + c), (1 + c) / 2]
    else:  # lp
        b = [(1 - c) / 2, 1 - c, (1 - c) / 2]
    a = [1 + al, -2 * c, 1 - al]
    return [v / a[0] for v in b], [1.0, a[1] / a[0], a[2] / a[0]]


def bp(x, f, q): return biquad(x, *_coef("bp", f, q))
def hp(x, f, q=0.707): return biquad(x, *_coef("hp", f, q))
def lp(x, f, q=0.707): return biquad(x, *_coef("lp", f, q))


def expenv(n, attack, tau):
    e = np.exp(-np.arange(n) / (tau * SR))
    a = max(1, int(attack * SR)); e[:a] *= np.linspace(0, 1, a)
    return e


def shot(rng, p, var):
    d = p["len"]; n = int(SR * d); x = t(d)
    pitch = 1.0 + (var - 1) * 0.035                       # variants: -3.5 %, 0, +3.5 %
    out = np.zeros(n)
    # 1. crack
    cn = int(SR * 0.004)
    crack = hp(rng.uniform(-1, 1, cn), 2500) * expenv(cn, 0.00005, p["crack_tau"])
    crack[0] += 1.0
    out[:cn] += crack * p["crack"]
    # 2. blast: body + bark
    nz = rng.uniform(-1, 1, n)
    body = bp(nz, p["body_hz"] * pitch, 0.9) * expenv(n, 0.0004, p["body_tau"])
    bark = bp(nz, p["bark_hz"] * pitch, 1.4) * expenv(n, 0.0002, p["bark_tau"])
    out += body * p["body"] + bark * p["bark"]
    # 3. boom: falling sine
    f = p["boom_hz"] * pitch * (0.55 + 0.45 * np.exp(-x / 0.035))
    boom = np.sin(2 * np.pi * np.cumsum(f) / SR) * expenv(n, 0.0008, p["boom_tau"])
    out += boom * p["boom"]
    # 4. mech clicks
    for at, fq, g in p["mech"]:
        i = int(SR * at); m = int(SR * 0.018)
        if i + m >= n: continue
        mt = np.arange(m) / SR
        click = sum(np.sin(2 * np.pi * fq * r * pitch * mt) for r in (1.0, 2.31, 3.87)) / 3.0
        click += hp(rng.uniform(-1, 1, m), 3000) * 0.4
        out[i:i + m] += click * expenv(m, 0.00005, 0.0035) * g
    # saturation for punch, before the room
    dry = np.tanh(out * p["drive"]) / np.tanh(p["drive"])
    # 5. tail: early reflections + diffuse decaying noise that darkens
    tl = p["tail"] * (1.0 + (var - 2) * 0.08)
    tn = int(SR * tl)
    ir = rng.uniform(-1, 1, tn) * np.exp(-np.arange(tn) / (tl / 6.9 * SR))
    ir[:int(SR * 0.006)] = 0.0                             # pre-delay before the diffuse part
    for k, (dl, g) in enumerate([(0.011, 0.55), (0.019, -0.4), (0.031, 0.32), (0.047, -0.24), (0.071, 0.16)]):
        j = int(SR * dl * (1.0 + (var - 2) * 0.05))
        if j < tn: ir[j] += g
    wet = np.convolve(dry, ir)[:n + tn]
    wet = np.pad(wet, (0, n + tn - len(wet)))
    wet = lp(lp(wet, p["tail_hz"]), p["tail_hz"] * 0.8)    # 6th order overall: the tail is dark, the shot is bright
    full = np.concatenate([dry, np.zeros(tn)])
    # set the tail by energy, not peak: wet energy = p["wet"] x dry energy
    e_dry = np.sum(full ** 2); e_wet = np.sum(wet ** 2) + 1e-12
    full = full + wet * np.sqrt(p["wet"] * e_dry / e_wet)
    fade = int(SR * 0.03)
    full[-fade:] *= np.linspace(1, 0, fade)
    return full


# Per-gun voice. Ratios are original choices, not measurements of any real firearm or game.
GUNS = {
    # Tuned for phone speakers (little below ~250 Hz): most of the energy sits in the 300 Hz - 4 kHz band where the
    # blast reads, the falling-sine boom is kept short and light, and tanh saturation adds audible harmonics of it.
    "pistol":  dict(len=0.16, crack=0.9, crack_tau=0.0009, body=1.6, body_hz=700, body_tau=0.016, bark=1.1, bark_hz=2000, bark_tau=0.009,
                    boom=0.30, boom_hz=170, boom_tau=0.020, drive=2.4, tail=0.55, tail_hz=2600, wet=0.30, mech=[(0.045, 2900, 0.30), (0.085, 2300, 0.22)]),
    "smg":     dict(len=0.11, crack=0.8, crack_tau=0.0007, body=1.4, body_hz=850, body_tau=0.011, bark=1.2, bark_hz=2400, bark_tau=0.007,
                    boom=0.22, boom_hz=190, boom_tau=0.015, drive=2.5, tail=0.32, tail_hz=2800, wet=0.22, mech=[(0.034, 3400, 0.22)]),
    "rifle":   dict(len=0.20, crack=1.1, crack_tau=0.0012, body=1.7, body_hz=560, body_tau=0.022, bark=1.3, bark_hz=1700, bark_tau=0.012,
                    boom=0.22, boom_hz=175, boom_tau=0.024, drive=2.8, tail=0.75, tail_hz=2400, wet=0.40, mech=[(0.060, 2600, 0.24)]),
    "shotgun": dict(len=0.30, crack=0.9, crack_tau=0.0016, body=2.0, body_hz=420, body_tau=0.040, bark=1.0, bark_hz=1300, bark_tau=0.020,
                    boom=0.30, boom_hz=150, boom_tau=0.034, drive=3.2, tail=0.95, tail_hz=2100, wet=0.45, mech=[]),
    "lmg":     dict(len=0.16, crack=1.0, crack_tau=0.0011, body=1.8, body_hz=500, body_tau=0.018, bark=1.1, bark_hz=1500, bark_tau=0.011,
                    boom=0.24, boom_hz=165, boom_tau=0.022, drive=3.0, tail=0.5, tail_hz=2300, wet=0.32, mech=[(0.040, 2200, 0.26)]),
}

if __name__ == "__main__":
    for gun, p in GUNS.items():
        for v in (1, 2, 3):
            rng = np.random.default_rng(1900 + list(GUNS).index(gun) * 10 + v)
            save("shot_%s_v19_%d" % (gun, v), shot(rng, p, v))
            print("wrote shot_%s_v19_%d.wav" % (gun, v))
