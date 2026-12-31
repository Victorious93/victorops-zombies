class_name AtmosLook
## v10.5 atmosphere (original): burning-barrel embers, neon accent strips in the fleet palette, and
## low ground-fog sheets. Quality tiers keep phones fast: Low has emissive neon only (no extra lights,
## a thin ember stream, no fog sheets); Medium adds accent lights; High adds fog sheets and more embers.

const BG := Color(0.043, 0.059, 0.102)        ## #0B0F1A fleet background
const CYAN := Color(0.0, 0.898, 1.0)          ## #00E5FF
const MAGENTA := Color(1.0, 0.169, 0.839)     ## #FF2BD6
const EMBER := Color(1.0, 0.45, 0.1)
const FIRE := Color(1.0, 0.55, 0.2)
const EMBER_HOT := Color(1.0, 0.85, 0.45)     ## v10.6: ember birth colour (HDR-boosted in the material)

## Burning barrels on Main Street and in the courtyard (open-air, out of the zombie lanes).
const BARRELS := [Vector3(27.4, 0, -6.0), Vector3(44.6, 0, -13.2), Vector3(27.4, 0, 28.4), Vector3(44.6, 0, 16.5)]
## Neon accent strips on shop fronts: [position, size, colour index 0 = cyan, 1 = magenta, yaw].
const NEON_STRIPS := [
	[Vector3(45.74, 3.2, -11.5), Vector3(0.06, 0.08, 6.0), 0, 0.0],
	[Vector3(45.74, 3.4, -2.5), Vector3(0.06, 0.08, 6.5), 1, 0.0],
	[Vector3(45.74, 3.0, 6.0), Vector3(0.06, 0.08, 5.5), 0, 0.0],
	[Vector3(36.0, 3.6, 29.74), Vector3(9.0, 0.08, 0.06), 1, 0.0],
	[Vector3(26.26, 2.9, -6.0), Vector3(0.06, 0.08, 4.0), 1, 0.0],
]
## Ground-fog sheets across the lanes and diner (High only): [centre, size].
const FOG_SHEETS := [
	[Vector3(3, 0.16, 2), Vector2(12, 13)], [Vector3(0, 0.28, -18), Vector2(17, 13)],
	[Vector3(36, 0.35, -3), Vector2(18, 22)], [Vector3(36, 0.35, 20), Vector2(18, 18)], [Vector3(36, 0.6, -6), Vector2(16, 18)],
]

static func neon_color(i: int) -> Color: return CYAN if i == 0 else MAGENTA

## Per-tier knobs. Unknown presets fall back to Medium.
static func tier(preset: String) -> Dictionary:
	match preset:
		"low": return {"embers": 14, "ember_size": 0.075, "accent_lights": false, "fire_lights": false, "fog_sheets": false, "neon_energy": 2.6}
		"high": return {"embers": 48, "ember_size": 0.095, "accent_lights": true, "fire_lights": true, "fog_sheets": true, "neon_energy": 3.2}
		_: return {"embers": 28, "ember_size": 0.09, "accent_lights": true, "fire_lights": true, "fog_sheets": false, "neon_energy": 3.0}

## Extra OmniLights this pass adds on a tier (kept small so Low stays inside its light budget).
static func light_count(preset: String) -> int:
	var t := tier(preset)
	return (BARRELS.size() if t.fire_lights else 0) + (NEON_STRIPS.size() if t.accent_lights else 0)

## Fire flicker: two detuned sines + a slow wander, always in 0.55..1.25.
static func fire_flicker(time: float, seed: float) -> float:
	var v := 0.9 + 0.18 * sin(time * 11.0 + seed * 3.1) + 0.12 * sin(time * 17.3 + seed) + 0.05 * sin(time * 2.1 + seed * 0.7)
	return clampf(v, 0.55, 1.25)
