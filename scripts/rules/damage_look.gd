class_name DamageLook
## v10.18: the damage-direction arcs were one flat red stroke. Now they are danger red-pink on a dark under-stroke (readable
## on red rooms and in the downed tint), they snap in from just outside the ring and start thick, then settle and fade.
## Pure functions; Hud draws the arcs.

const LIFE := 1.2              ## seconds a mark lives (Hud.damage_flash)
const COLOR := Color(1.0, 0.25, 0.4)
const UNDER := Color(0.043, 0.059, 0.102, 0.6)
const SNAP := 0.15             ## seconds of the snap-in
const THICK := 0.3             ## seconds of the thick start
const WIDTH := 9.0
const WIDTH_START := 14.0
const UNDER_EXTRA := 6.0
static var enabled := true     ## capture toggle (off = the old flat red arcs)

static func age(left: float) -> float:
	return LIFE - left

static func alpha(left: float) -> float:
	return clampf(left / 0.9, 0.0, 1.0)

static func radius(base: float, left: float) -> float:
	if not enabled: return base
	return base + 18.0 * clampf(1.0 - age(left) / SNAP, 0.0, 1.0)

static func width(left: float) -> float:
	if not enabled: return WIDTH
	return lerpf(WIDTH_START, WIDTH, clampf(age(left) / THICK, 0.0, 1.0))

static func color(a: float) -> Color:
	if not enabled: return Color(1.0, 0.08, 0.04, a)
	return Color(COLOR.r, COLOR.g, COLOR.b, a)
