#!/usr/bin/env python3
"""v10.28: bake the rotting look into the Quaternius human textures (original, deterministic).

Reads the CC0 Universal Base Characters / Modular Character Outfits base-colour maps in
assets/models/humans/ and writes *_Rot.png next to them: corpse grey skin with bruising, veins and
open wounds; dirty, blood-soaked clothes; dusty grey hair. Needs Pillow and numpy. Re-run to regenerate:
    python3 tools/gen_human_rot.py
"""
import os
import numpy as np
from PIL import Image

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "humans")

def value_noise(size, cells, seed):
    rng = np.random.default_rng(seed)
    g = rng.random((cells + 1, cells + 1))
    g[-1, :] = g[0, :]; g[:, -1] = g[:, 0]           # tiles
    t = np.linspace(0, cells, size, endpoint=False)
    i = t.astype(int); f = t - i
    f = f * f * (3 - 2 * f)
    a = g[np.ix_(i, i)]; b = g[np.ix_(i, i + 1)]; c = g[np.ix_(i + 1, i)]; d = g[np.ix_(i + 1, i + 1)]
    fx = f[None, :]; fy = f[:, None]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy

def fbm(size, base, seed, octaves=5):
    v = np.zeros((size, size)); amp = 0.5; tot = 0.0
    for o in range(octaves):
        v += amp * value_noise(size, base * (2 ** o), seed + o * 101); tot += amp; amp *= 0.5
    return v / tot

def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)

def load(name):
    return np.asarray(Image.open(os.path.join(HERE, name)).convert("RGB"), dtype=np.float64) / 255.0

def save(arr, name):
    Image.fromarray((np.clip(arr, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(HERE, name), optimize=True)
    print("wrote", name)

def mix(a, b, t):
    return a * (1 - t[..., None]) + b * t[..., None]

def skin(src, dst, seed):
    c = load(src); n = c.shape[0]
    lum = (c @ np.array([0.299, 0.587, 0.114]))[..., None]
    # corpse grey with a faint green-blue cast; keeps the shading the artist painted
    dead = lum * np.array([0.80, 0.87, 0.78]) + 0.03
    dead = mix(c, dead, np.full(lum.shape[:2], 0.88))
    bl = fbm(n, 6, seed)
    dead *= (1 - 0.42 * smooth(0.52, 0.78, bl))[..., None] * np.array([0.92, 0.88, 1.0])   # purple-grey bruising
    mottle = fbm(n, 24, seed + 7)
    dead = mix(dead, dead * np.array([0.78, 0.86, 0.74]), smooth(0.45, 0.7, mottle) * 0.55)  # green-grey rot
    vein = np.abs(fbm(n, 14, seed + 13, 4) - 0.5)
    dead = mix(dead, np.array([0.24, 0.26, 0.34]), smooth(0.018, 0.0, vein) * 0.32)           # dark veins
    w = fbm(n, 5, seed + 29)
    wound = smooth(0.70, 0.76, w)
    rim = smooth(0.64, 0.70, w) - wound
    dead = mix(dead, np.array([0.36, 0.12, 0.10]), np.clip(rim, 0, 1) * 0.75)                  # inflamed edges
    dead = mix(dead, np.array([0.22, 0.03, 0.03]) + 0.06 * fbm(n, 60, seed + 3)[..., None], wound)  # open flesh
    save(dead, dst)

def cloth(src, dst, seed):
    c = load(src); n = c.shape[0]
    d = c * 0.62 * np.array([0.96, 0.93, 0.86])
    g = fbm(n, 8, seed)
    d = mix(d, np.array([0.12, 0.10, 0.08]), smooth(0.42, 0.72, g) * 0.75)                     # grime
    stain = fbm(n, 12, seed + 5)
    d = mix(d, d * np.array([0.82, 0.78, 0.62]), smooth(0.55, 0.7, stain) * 0.6)               # sweat / mud
    b = fbm(n, 6, seed + 11)
    spray = smooth(0.62, 0.70, b) * (0.6 + 0.4 * fbm(n, 48, seed + 17))
    d = mix(d, np.array([0.24, 0.03, 0.02]), np.clip(spray, 0, 1) * 0.92)                       # blood
    save(d, dst)

def hair(src, dst, seed):
    c = load(src)
    lum = (c @ np.array([0.299, 0.587, 0.114]))[..., None]
    d = mix(c, lum * np.array([0.95, 0.93, 0.9]), np.full(lum.shape[:2], 0.6)) * 0.85
    d = mix(d, np.array([0.33, 0.32, 0.30]), fbm(c.shape[0], 10, seed) * 0.35)                # dust
    save(d, dst)

if __name__ == "__main__":
    skin("T_Superhero_Male_Dark.png", "T_Superhero_Male_Rot.png", 271)
    skin("T_Superhero_Female_Dark_BaseColor.png", "T_Superhero_Female_Rot.png", 313)
    skin("T_Regular_Male_Dark_BaseColor.png", "T_Regular_Male_Rot.png", 271)
    cloth("T_Peasant_BaseColor.png", "T_Peasant_Rot.png", 419)
    hair("T_Hair_1_BaseColor.png", "T_Hair_1_Rot.png", 523)
    hair("T_Hair_2_BaseColor.png", "T_Hair_2_Rot.png", 541)
