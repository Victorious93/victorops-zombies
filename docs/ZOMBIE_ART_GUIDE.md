# Zombie Art & Roster Guide (VictorOps Zombies)

This guide defines the approved visual direction, roster design, codebase architecture, and step-by-step workflow for building and expanding the undead horde in **VictorOps Zombies** (`Victorious93/victorops-zombies`, package `com.victorious.zombie`). Any contributor or AI agent (Claude, ChatGPT, Grok Bot) building new zombie archetypes or enemy types should follow this guide.

## 1. Approved Art Direction (Dec 27, 2026)
- **100% Original IP Only:** Aim for the *feel* of classic round-based zombie survival (escalating waves, barricades, distinct silhouettes, readability in the dark) — **NEVER** copy, decompile, re-sign, or reuse any Activision / Call of Duty assets, audio, maps, character likenesses, or trademarked names. BOZ repos are not a source of art.
- **Tone:** Gritty dark-neon horror — decayed townsfolk and blue-collar workers illuminated by dark fleet-navy ambiance and razor-sharp neon accents, not bright cartoon toys.
- **Locked Palette:**
  - **Base / Environment Navy:** `#0B0F1A` (`Color(0.043, 0.059, 0.102)`) — dark backgrounds, armour plates, UI plates. **No white backgrounds.**
  - **Eye Glow (Cyan):** `#00E5FF` (`Color(0.0, 0.898, 1.0)`) — consistent glowing pinpoint cyan eyes across every zombie type.
  - **Rim Light / Brand Accent (Magenta):** `#FF2BD6` (`Color(1.0, 0.169, 0.839)`) — consistent unshaded magenta rim-light overlay so silhouettes separate cleanly from dark rooms, plus punk mohawk / special accents.
  - **Decayed Skin Range:** Desaturated **grey-green corpse tones** (`g >= r` so skin never goes orange; luminance `> 0.42` so bodies remain readable in dark rooms).
  - **Blood & Grime:** Dried dark-red stains (`Color(0.26, 0.04, 0.04)`) and neutral grey grime detail multiplied over cloth/skin.

## 2. Reference Concept Sheets (Approved Targets)
Use these three concept descriptions as the canonical visual targets:

### (a) Rotted Laborer (Horde Fodder)
- **Silhouette:** Hunched, bald male dockworker / factory hand with a heavy, forward-stooped posture.
- **Outfit:** Torn long dark olive-slate work coat worn over a grimy undershirt, ragged trousers with worn/rotten knee areas, heavy work boots.
- **Palette & Details:** Grey-green decayed skin, faint glowing cyan pinpoint eyes (`#00E5FF`), magenta rim light (`#FF2BD6`), dried dark-red blood stains across coat front and hem.
- **Role:** Slow shambling horde fodder; establishes the gritty blue-collar baseline.

### (b) Undead Nurse
- **Silhouette:** Slender female frame with a shambling, lurching gait.
- **Outfit:** Mid-century torn, stained off-white/pale-teal nurse dress with flared skirt, dark waist belt, small chest name badge, vintage white nurse cap (with a tiny dark-red accent), matted thinning dark hair.
- **Palette & Details:** Grey-green decayed skin, cyan pinpoint eyes, dried blood blotches on bodice/skirt, magenta rim highlight.
- **Role:** Instantly readable feminine silhouette in a mixed crowd.

### (c) Mixed-Clothing Horde Shot
- **Silhouette & Crowd Composition:** A diverse crowd of townsfolk in **completely different clothing, ages, heights, and builds** advancing out of dark navy (`#0B0F1A`) haze tinted with cyan/magenta light:
  - Farmer / mechanic in **denim overalls + trucker cap**
  - Nurse in **cap + dress**
  - Punk in **spiked black leather jacket + bright magenta mohawk**
  - Businessperson in **dark suit + loose red tie**
  - Diner waitress in **dusty-pink dress + white apron + frilly cap**
  - Mechanic in **navy work jacket / jumpsuit + cap**
  - Elderly townswoman in **muted purple cardigan + dark skirt + grey hair bun**
  - Plus optional townsfolk hats (cowboy/fedora) for future expansion.
- **Unifying Visual Thread:** Every figure shares the grey-green decayed skin range, glowing cyan (`#00E5FF`) eyes, and magenta (`#FF2BD6`) rim light.

## 3. CRITICAL Rule: Mixed Crowds, Never Clones
- **Crowds MUST read as a mixture of different people** — different outfits, ages, heights, shoulder widths, spine hunches, headwear/hair, and skin tints.
- **No adjacent duplicates:** Wave spawning must track the last spawned walker archetype and never spawn the same archetype twice in a row.

## 4. Target Archetypes & Roster Types

### Walker Archetypes (8 core townsfolk, landing in v10.27)
| Archetype ID | Build / Height / Hunch | Signature Outfit & Accessories |
|---|---|---|
| `laborer` | Broad, slightly tall, heavy hunch | Bald head, long torn dark-olive work coat, grimy undershirt, ragged trousers, blood stains |
| `nurse` | Slender, medium-short, moderate hunch | Matted dark hair, stained off-white nurse dress + skirt, dark belt, name badge, vintage nurse cap |
| `business` | Medium-tall, upright hunch | Charcoal-navy suit jacket + trousers, pale shirt front, **loose red tie**, slicked dark hair |
| `farmer` | Stocky, medium, mid hunch | Faded flannel shirt, **denim overalls** (bib + straps + trousers), two-tone **trucker cap** |
| `punk` | Lean, medium-tall, mid hunch | **Black leather jacket** with metallic shoulder spikes, dark jeans, **bright magenta mohawk** |
| `waitress` | Petite/slender, shorter, light hunch | **Dusty-pink retro diner dress** + skirt, white half-apron, dark hair bob, **frilly white cap** |
| `mechanic` | Broad-shouldered, medium, mid hunch | **Navy greasy work jumpsuit**, tool belt, ochre chest name patch, dark work cap |
| `elderly` | Shorter, stooped (steep hunch) | **Muted purple knit cardigan** over pale blouse, dark long skirt, **grey hair + grey bun** |

### Special Roster Types (beyond standard walkers)
- **Crawler** *(landing in v10.27)*: Legless, low-profile crawler (`ztype = "crawler"`, spawns round 3+, conservative stats: 0.55x HP, 0.65x speed, 0.65x dmg, +25 pts). Uses keyframed `Crawl` clip on `zombie_a` with lower legs popped, low capsule (`height = 0.9`), and still wears varied torso/head outfits.
- **Sprinter / Runner** *(existing)*: Lean, fast, low-HP runner (`ztype = "sprinter"`, round 3+, 0.6x HP, 1.9x speed, 0.9x scale, 0.7x dmg, +20 pts). Dresses in varied outfits with leaner proportions.
- **Heavy / Brute** *(existing, restyled in v10.27)*: Armoured mini-boss every 4 rounds (`ztype = "brute"`, 6.0x HP, 0.75x speed, 1.45x scale, 1.4x dmg, 50% body armour, +500 pts, drops RESTOCK). Dark navy-steel plates (`#0B0F1A` steel), cyan eyes, magenta rim light + glowing magenta weak-point skull halo.
- **Bloater** *(existing)*: Swollen toxic carrier (`ztype = "bloater"`, round 4+, 1.6x HP, 0.7x speed, +60 pts); bursts into a lingering gas cloud.
- **Glowing Special** *(landing in v10.27)*: Anomalous rift-touched infected (`ztype = "special"`, spawns round 5+, conservative stats: 1.35x HP, 1.25x speed, 1.06x scale, 1.1x dmg, +80 pts). Stronger cyan/magenta emissive rim overlay + shared glowing cyan/magenta chest & shoulder accents (no per-zombie dynamic light, mobile-safe).
- **Nightcourser** *(existing)*: Low four-legged pack runner on special rounds (`ztype = "courser"`).
- **Warden** *(existing)*: Boss tier (`ztype = "warden"`).

## 5. How Zombies Are Built in This Codebase
- **Base Rigs:** Two CC0 Quaternius rigged characters (`zombie_a` with full spine/limb bones + `Crawl` clip; `zombie_b` simpler `Body`/`Arm`/`Leg` rig) loaded via `scripts/game/model_lib.gd`.
- **Type Data & Spawn Rules (`scripts/rules/zombie_types.gd`):** Pure data dictionary `ZombieTypes.ALL` (keys: `hp`, `speed`, `scale`, `dmg`, `armor`, `tint`, `points`) and pure spawn functions `pick(round, roll)`, `sprinter_chance`, `bloater_chance`, plus `crawler_chance` / `special_chance` *(landing in v10.27)*.
- **Legacy Visual Rules (`scripts/rules/undead_look.gd`):** v10.4 + v10.21 grim restyle rules (corpse texture desaturation `corpse_tex`, gaunt scales, head shrinking, base wound level 1). Keep `UndeadLook` intact so existing v10.4/v10.21 GUT tests remain green.
- **Varied Horde System (`scripts/rules/horde_look.gd`, *landing in v10.27*):**
  - `HordeLook.enabled` capture toggle (`false` restores v10.26 look for clean before/after comparisons).
  - `HordeLook.ARCHETYPES`, `SKIN_TINTS`, `ARCH_SCALE`, `ARCH_HUNCH`, `archetype_parts(arch, variant)`, `pick_archetype(last, roll)`, `eye_color`, `eye_mat`, `rim_color`, `rim_strength`.
- **Runtime Zombie Node (`scripts/game/zombie.gd`):**
  - `_skin_mat(src, type, idx)`: Cached `StandardMaterial3D` per `(src, type, skin_idx, grim, horde)` with desaturated corpse atlas + neutral `grime_tex()` detail.
  - `_eyes()`: Two unshaded glowing spheres on the `Head` bone using a shared cached `eye_mat`.
  - `_outfit()`: Attaches procedural outfit meshes (`shell`, `dome`, `brim`, `patch`, plus `mohawk`, `spike`, `bun` *landing in v10.27*) onto skeleton bones via `BoneAttachment3D` using `Zombie.FIT[variant]` coordinates. All unit meshes are cached in `Zombie._mesh_cache`; all cloth materials are cached in `Zombie._cloth_cache`.
  - `_dress()`: Type-specific armour plates (`brute`/`warden`), pustules (`bloater`), or neon core/shoulder accents (`special`, *landing in v10.27*), using shared cached materials.
  - `_apply_rim()` + `shaders/zombie_rim.gdshader`: Lamp-independent unshaded rim + wound-sheen overlay. Shared `ShaderMaterial` per `(bucket, wound_level)` with per-instance `wound_id` shader param so batching stays intact.
  - `_become_crawler(silent)`: Collapses legs, lowers capsule to `height = 0.9`, plays `Crawl` clip (or procedural prone crawl on `zombie_b`).
- **Procedural Pose Layer (`scripts/game/zombie_pose.gd`):** `SkeletonModifier3D` adding per-zombie spine hunch, asymmetric torso lurch, head twitch, and arm reach.
- **Wave Spawning (`scripts/game/game.gd`):** `spawn_zombie(win_id, ztype)` tracks `_last_archetype` *(landing in v10.27)* and calls `HordeLook.pick_archetype(_last_archetype, rng.randi())` to prevent adjacent duplicate archetypes.

## 6. Step-by-Step: Adding a New Archetype or Roster Type

### Adding a New Walker Archetype
1. **Register ID & Proportions:** Add the archetype string to `HordeLook.ARCHETYPES`, plus entries in `HordeLook.ARCH_SCALE` (height/width variation) and `HordeLook.ARCH_HUNCH` (spine bend) in `scripts/rules/horde_look.gd`.
2. **Build Procedural Parts:** Add a `match arch:` branch in `HordeLook.archetype_parts(arch, v)` using `Zombie.FIT[v]` anchors (`chest`, `hips`, `head`, `badge_z`) and shared unit shapes (`"shell"`, `"dome"`, `"brim"`, `"patch"`, `"mohawk"`, `"spike"`, `"bun"`). Keep colors gritty and darkened — only intentional neon accents (like punk mohawk) should set `emissive = true`.
3. **Keep Mobile Performance Clean:** Reuse `Zombie.part_mesh(shape)` and `Zombie.cloth_mat(color, emissive)`. **Never** allocate unique `StandardMaterial3D`s or `OmniLight3D`s per zombie. Keep part count around 5–8 per archetype.
4. **Add Unit Tests:** Update `tests/test_v10_27.gd` (or add a new version test) verifying the new archetype is in `ARCHETYPES`, builds valid bones on both `zombie_a` and `zombie_b`, and never repeats adjacently.
5. **Verify Visually:** Run headless GUT tests, `--check`, and a lineup + crowd capture on both `VOZ_PRESET=high` and `VOZ_PRESET=low`. Inspect the PNGs to confirm silhouette readability from across the Victory Diner.

### Adding a New Special Roster Type
1. **Stats & Spawn Chance:** Add an entry to `ZombieTypes.ALL` (all 7 keys: `hp`, `speed`, `scale`, `dmg`, `armor`, `tint`, `points`) and conservative chance helper in `scripts/rules/zombie_types.gd`. Keep `ZombieTypes.pick(round, roll)` backward-compatible with `tests/test_v5.gd` (e.g., `roll = 0.99` stays `"walker"`).
2. **Behavior & Dressing:** Handle the new `ztype` in `Zombie.setup()`, `Zombie._ready()`, and `Zombie._dress()` (using shared cached materials). Ensure `_skin_mat()` luminance stays `> 0.42` if checked by `test_v7_1.gd`.
3. **Balance & Sim Check:** Update `README.md` roster table and `scripts/game/help_panel.gd`. Run a 20-game `--sim=10` batch (10 branch vs 10 main) to confirm no stuck-respawn or difficulty regressions.

## 7. Do's and Don'ts
- **DO** keep every asset, name, audio clip, and shader 100% original IP.
- **DO** share meshes and materials across zombies (`_mesh_cache`, `_cloth_cache`, `_skin_cache`, `_rim_mats`, `_dress_mats`).
- **DO** keep cyan eyes (`#00E5FF`) and magenta rim (`#FF2BD6`) consistent across all types.
- **DO** preserve `UndeadLook` and `Zombie.RIM_COLOR` legacy APIs so older GUT regression tests stay green.
- **DON'T** add per-zombie `OmniLight3D` nodes on common walkers/runners/crawlers/specials (kills low-preset mobile FPS).
- **DON'T** use bright cartoon saturation, orange skin tints, or white backgrounds.
- **DON'T** let waves spawn identical clone crowds back-to-back.
