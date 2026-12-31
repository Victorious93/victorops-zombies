class_name UndeadLook
## v10.4 original undead appearance (no Activision / Call of Duty content).
## Shambling soldiers and Ashgrove townsfolk: rotting grey-green skin, neon eyes, torn outfits, tint variety.

const NEON_CYAN := Color(0.0, 0.9, 1.0)
const NEON_MAGENTA := Color(1.0, 0.17, 0.84)
const NEON_AMBER := Color(1.0, 0.7, 0.18)
const OUTFITS := ["worker", "labcoat", "guard", "rags", "soldier", "diner", "mechanic"]
## Rotting grey-green, slightly desaturated; green stays >= red so skins never go orange.
const SKINS := [
	Color(0.62, 0.72, 0.56), Color(0.58, 0.64, 0.58), Color(0.66, 0.68, 0.54), Color(0.55, 0.63, 0.60),
	Color(0.64, 0.70, 0.60), Color(0.52, 0.60, 0.57), Color(0.68, 0.72, 0.58), Color(0.58, 0.62, 0.64),
]

## v10.21 grim restyle. The v10.4 undead read as cartoon toys: bright green atlas skin, red shirts, rounded hard hats and
## caps. Grim mode desaturates and darkens the skin atlas (corpse greys, bruised and blue-grey tones), drops the hats,
## dulls and dirties the clothes, makes walkers and sprinters gaunt (thinner, a little taller), lowers the self-fill so
## they come out of the dark as silhouettes, and starts every body with some dried blood. [member grim] off = v10.4.
static var grim := true
const GRIM_SKINS := [   ## corpse grey, blue-grey, bruised grey, faint green. Luminance stays over the v7.1 0.42 floor (readable in the dark), green >= red (never orange)
	Color(0.50, 0.50, 0.48), Color(0.45, 0.47, 0.52), Color(0.48, 0.47, 0.49), Color(0.43, 0.48, 0.43),
	Color(0.50, 0.49, 0.46), Color(0.44, 0.46, 0.50), Color(0.47, 0.49, 0.46), Color(0.48, 0.46, 0.50),
]
const GRIM_SAT := -0.72        ## Image.adjust_bcs saturation offset: keeps about a quarter of the atlas colour
const GRIM_BRIGHT := -0.2      ## and darkens it
const GRIM_FILL := 0.06        ## self-fill emission (v10.4: 0.12)
const GRIM_BASE_WOUND := 1     ## healthy undead already show some dried blood (wound level 1 of 3)
const GAUNT := Vector3(0.9, 1.03, 0.9)
const GAUNT_SPRINTER := Vector3(0.78, 1.05, 0.78)

const HEAD_SCALE := 0.76       ## the Quaternius heads are chibi-sized; this brings them nearer adult proportions

## Head bone scale: walkers and sprinters only (Brutes keep the big ember-lit skull that is their weak point).
static func head_scale(type: String) -> float:
	if not grim or type == "brute" or type == "warden" or ZombieTypes.is_beast(type) or type == "bloater": return 1.0
	return HEAD_SCALE

## Brutes, Wardens and Bloaters keep the v10.4 tints (their type tint already darkens them to the readability floor).
static func skin_tint(idx: int, fallback: Array, type := "walker") -> Color:
	var pal: Array = GRIM_SKINS if grim and not (type in ["brute", "warden", "bloater"]) else fallback
	return pal[posmod(idx, pal.size())]

static func body_scale(type: String) -> Vector3:
	match type:
		"sprinter": return GAUNT_SPRINTER if grim else Vector3(0.82, 1.0, 0.82)
		"brute", "warden": return Vector3(1.25, 1.0, 1.2)
		"bloater": return Vector3(1.55, 0.95, 1.5)
		"courser", "wisp": return Vector3.ONE
	return GAUNT if grim else Vector3.ONE

## Hats and caps ("dome", "brim") are left off in grim mode; torn shirts, coats and patches stay.
static func keeps_part(shape: String) -> bool:
	return not grim or (shape != "dome" and shape != "brim")

## Dull, dirty clothes: less saturated and darker, and nothing glows.
static func grim_cloth(c: Color) -> Color:
	if not grim: return c
	return Color.from_hsv(c.h, c.s * 0.55, c.v * 0.62, c.a)

static func cloth_glows(emissive: bool) -> bool:
	return emissive and not grim

static func fill() -> float:
	return GRIM_FILL if grim else 0.12

static func base_wound() -> int:
	return GRIM_BASE_WOUND if grim else 0

static var _corpse_cache := {}
## Desaturated, darker copy of a skin atlas (cached per source texture). Returns [param src] if it cannot be read.
static func corpse_tex(src: Texture2D) -> Texture2D:
	if src == null or not grim: return src
	var k := src.get_instance_id()
	if not _corpse_cache.has(k):
		var img := src.get_image()
		if img == null: _corpse_cache[k] = src; return src
		img = img.duplicate()
		if img.is_compressed() and img.decompress() != OK: _corpse_cache[k] = src; return src
		img.clear_mipmaps()
		if img.get_format() != Image.FORMAT_RGBA8 and img.get_format() != Image.FORMAT_RGB8: img.convert(Image.FORMAT_RGBA8)
		img.adjust_bcs(1.0 + GRIM_BRIGHT, 1.08, 1.0 + GRIM_SAT)
		img.generate_mipmaps()
		_corpse_cache[k] = ImageTexture.create_from_image(img)
	return _corpse_cache[k]

## v10.28: walkers and sprinters are the human Quaternius bodies (HumanModel), men and women mixed.
## Crawlers and Specials (fitted to zombie_a), Brutes, Wardens, Bloaters and Nightcoursers keep their bodies. Off = the cartoon pair.
static var humans := true
const WOMEN_SHARE := 0.45

static func pick_variant(type: String, roll: float) -> String:
	if type == "brute" or type == "warden" or ZombieTypes.is_beast(type): return "zombie_a"
	if type == "bloater": return "zombie_b"
	if humans and (type == "walker" or type == "sprinter"): return "human_f" if roll < WOMEN_SHARE else "human_m"
	return "zombie_b" if roll < 0.35 else "zombie_a"

## Head bone scale for a type on a given model: the human bodies already have adult heads.
static func head_scale_for(type: String, variant: String) -> float:
	return 1.0 if variant.begins_with("human_") else head_scale(type)

static func pick_outfit(type: String, roll: int) -> String:
	if type == "" or ZombieTypes.is_heavy(type) or type == "bloater" or ZombieTypes.is_beast(type): return ""
	return OUTFITS[posmod(roll, OUTFITS.size())]

## Soft colour jitter so a crowd in the same outfit does not look cloned.
static func tint_cloth(base: Color, outfit: String, seed: int) -> Color:
	var rs := RandomNumberGenerator.new()
	rs.seed = seed * 7919 + outfit.hash()
	var h := base.h + rs.randf_range(-0.04, 0.04)
	var s := clampf(base.s * rs.randf_range(0.82, 1.08), 0.0, 1.0)
	var v := clampf(base.v * rs.randf_range(0.78, 1.06), 0.12, 0.95)
	return Color.from_hsv(fposmod(h, 1.0), s, v, base.a)

## Cyan by default; magenta or amber on later and special / elite rounds.
static func eye_color(round: int, type: String) -> Color:
	if type == "courser": return NEON_AMBER
	if type == "wisp": return Color(0.45, 0.85, 1.0)
	if type == "brute" or type == "warden": return NEON_AMBER
	if type == "bloater": return Color(0.45, 1.0, 0.2)
	if WaveSequence.is_special(round): return NEON_MAGENTA
	if round >= 8: return NEON_MAGENTA if (round % 2) == 0 else NEON_AMBER
	return NEON_CYAN

static var _eye_cache := {}
static func eye_mat(col: Color) -> StandardMaterial3D:
	var k := col.to_html(false)
	if not _eye_cache.has(k):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = col * 2.0
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 2.4
		_eye_cache[k] = m
	return _eye_cache[k]

static func missing_jaw(roll: float) -> bool:
	return roll < 0.16

static func walker_hunch(roll: float) -> float:
	return lerpf(0.38, 0.62, clampf(roll, 0.0, 1.0))

static func sprinter_lurch() -> float:
	return 0.16   ## a staggering run, more roll than a clean sprint
