class_name CombatLook
extends RefCounted
## v10.2 combat graphics pass: muzzle flashes, bullet impacts, warm street-lamp pools,
## mystery-crate / forge glow, and Low-quality readability. Purely cosmetic — no collision,
## navigation, damage or economy depends on it.

# ---------------------------------------------------------------- muzzle flash
## Elongated star + a crossed streak, with a short two-phase decay so the burst reads on Low (no glow).
const FLASH_SIZE := Vector2(0.30, 0.18)
const FLASH_STREAK := Vector2(0.40, 0.09)
const FLASH_CORE := Vector2(0.10, 0.10)
const FLASH_TIME := 0.075
const FLASH_FLICKER := 0.028
const FLASH_FLICKER_KEEP := 0.42
const FLASH_ENERGY_MIN := 4.2
const FLASH_ENERGY_MAX := 9.0
const FLASH_RANGE := 8.0

static func flash_energy(strength: float) -> float:
	return clampf(FLASH_ENERGY_MIN + strength * 2.4, FLASH_ENERGY_MIN, FLASH_ENERGY_MAX)

# ---------------------------------------------------------------- bullet impacts
const HOLE_SIZE_MIN := 0.09
const HOLE_SIZE_MAX := 0.14
const HOLE_HEAVY := 1.7
const IMPACT_FLASH_SIZE := 0.18
const IMPACT_FLASH_TIME := 0.08
const IMPACT_LIGHT_ENERGY := 2.6
const IMPACT_LIGHT_TIME := 0.09
const IMPACT_LIGHT_RANGE := 1.8
const SPARK_COUNT := 14
const DUST_COUNT := 8

static func spark_count(heavy: bool, scale: float) -> int:
	return maxi(3, int((20 if heavy else SPARK_COUNT) * clampf(scale, 0.25, 1.0)))

static func dust_count(heavy: bool, scale: float) -> int:
	return maxi(2, int((12 if heavy else DUST_COUNT) * clampf(scale, 0.25, 1.0)))

# ---------------------------------------------------------------- street lamps
const LAMP_WARM := Color(1.0, 0.70, 0.38)          ## outdoor sodium / amber
const LAMP_WARM_INDOOR := Color(1.0, 0.78, 0.52)   ## slightly softer indoors
const LAMP_ENERGY_MAIN := 2.7
const LAMP_ENERGY_EXTRA := 1.75
const LAMP_RANGE_MAIN := 12.0
const LAMP_RANGE_EXTRA := 8.5
## Pools stay cheap fake-baked cards. Strength lives in FacilityMap.POOL_STRENGTH (pinned by tests);
## these only retint and, on Low (no post-process glow), lift the card so the pool still reads.
const POOL_FRACTION := 0.82
const POOL_WARM := Color(1.0, 0.82, 0.55)
const POOL_BOOST_LOW := 1.35

static func pool_tint(light_color: Color, glow_on: bool) -> Color:
	var c := Color(light_color.r, light_color.g * 0.9, light_color.b * 0.72)
	c = c.lerp(POOL_WARM, 0.35)
	if not glow_on: c = Color(c.r, c.g, c.b) * POOL_BOOST_LOW
	return c

## Sodium flicker: almost steady, with a rare dip — not a disco strobe.
const FLICKER_DIP_CHANCE := 0.10
const FLICKER_DIP_MIN := 0.58
const FLICKER_DIP_MAX := 0.84
const FLICKER_STEADY_MIN := 0.94
const FLICKER_STEADY_MAX := 1.05
const FLICKER_DIP_WAIT := Vector2(0.04, 0.16)
const FLICKER_STEADY_WAIT := Vector2(0.7, 2.8)

static func flicker_mul(dip: bool, k: float) -> float:
	if dip: return lerpf(FLICKER_DIP_MIN, FLICKER_DIP_MAX, clampf(k, 0.0, 1.0))
	return lerpf(FLICKER_STEADY_MIN, FLICKER_STEADY_MAX, clampf(k, 0.0, 1.0))

# ---------------------------------------------------------------- mystery crate idle glow
const CRATE_IDLE_ENERGY := 1.85
const CRATE_IDLE_PULSE := 0.55
const CRATE_IDLE_RATE := 0.85
const CRATE_EMBLEM_BASE := 3.4
const CRATE_EMBLEM_PULSE := 1.1
const CRATE_POOL_STRENGTH := 0.55

static func crate_idle_energy(t: float) -> float:
	return CRATE_IDLE_ENERGY + CRATE_IDLE_PULSE * (0.5 + 0.5 * sin(t * TAU * CRATE_IDLE_RATE))

static func crate_emblem(t: float) -> float:
	return CRATE_EMBLEM_BASE + CRATE_EMBLEM_PULSE * (0.5 + 0.5 * sin(t * TAU * CRATE_IDLE_RATE))

# ---------------------------------------------------------------- Overcharge Forge / upgrade station
const FORGE_CORE_ENERGY := 3.4
const FORGE_RING_ENERGY := 2.2
const FORGE_LIGHT_ENERGY := 1.8
const FORGE_LIGHT_RANGE := 6.5
const FORGE_PULSE := 0.32
const FORGE_WORK_PULSE := 0.55

static func forge_pulse(t: float, working: bool) -> float:
	if working: return 1.0 + FORGE_WORK_PULSE * absf(sin(t * 11.0))
	return 1.0 + FORGE_PULSE * (0.5 + 0.5 * sin(t * TAU * 0.65))

# ---------------------------------------------------------------- zombie hit flash (visual only; stagger times stay in HitReact)
const HIT_FLASH_TIME := 0.10
const FLESH_FLASH_SIZE := 0.22
const FLESH_FLASH_TIME := 0.09
