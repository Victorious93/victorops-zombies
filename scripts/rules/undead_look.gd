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

static func pick_variant(type: String, roll: float) -> String:
	if type == "brute" or type == "warden" or type == "courser": return "zombie_a"
	if type == "bloater": return "zombie_b"
	return "zombie_b" if roll < 0.35 else "zombie_a"

static func pick_outfit(type: String, roll: int) -> String:
	if type == "" or ZombieTypes.is_heavy(type) or type == "bloater" or type == "courser": return ""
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
