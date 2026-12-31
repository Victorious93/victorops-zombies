class_name HordeLook
## v10.27 varied undead horde (100% original IP, fleet dark-neon horror palette).
## Mixes 8 distinct townsfolk walker archetypes (different outfits, silhouettes, heights, hunches,
## hair/hats/accessories, and grey-green decayed skin tints) so a wave reads as a crowd of different
## people rather than clones. Consistent cyan (#00E5FF) eyes and magenta (#FF2BD6) rim light across
## every roster type (walker, crawler, sprinter, brute, bloater, special, courser, warden).
## Visual-only toggle: HordeLook.enabled = false restores the v10.26 look for before/after captures.

static var enabled := true
## v10.28 capture toggle: false restores the v10.27 horde (smaller heads, no face parts, stronger magenta glow).
static var sharp := true

const BASE_NAVY := Color(0.043, 0.059, 0.102)      ## #0B0F1A
const EYE_CYAN := Color(0.0, 0.898, 1.0)           ## #00E5FF
const RIM_MAGENTA := Color(1.0, 0.169, 0.839)      ## #FF2BD6 (v10.44: the special only)
## v10.44 (owner, 2026-12-30: the undead "look like they're glowing instead of wounds"): ordinary undead get a dull
## grey-blue dusk edge for their outline instead of the hot pink one, and their punk hair is dark matted crimson.
const RIM_DUSK := Color(0.30, 0.33, 0.36)
const MATTED := Color(0.24, 0.05, 0.05)
const RIM_STRENGTH := 0.34
const SPECIAL_RIM_STRENGTH := 0.72
## v10.28 softer magenta rim so the body and outfit read through the edge light.
const RIM_STRENGTH_SHARP := 0.18
const SPECIAL_RIM_STRENGTH_SHARP := 0.28
## Head bone scale when sharp: larger than the v10.21 0.76 chibi reduction, still under the raw cartoon head.
const HEAD_SCALE_SHARP := 0.94

## 8 distinct walker archetypes matching the approved v10.27 horde art direction.
const ARCHETYPES: Array[String] = [
	"laborer",
	"nurse",
	"business",
	"farmer",
	"punk",
	"waitress",
	"mechanic",
	"elderly",
]

## Grey-green decayed skin tints: luminance stays above the 0.42 dark-room floor, green >= red (never orange).
const SKIN_TINTS: Array[Color] = [
	Color(0.45, 0.51, 0.44),
	Color(0.48, 0.53, 0.46),
	Color(0.43, 0.49, 0.45),
	Color(0.50, 0.54, 0.47),
	Color(0.44, 0.50, 0.48),
	Color(0.47, 0.52, 0.43),
	Color(0.46, 0.50, 0.46),
	Color(0.49, 0.53, 0.45),
]

## Body proportion variation per archetype (multiplied onto the type's base silhouette scale).
const ARCH_SCALE := {
	"laborer":  Vector3(1.04, 1.02, 1.04),
	"nurse":    Vector3(0.88, 0.96, 0.88),
	"business": Vector3(0.96, 1.04, 0.96),
	"farmer":   Vector3(1.05, 1.00, 1.03),
	"punk":     Vector3(0.92, 1.01, 0.92),
	"waitress": Vector3(0.86, 0.94, 0.86),
	"mechanic": Vector3(1.06, 1.00, 1.04),
	"elderly":  Vector3(0.89, 0.90, 0.90),
}

## Resting forward spine hunch per archetype (radians).
const ARCH_HUNCH := {
	"laborer":  0.56,
	"nurse":    0.40,
	"business": 0.34,
	"farmer":   0.46,
	"punk":     0.42,
	"waitress": 0.38,
	"mechanic": 0.48,
	"elderly":  0.64,
}

## Which roster types dress in the 8 townsfolk archetypes.
static func uses_archetype(ztype: String) -> bool:
	return ztype in ["walker", "sprinter", "crawler", "special"]

## Wave picker: selects an archetype from ARCHETYPES without repeating [param last] back-to-back.
static func pick_archetype(last: String, roll: int) -> String:
	var n := ARCHETYPES.size()
	var idx := posmod(roll, n)
	if ARCHETYPES[idx] == last and n > 1:
		idx = (idx + 1 + posmod(roll / n, n - 1)) % n
	return ARCHETYPES[idx]

static func skin_tint(idx: int) -> Color:
	return SKIN_TINTS[posmod(idx, SKIN_TINTS.size())]

static func archetype_scale(arch: String) -> Vector3:
	return ARCH_SCALE.get(arch, Vector3.ONE)

static func archetype_hunch(arch: String) -> float:
	return float(ARCH_HUNCH.get(arch, 0.44))

static func eye_color(_ztype := "walker") -> Color:
	return EYE_CYAN

static func eye_energy(ztype := "walker") -> float:
	return 4.2 if ztype == "special" else 2.6

static func rim_color(ztype := "walker") -> Color:
	return RIM_MAGENTA if ztype == "special" else RIM_DUSK

static func rim_strength(ztype := "walker") -> float:
	if sharp:
		return SPECIAL_RIM_STRENGTH_SHARP if ztype == "special" else RIM_STRENGTH_SHARP
	return SPECIAL_RIM_STRENGTH if ztype == "special" else RIM_STRENGTH

static func head_scale_for(ztype: String, base: float) -> float:
	if not enabled or not sharp: return base
	if base >= 0.999: return base
	return HEAD_SCALE_SHARP


static var _skin_normal: Texture2D
## Subtle shared skin normal (one 32px noise map) so faces and cloth catch a little shading without extra lights.
static func skin_normal() -> Texture2D:
	if _skin_normal == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGB8)
		for y in 32:
			for x in 32:
				var n := sin(float(x) * 0.7) * cos(float(y) * 0.55) * 0.5 + 0.5
				img.set_pixel(x, y, Color(0.5 + (n - 0.5) * 0.35, 0.5 + (n - 0.5) * 0.25, 1.0))
		img.generate_mipmaps()
		_skin_normal = ImageTexture.create_from_image(img)
	return _skin_normal

static var _eye_mats := {}
static func eye_mat(ztype := "walker") -> StandardMaterial3D:
	var k := "special" if ztype == "special" else "std"
	if not _eye_mats.has(k):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = EYE_CYAN * (2.6 if k == "special" else 2.0)
		m.emission_enabled = true
		m.emission = EYE_CYAN
		m.emission_energy_multiplier = eye_energy(ztype)
		_eye_mats[k] = m
	return _eye_mats[k]

## Procedural outfit parts for each of the 8 archetypes.
## Format matches Zombie.outfit_parts: [bone, shape, size, center, color, emissive].
## Shapes: "shell" (cylinder torso/skirt/coat), "dome" (head/hair/cap crown), "brim" (visor/brim),
## "patch" (box apron/tie/badge/strap/collar/stain), "mohawk" (prism/fin crest), "spike" (cone stud), "bun" (hair bun).
## Coordinates use Zombie.FIT[v] so every bone exists on both zombie_a and zombie_b.
static func archetype_parts(arch: String, v := "zombie_a") -> Array:
	if not Zombie.FIT.has(v): return []
	var f: Dictionary = Zombie.FIT[v]
	var ch: Array = f.chest
	var hp: Array = f.hips
	var hd: Array = f.head
	var c: Vector3 = ch[1]; var cs: Vector3 = ch[2]
	var hc: Vector3 = hp[1]; var hs_hp: Vector3 = hp[2]
	var h: Vector3 = hd[1]; var hs: Vector3 = hd[2]
	var bz: float = f.badge_z
	var top := c.y + cs.y * 0.28
	var blood := Color(0.26, 0.04, 0.04)
	match arch:
		"laborer":
			# Hunched bald dockworker/factory hand: torn long dark olive-slate coat over grimy shirt, ragged trousers, blood stains.
			return [
				[ch[0], "shell", cs * Vector3(1.06, 1.12, 1.06), c, Color(0.18, 0.21, 0.19), false],
				[hp[0], "shell", hs_hp * Vector3(1.08, 1.75, 1.08), hc - Vector3(0, hs_hp.y * 0.35, 0), Color(0.15, 0.17, 0.16), false],
				[ch[0], "patch", Vector3(cs.x * 0.26, cs.y * 0.78, 0.03), Vector3(0.0, c.y, bz), Color(0.42, 0.41, 0.36), false],
				[ch[0], "patch", Vector3(0.14, 0.16, 0.035), Vector3(cs.x * 0.16, c.y - 0.03, bz + 0.008), blood, false],
				[hp[0], "patch", Vector3(0.16, 0.14, 0.035), Vector3(-hs_hp.x * 0.14, hc.y - 0.08, bz), blood, false],
			]
		"nurse":
			# Female undead nurse: matted dark hair, mid-century stained off-white/pale-teal dress + skirt, waist belt, name badge, vintage cap.
			return [
				[ch[0], "shell", cs * Vector3(0.98, 1.02, 0.98), c, Color(0.64, 0.68, 0.66), false],
				[hp[0], "shell", hs_hp * Vector3(1.12, 1.85, 1.12), hc - Vector3(0, hs_hp.y * 0.42, 0), Color(0.60, 0.64, 0.62), false],
				[hp[0], "shell", Vector3(hs_hp.x * 1.10, 0.065, hs_hp.z * 1.10), hc + Vector3(0, hs_hp.y * 0.42, 0), Color(0.12, 0.14, 0.20), false],
				[ch[0], "patch", Vector3(0.09, 0.06, 0.025), Vector3(-cs.x * 0.18, top, bz), Color(0.16, 0.48, 0.56), false],
				[ch[0], "patch", Vector3(0.18, 0.15, 0.03), Vector3(cs.x * 0.10, c.y - 0.05, bz + 0.005), blood, false],
				[hd[0], "dome", hs * Vector3(1.03, 0.88, 1.03), h + Vector3(0, hs.y * 0.06, -hs.z * 0.10), Color(0.10, 0.09, 0.10), false],
				[hd[0], "patch", Vector3(hs.x * 0.68, hs.y * 0.48, hs.z * 0.26), h + Vector3(0, hs.y * 0.42, -hs.z * 0.06), Color(0.76, 0.78, 0.76), false],
				[hd[0], "patch", Vector3(hs.x * 0.18, hs.y * 0.18, hs.z * 0.06), h + Vector3(0, hs.y * 0.42, hs.z * 0.08), Color(0.55, 0.08, 0.10), false],
			]
		"business":
			# Business suit: dark charcoal-navy jacket & trousers, white shirt front, loose crimson tie, slicked dark hair.
			return [
				[ch[0], "shell", cs * Vector3(1.03, 1.06, 1.03), c, Color(0.11, 0.13, 0.19), false],
				[hp[0], "shell", hs_hp * Vector3(1.04, 1.45, 1.04), hc - Vector3(0, hs_hp.y * 0.22, 0), Color(0.09, 0.11, 0.16), false],
				[ch[0], "patch", Vector3(cs.x * 0.26, cs.y * 0.76, 0.03), Vector3(0.0, c.y + 0.02, bz), Color(0.74, 0.75, 0.73), false],
				[ch[0], "patch", Vector3(0.065, cs.y * 0.78, 0.042), Vector3(0.02, c.y - 0.01, bz + 0.012), Color(0.68, 0.10, 0.12), false],
				[hd[0], "dome", hs * Vector3(1.01, 0.72, 1.01), h + Vector3(0, hs.y * 0.14, -hs.z * 0.06), Color(0.09, 0.09, 0.10), false],
				[ch[0], "patch", Vector3(0.11, 0.10, 0.035), Vector3(-cs.x * 0.18, c.y + 0.03, bz + 0.008), blood, false],
			]
		"farmer":
			# Farmer: faded flannel shirt, denim overalls (bib + straps + trousers), two-tone trucker cap.
			return [
				[ch[0], "shell", cs * Vector3(1.01, 1.00, 1.01), c, Color(0.46, 0.26, 0.18), false],
				[hp[0], "shell", hs_hp * Vector3(1.08, 1.55, 1.08), hc - Vector3(0, hs_hp.y * 0.25, 0), Color(0.16, 0.28, 0.44), false],
				[ch[0], "patch", Vector3(cs.x * 0.44, cs.y * 0.62, 0.045), Vector3(0.0, c.y - 0.04, bz + 0.005), Color(0.17, 0.30, 0.46), false],
				[ch[0], "patch", Vector3(0.055, cs.y * 0.42, 0.04), Vector3(-cs.x * 0.16, c.y + cs.y * 0.24, bz + 0.005), Color(0.17, 0.30, 0.46), false],
				[ch[0], "patch", Vector3(0.055, cs.y * 0.42, 0.04), Vector3(cs.x * 0.16, c.y + cs.y * 0.24, bz + 0.005), Color(0.17, 0.30, 0.46), false],
				[hd[0], "dome", hs * Vector3(1.04, 0.82, 1.04), h + Vector3(0, hs.y * 0.18, -hs.z * 0.02), Color(0.42, 0.16, 0.14), false],
				[hd[0], "brim", Vector3(hs.x * 0.82, 0.035, hs.z * 0.62), h + Vector3(0, hs.y * 0.20, hs.z * 0.48), Color(0.28, 0.11, 0.10), false],
			]
		"punk":
			# Punk: spiked black leather jacket, torn dark jeans, silver shoulder spikes, matted dark red mohawk (v10.44).
			return [
				[ch[0], "shell", cs * Vector3(1.04, 1.02, 1.04), c, Color(0.08, 0.08, 0.10), false],
				[hp[0], "shell", hs_hp * Vector3(1.02, 1.35, 1.02), hc - Vector3(0, hs_hp.y * 0.18, 0), Color(0.11, 0.12, 0.16), false],
				[hp[0], "shell", Vector3(hs_hp.x * 1.07, 0.06, hs_hp.z * 1.07), hc + Vector3(0, hs_hp.y * 0.40, 0), Color(0.55, 0.57, 0.62), false],
				[ch[0], "spike", Vector3(0.07, 0.13, 0.07), Vector3(-cs.x * 0.46, c.y + cs.y * 0.44, c.z), Color(0.72, 0.74, 0.78), false],
				[ch[0], "spike", Vector3(0.07, 0.13, 0.07), Vector3(cs.x * 0.46, c.y + cs.y * 0.44, c.z), Color(0.72, 0.74, 0.78), false],
				[ch[0], "patch", Vector3(0.09, cs.y * 0.65, 0.03), Vector3(0.0, c.y, bz), Color(0.32, 0.08, 0.24), false],
				[hd[0], "mohawk", Vector3(hs.x * 0.18, hs.y * 0.85, hs.z * 1.08), h + Vector3(0, hs.y * 0.44, 0.0), MATTED, false],
			]
		"waitress":
			# Waitress: dusty-pink retro diner dress + skirt, white half-apron, dark hair bob, frilly white cap.
			return [
				[ch[0], "shell", cs * Vector3(0.98, 1.00, 0.98), c, Color(0.66, 0.30, 0.44), false],
				[hp[0], "shell", hs_hp * Vector3(1.16, 1.75, 1.16), hc - Vector3(0, hs_hp.y * 0.38, 0), Color(0.62, 0.27, 0.40), false],
				[hp[0], "patch", Vector3(hs_hp.x * 0.86, hs_hp.y * 1.35, 0.05), Vector3(0.0, hc.y - hs_hp.y * 0.22, bz + 0.02), Color(0.76, 0.74, 0.70), false],
				[hp[0], "patch", Vector3(0.14, 0.12, 0.055), Vector3(-hs_hp.x * 0.12, hc.y - 0.05, bz + 0.025), blood, false],
				[hd[0], "dome", hs * Vector3(1.04, 0.86, 1.04), h + Vector3(0, hs.y * 0.06, -hs.z * 0.08), Color(0.14, 0.09, 0.08), false],
				[hd[0], "patch", Vector3(hs.x * 0.72, hs.y * 0.32, hs.z * 0.20), h + Vector3(0, hs.y * 0.42, hs.z * 0.04), Color(0.80, 0.79, 0.76), false],
			]
		"mechanic":
			# Mechanic: greasy navy work jacket / jumpsuit, tool belt, chest name patch, dark work cap.
			return [
				[ch[0], "shell", cs * Vector3(1.05, 1.06, 1.05), c, Color(0.14, 0.22, 0.34), false],
				[hp[0], "shell", hs_hp * Vector3(1.08, 1.55, 1.08), hc - Vector3(0, hs_hp.y * 0.26, 0), Color(0.12, 0.19, 0.30), false],
				[hp[0], "shell", Vector3(hs_hp.x * 1.12, 0.08, hs_hp.z * 1.12), hc + Vector3(0, hs_hp.y * 0.40, 0), Color(0.10, 0.08, 0.07), false],
				[ch[0], "patch", Vector3(0.11, 0.065, 0.028), Vector3(-cs.x * 0.18, top, bz), Color(0.68, 0.50, 0.18), false],
				[hd[0], "dome", hs * Vector3(1.03, 0.76, 1.03), h + Vector3(0, hs.y * 0.16, -hs.z * 0.02), Color(0.11, 0.16, 0.24), false],
				[hd[0], "brim", Vector3(hs.x * 0.76, 0.03, hs.z * 0.54), h + Vector3(0, hs.y * 0.18, hs.z * 0.44), Color(0.08, 0.11, 0.18), false],
			]
		"elderly":
			# Elderly townswoman: muted purple knit cardigan over pale blouse, dark long skirt, grey hair + grey bun at back.
			return [
				[ch[0], "shell", cs * Vector3(1.02, 1.05, 1.02), c, Color(0.38, 0.22, 0.46), false],
				[ch[0], "patch", Vector3(cs.x * 0.26, cs.y * 0.76, 0.03), Vector3(0.0, c.y, bz), Color(0.66, 0.64, 0.62), false],
				[hp[0], "shell", hs_hp * Vector3(1.14, 1.95, 1.14), hc - Vector3(0, hs_hp.y * 0.48, 0), Color(0.16, 0.15, 0.19), false],
				[hd[0], "dome", hs * Vector3(1.04, 0.84, 1.04), h + Vector3(0, hs.y * 0.08, -hs.z * 0.08), Color(0.62, 0.63, 0.65), false],
				[hd[0], "bun", Vector3(hs.x * 0.48, hs.y * 0.68, hs.z * 0.48), h + Vector3(0, hs.y * 0.06, -hs.z * 0.52), Color(0.66, 0.67, 0.70), false],
			]
	return []

## v10.28 readable face, in Head-bone local space (same frame as the eye spheres: +Z is the face).
## [shape, size, center, color]. Shared meshes and materials; skipped when sharp is off.
static func face_parts() -> Array:
	var socket := Color(0.07, 0.08, 0.08)
	var brow := Color(0.16, 0.18, 0.15)
	var nose := Color(0.34, 0.38, 0.32)
	var ear := Color(0.36, 0.40, 0.34)
	var jaw := Color(0.22, 0.24, 0.20)
	var tooth := Color(0.78, 0.76, 0.66)
	return [
		["patch", Vector3(0.15, 0.028, 0.035), Vector3(0.0, 0.178, 0.155), brow],
		# sockets sit behind the eye spheres (eyes at z 0.128, radius 0.021) so the cyan glow stays visible
		["patch", Vector3(0.058, 0.052, 0.012), Vector3(-0.046, 0.136, 0.112), socket],
		["patch", Vector3(0.058, 0.052, 0.012), Vector3(0.046, 0.136, 0.112), socket],
		["spike", Vector3(0.028, 0.046, 0.034), Vector3(0.0, 0.105, 0.168), nose],
		["dome", Vector3(0.034, 0.055, 0.028), Vector3(-0.118, 0.125, 0.02), ear],
		["dome", Vector3(0.034, 0.055, 0.028), Vector3(0.118, 0.125, 0.02), ear],
		["patch", Vector3(0.11, 0.036, 0.04), Vector3(0.0, 0.048, 0.150), jaw],
		["patch", Vector3(0.072, 0.016, 0.018), Vector3(0.0, 0.068, 0.166), tooth],
	]

## Extra outfit marks added only while sharp, so the v10.27 capture stays the old silhouette.
static func sharp_details(arch: String, v := "zombie_a") -> Array:
	if not Zombie.FIT.has(v): return []
	var f: Dictionary = Zombie.FIT[v]
	var ch: Array = f.chest
	var hp: Array = f.hips
	var hd: Array = f.head
	var c: Vector3 = ch[1]; var cs: Vector3 = ch[2]
	var hc: Vector3 = hp[1]; var hs_hp: Vector3 = hp[2]
	var h: Vector3 = hd[1]; var hs: Vector3 = hd[2]
	var bz: float = f.badge_z
	var top := c.y + cs.y * 0.28
	var btn := Color(0.55, 0.52, 0.42)
	match arch:
		"laborer":
			return [
				[ch[0], "patch", Vector3(cs.x * 0.55, 0.045, 0.04), Vector3(0.0, top + 0.02, bz), Color(0.28, 0.30, 0.26), false],
				[ch[0], "patch", Vector3(0.028, 0.028, 0.02), Vector3(0.0, c.y + 0.06, bz + 0.012), btn, false],
				[ch[0], "patch", Vector3(0.028, 0.028, 0.02), Vector3(0.0, c.y - 0.04, bz + 0.012), btn, false],
				[hp[0], "shell", Vector3(hs_hp.x * 1.12, 0.045, hs_hp.z * 1.12), hc + Vector3(0, hs_hp.y * 0.38, 0), Color(0.12, 0.09, 0.07), false],
			]
		"nurse":
			return [
				[ch[0], "patch", Vector3(cs.x * 0.42, 0.04, 0.035), Vector3(0.0, top, bz), Color(0.82, 0.84, 0.82), false],
				[ch[0], "patch", Vector3(0.026, 0.026, 0.02), Vector3(0.0, c.y + 0.04, bz + 0.01), Color(0.55, 0.62, 0.62), false],
				[ch[0], "patch", Vector3(0.026, 0.026, 0.02), Vector3(0.0, c.y - 0.06, bz + 0.01), Color(0.55, 0.62, 0.62), false],
			]
		"business":
			return [
				[ch[0], "patch", Vector3(0.07, 0.09, 0.03), Vector3(-0.045, top + 0.01, bz + 0.006), Color(0.78, 0.78, 0.74), false],
				[ch[0], "patch", Vector3(0.07, 0.09, 0.03), Vector3(0.055, top + 0.01, bz + 0.006), Color(0.78, 0.78, 0.74), false],
				[ch[0], "patch", Vector3(0.05, 0.04, 0.03), Vector3(0.01, top - 0.02, bz + 0.016), Color(0.55, 0.08, 0.10), false],
				[ch[0], "patch", Vector3(0.03, 0.03, 0.02), Vector3(-cs.x * 0.22, c.y - 0.02, bz + 0.01), btn, false],
			]
		"farmer":
			return [
				[ch[0], "patch", Vector3(0.04, 0.04, 0.025), Vector3(-cs.x * 0.16, c.y + cs.y * 0.08, bz + 0.02), Color(0.62, 0.55, 0.28), false],
				[ch[0], "patch", Vector3(0.04, 0.04, 0.025), Vector3(cs.x * 0.16, c.y + cs.y * 0.08, bz + 0.02), Color(0.62, 0.55, 0.28), false],
				[hp[0], "shell", Vector3(hs_hp.x * 1.12, 0.04, hs_hp.z * 1.12), hc + Vector3(0, hs_hp.y * 0.36, 0), Color(0.18, 0.12, 0.08), false],
			]
		"punk":
			return [
				[hd[0], "spike", Vector3(0.045, 0.11, 0.045), h + Vector3(0, hs.y * 0.62, hs.z * 0.18), MATTED, false],
				[hd[0], "spike", Vector3(0.045, 0.13, 0.045), h + Vector3(0, hs.y * 0.70, 0.0), MATTED, false],
				[hd[0], "spike", Vector3(0.045, 0.10, 0.045), h + Vector3(0, hs.y * 0.58, -hs.z * 0.18), MATTED, false],
				[ch[0], "patch", Vector3(cs.x * 0.5, 0.035, 0.03), Vector3(0.0, top, bz), Color(0.18, 0.16, 0.18), false],
				[hp[0], "patch", Vector3(0.05, 0.035, 0.03), Vector3(0.0, hc.y + hs_hp.y * 0.40, bz), Color(0.7, 0.72, 0.76), false],
			]
		"waitress":
			return [
				[ch[0], "patch", Vector3(cs.x * 0.36, 0.035, 0.03), Vector3(0.0, top, bz), Color(0.86, 0.84, 0.80), false],
				[hp[0], "shell", Vector3(hs_hp.x * 1.18, 0.035, hs_hp.z * 1.18), hc + Vector3(0, hs_hp.y * 0.42, 0), Color(0.82, 0.80, 0.76), false],
				[hp[0], "patch", Vector3(hs_hp.x * 0.7, 0.03, 0.02), Vector3(0.0, hc.y - hs_hp.y * 0.7, bz + 0.03), Color(0.88, 0.86, 0.82), false],
			]
		"mechanic":
			return [
				[ch[0], "patch", Vector3(cs.x * 0.48, 0.04, 0.035), Vector3(0.0, top, bz), Color(0.10, 0.14, 0.22), false],
				[ch[0], "patch", Vector3(0.03, cs.y * 0.7, 0.02), Vector3(0.0, c.y, bz + 0.008), Color(0.08, 0.10, 0.16), false],
				[hp[0], "patch", Vector3(0.07, 0.06, 0.04), Vector3(hs_hp.x * 0.28, hc.y + hs_hp.y * 0.38, bz), Color(0.28, 0.22, 0.12), false],
				[hp[0], "patch", Vector3(0.06, 0.05, 0.04), Vector3(-hs_hp.x * 0.30, hc.y + hs_hp.y * 0.36, bz), Color(0.22, 0.18, 0.10), false],
			]
		"elderly":
			return [
				[ch[0], "patch", Vector3(0.05, cs.y * 0.7, 0.025), Vector3(-cs.x * 0.12, c.y, bz + 0.01), Color(0.30, 0.16, 0.36), false],
				[ch[0], "patch", Vector3(0.05, cs.y * 0.7, 0.025), Vector3(cs.x * 0.12, c.y, bz + 0.01), Color(0.30, 0.16, 0.36), false],
				[ch[0], "patch", Vector3(0.026, 0.026, 0.02), Vector3(0.0, c.y + 0.05, bz + 0.016), Color(0.72, 0.68, 0.55), false],
				[ch[0], "patch", Vector3(0.026, 0.026, 0.02), Vector3(0.0, c.y - 0.05, bz + 0.016), Color(0.72, 0.68, 0.55), false],
				[ch[0], "patch", Vector3(cs.x * 0.4, 0.035, 0.03), Vector3(0.0, top, bz), Color(0.72, 0.70, 0.68), false],
			]
	return []
