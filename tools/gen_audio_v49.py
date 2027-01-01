#!/usr/bin/env python3
"""v10.49 gunshots for VictorOps Zombies, synthesised from scratch (numpy only, no samples, no recordings).

The v10.19 shots (tools/gen_audio_v19.py) were band-passed noise bursts with a falling sine under them. This
generator models a shot the way a close microphone hears one:
  1. blast   - a Friedlander pressure pulse (sharp rise, short positive phase, then the suck-back of the negative
               phase), the shape of a real muzzle blast, in place of a noise burst
  2. crack   - an N-shaped shock wave ahead of the blast for the rifle and the LMG (fast rounds)
  3. body    - noise in two parts: a bright, fast-fading part and a darker part that lingers, EQ'd per gun
  4. thump   - a short pitch-falling low note for weight (kept light: phone speakers have little under ~250 Hz)
  5. action  - the slide or bolt cycling: metal modes (inharmonic partials) struck twice, 20-70 ms after the shot
  6. mic     - an asymmetric soft clip and a fast compressor, the "overloaded microphone" sound of a recorded shot,
               which holds the body up behind the transient
  7. street  - slap-back echoes off the buildings either side (each one darker and duller than the last) and a
               diffuse tail whose highs fade first, as air absorbs them
Three variants per gun (seeds, pitch, pulse length and echo spacing) so automatic fire never repeats one sample.
Each file is level-matched over its loud first 150 ms to the v10.19 file it replaced (TARGET_RMS, measured from those
files before they were removed), and peaks at -0.5 dB or less.

Run from the repo root: python3 tools/gen_audio_v49.py   -> writes audio/shot_<gun>_v49_<1..3>.wav
"""
import numpy as np, wave, os

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "audio")


def secs(n): return np.arange(n) / SR


def save(name, x):
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())


# --- causal biquads (RBJ cookbook) --------------------------------------------------------------------------
def _run(x, b, a):
    y = np.zeros_like(x); x1 = x2 = y1 = y2 = 0.0
    b0, b1, b2 = b; a1, a2 = a
    for i in range(len(x)):
        xi = x[i]; yi = b0 * xi + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, xi, y1, yi; y[i] = yi
    return y


def _norm(b, a0, a1, a2): return [v / a0 for v in b], (a1 / a0, a2 / a0)


def lp(x, f, q=0.707):
    w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w)
    return _run(x, *_norm([(1 - c) / 2, 1 - c, (1 - c) / 2], 1 + al, -2 * c, 1 - al))


def hp(x, f, q=0.707):
    w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w)
    return _run(x, *_norm([(1 + c) / 2, -(1 + c), (1 + c) / 2], 1 + al, -2 * c, 1 - al))


def peak(x, f, db, q=1.0):
    A = 10 ** (db / 40); w = 2 * np.pi * f / SR; al = np.sin(w) / (2 * q); c = np.cos(w)
    return _run(x, *_norm([1 + al * A, -2 * c, 1 - al * A], 1 + al / A, -2 * c, 1 - al / A))


def shelf(x, f, db, high):
    A = 10 ** (db / 40); w = 2 * np.pi * f / SR; c = np.cos(w); al = np.sin(w) / 2 * np.sqrt(2); s = 2 * np.sqrt(A) * al
    if high:
        b = [A * ((A + 1) + (A - 1) * c + s), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - s)]
        return _run(x, *_norm(b, (A + 1) - (A - 1) * c + s, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - s))
    b = [A * ((A + 1) - (A - 1) * c + s), 2 * A * ((A - 1) - (A + 1) * c), A * ((A + 1) - (A - 1) * c - s)]
    return _run(x, *_norm(b, (A + 1) + (A - 1) * c + s, -2 * ((A - 1) + (A + 1) * c), (A + 1) + (A - 1) * c - s))


def fconv(x, h):
    n = len(x) + len(h) - 1; m = 1 << (n - 1).bit_length()
    return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(h, m), m)[:n]


# --- layers --------------------------------------------------------------------------------------------------
def friedlander(n, tp, b=1.6):
    """Pressure of a blast wave: positive phase of length tp, then a shallower negative phase."""
    s = secs(n); p = (1 - s / tp) * np.exp(-b * s / tp)
    p[0] = 0.0; p[1] = 0.6                                  # a two-sample rise, not a one-sample step
    return p


def n_wave(n, dur):
    """The sonic boom of a fast round: a jump up, a straight fall through zero, a jump back."""
    out = np.zeros(n); m = max(3, int(SR * dur))
    out[:m] = np.linspace(1.0, -1.0, m)
    return out


def env2(n, attack, fast, slow, mix):
    s = secs(n); e = (1 - mix) * np.exp(-s / fast) + mix * np.exp(-s / slow)
    a = max(1, int(SR * attack)); e[:a] *= np.linspace(0, 1, a)
    return e


def modes(rng, n, at, freqs, tau, gain, pitch):
    """A struck metal part: inharmonic partials with their own decays, plus a noise tick."""
    out = np.zeros(n); i = int(SR * at)
    if i >= n: return out
    m = min(n - i, int(SR * 0.06)); s = secs(m)
    ring = sum(a * np.sin(2 * np.pi * f * pitch * s + rng.uniform(0, 6.3)) * np.exp(-s / (tau * k))
               for f, a, k in zip(freqs, (1.0, 0.7, 0.5, 0.35), (1.0, 0.7, 0.5, 0.35)))
    tick = hp(rng.uniform(-1, 1, m), 3500) * np.exp(-s / 0.0012)
    out[i:i + m] = (ring * 0.6 + tick) * gain
    return out


def mic(x, drive, bias=0.18):
    """Asymmetric soft clip (a close mic and preamp overloading on the blast)."""
    y = np.tanh(drive * x + bias) - np.tanh(bias)
    return y / (np.max(np.abs(y)) + 1e-9)


def compress(x, thresh_db, ratio, rel=0.035):
    """Peak compressor: instant attack, exponential release. Lifts the body that follows the transient."""
    a = np.exp(-1 / (rel * SR)); env = np.zeros_like(x); e = 0.0
    ax = np.abs(x)
    for i in range(len(x)):
        v = ax[i]; e = v if v > e else a * e + (1 - a) * v
        env[i] = e
    th = 10 ** (thresh_db / 20)
    g = np.ones_like(x); over = env > th
    g[over] = (env[over] / th) ** (1 / ratio - 1)
    return x * g


def street(rng, dry, p, var):
    """Slap-back echoes off the buildings, then a diffuse tail that loses its highs first."""
    sp = 1.0 + (var - 2) * 0.06
    tl = p["tail"]; tn = int(SR * tl); ir = np.zeros(tn)
    for k, (dl, g) in enumerate(p["slaps"]):
        j = int(SR * dl * sp)
        if j + 200 >= tn: continue
        smear = rng.uniform(-1, 1, int(SR * 0.004)) * np.exp(-secs(int(SR * 0.004)) / 0.0012)   # a rough wall
        ir[j:j + len(smear)] += smear * g * (1.0 if k % 2 == 0 else -1.0)
    # diffuse tail in three bands with their own decay times (long lows, short highs)
    s = secs(tn); onset = np.clip((s - 0.02) / 0.05, 0, 1)
    nz = rng.uniform(-1, 1, tn)
    lo = lp(nz, 700); hi = hp(nz, 2500); mid = nz - lo - hi
    t60 = p["t60"]
    diff = (lo * np.exp(-6.9 * s / t60) + mid * np.exp(-6.9 * s / (t60 * 0.6)) * 0.8 +
            hi * np.exp(-6.9 * s / (t60 * 0.25)) * 0.5) * onset
    ir += diff * p["diffuse"]
    wet = fconv(dry, ir)
    wet = lp(wet, p["tail_hz"])                              # distance: the echoes are duller than the shot
    return wet


def shot(p, var, seed):
    rng = np.random.default_rng(seed)
    pitch = 1.0 + (var - 2) * 0.04                           # variants: -4 %, 0, +4 %
    n = int(SR * p["len"]); s = secs(n)
    tp = p["tp"] * (1.0 + (var - 2) * 0.1)
    out = friedlander(n, tp) * p["blast"]
    if p.get("crack"):
        out += n_wave(n, p["crack_dur"]) * p["crack"]
    # body: bright and fast + dark and lingering
    nz = rng.uniform(-1, 1, n)
    bright = hp(nz, 1800) * env2(n, 0.0002, p["fast"] * 0.5, p["fast"], 0.3)
    dark = lp(nz, p["body_hz"] * 2.2 * pitch) * env2(n, 0.0006, p["fast"], p["slow"], p["linger"])
    body = bright * p["bright"] + dark * p["dark"]
    body = peak(body, p["body_hz"] * pitch, 7.0, 0.9)
    body = peak(body, p["bark_hz"] * pitch, p["bark_db"], 1.1)
    out += body
    # thump
    f = p["thump_hz"] * pitch * (0.5 + 0.5 * np.exp(-s / 0.025))
    out += np.sin(2 * np.pi * np.cumsum(f) / SR) * env2(n, 0.0006, p["thump_tau"], p["thump_tau"] * 2, 0.25) * p["thump"]
    # action
    for at, fr, g in p["action"]:
        out += modes(rng, n, at * (1 + (var - 2) * 0.05), fr, 0.004, g, pitch)
    # shape like a recorded shot
    out = shelf(out, 160, p["low_db"], False)
    out = shelf(out, 6500, p["hi_db"], True)
    out = hp(out, 60)
    out = mic(out, p["drive"])
    out = compress(out, p["comp_db"], 3.0)
    out /= np.max(np.abs(out)) + 1e-9
    wet = street(rng, out, p, var)
    full = np.concatenate([out, np.zeros(len(wet) - len(out))])
    e_dry = np.sum(full ** 2); e_wet = np.sum(wet ** 2) + 1e-12
    full = full + wet * np.sqrt(p["wet"] * e_dry / e_wet)
    full -= np.mean(full)
    # trim to the tail length and fade the end
    full = full[:n + int(SR * p["tail"])]
    fade = int(SR * 0.05); full[-fade:] *= np.linspace(1, 0, fade) ** 2
    return full


def rms(x, sr, dur=0.15): return np.sqrt(np.mean(x[:int(sr * dur)] ** 2))


# RMS of the first 150 ms of each v10.19 shot (shot_<gun>_v19_<n>.wav), so the mix stays where it was.
TARGET_RMS = {"pistol": (0.1894, 0.1832, 0.1786), "smg": (0.1489, 0.1455, 0.1513), "rifle": (0.2083, 0.2009, 0.2028),
              "shotgun": (0.2423, 0.2877, 0.2647), "lmg": (0.2057, 0.1885, 0.2016)}


# Per-gun voice. Original choices, not measurements of any real firearm or any game's sounds.
# slaps: (delay s, gain) echoes off the walls of the street; t60: seconds for the tail to die away.
GUNS = {
    "pistol":  dict(len=0.14, tp=0.0010, blast=0.8, bright=1.4, dark=1.1, fast=0.006, slow=0.030, linger=0.35,
                    body_hz=650, bark_hz=2100, bark_db=9.0, hi_db=-2.0, thump=0.18, thump_hz=160, thump_tau=0.010, low_db=-1.0,
                    action=[(0.022, (2900, 4700, 6100, 8300), 0.18), (0.055, (2400, 3900, 5600, 7400), 0.22)],
                    drive=2.6, comp_db=-14, tail=0.75, t60=0.9, diffuse=0.35, tail_hz=3200, wet=0.38,
                    slaps=[(0.038, 0.55), (0.071, 0.38), (0.118, 0.26), (0.172, 0.16), (0.251, 0.09)]),
    "smg":     dict(len=0.10, tp=0.0007, blast=0.8, bright=1.5, dark=0.9, fast=0.005, slow=0.020, linger=0.3,
                    body_hz=800, bark_hz=2500, bark_db=9.0, hi_db=-1.5, thump=0.14, thump_hz=175, thump_tau=0.008, low_db=-2.0,
                    action=[(0.018, (3300, 5200, 6900, 8800), 0.2)],
                    drive=2.6, comp_db=-13, tail=0.45, t60=0.6, diffuse=0.3, tail_hz=3400, wet=0.26,
                    slaps=[(0.036, 0.5), (0.066, 0.32), (0.109, 0.2), (0.160, 0.1)]),
    "rifle":   dict(len=0.18, tp=0.0013, blast=0.8, crack=0.9, crack_dur=0.00035, bright=1.6, dark=1.2,
                    fast=0.008, slow=0.040, linger=0.4, body_hz=520, bark_hz=1900, bark_db=9.0, hi_db=-1.0, thump=0.2, thump_hz=135,
                    thump_tau=0.014, low_db=-0.5, action=[(0.045, (2300, 3700, 5300, 7100), 0.2)],
                    drive=3.0, comp_db=-16, tail=1.1, t60=1.4, diffuse=0.4, tail_hz=2800, wet=0.5,
                    slaps=[(0.042, 0.6), (0.083, 0.42), (0.137, 0.3), (0.205, 0.2), (0.297, 0.12), (0.41, 0.07)]),
    "shotgun": dict(len=0.26, tp=0.0020, blast=0.8, bright=1.3, dark=1.4, fast=0.012, slow=0.060, linger=0.45,
                    body_hz=420, bark_hz=1500, bark_db=9.0, hi_db=-3.0, thump=0.28, thump_hz=110, thump_tau=0.020, low_db=0.5, action=[],
                    drive=3.2, comp_db=-17, tail=1.2, t60=1.5, diffuse=0.45, tail_hz=2500, wet=0.5,
                    slaps=[(0.045, 0.62), (0.088, 0.45), (0.145, 0.32), (0.215, 0.2), (0.31, 0.12), (0.43, 0.07)]),
    "lmg":     dict(len=0.14, tp=0.0012, blast=0.8, crack=0.8, crack_dur=0.0003, bright=1.5, dark=1.2,
                    fast=0.007, slow=0.032, linger=0.35, body_hz=500, bark_hz=1700, bark_db=9.0, hi_db=-1.5, thump=0.2, thump_hz=130,
                    thump_tau=0.012, low_db=-0.5, action=[(0.030, (2100, 3400, 4900, 6600), 0.22)],
                    drive=3.0, comp_db=-15, tail=0.7, t60=0.9, diffuse=0.35, tail_hz=3000, wet=0.36,
                    slaps=[(0.040, 0.55), (0.076, 0.36), (0.125, 0.24), (0.186, 0.14)]),
}

if __name__ == "__main__":
    for gi, (gun, p) in enumerate(GUNS.items()):
        for v in (1, 2, 3):
            x = shot(p, v, 4900 + gi * 10 + v)
            x *= TARGET_RMS[gun][v - 1] / (rms(x, SR) + 1e-12)   # as loud as the shot it replaced
            pk = np.max(np.abs(x)); lim = 10 ** (-0.5 / 20)
            if pk > lim: x *= lim / pk
            save("shot_%s_v49_%d" % (gun, v), x)
            print("wrote shot_%s_v49_%d.wav  %.2fs  peak %.1f dB" % (gun, v, len(x) / SR, 20 * np.log10(np.max(np.abs(x)))))
