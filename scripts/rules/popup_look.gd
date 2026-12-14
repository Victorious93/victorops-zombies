class_name PopupLook
## v10.15: points popups read by size. Small gains (hits) are cyan, mid gains gold, big gains (kills, headshots) are bigger
## fleet magenta that pops in with a little overshoot. Used by the world popup (Fx.points_popup) and the HUD popup colour.

const MID_FROM := 50
const BIG_FROM := 100
const CYAN := Color(0.35, 0.95, 1.0)
const GOLD := Color(1.0, 0.85, 0.3)
const MAGENTA := Color(1.0, 0.25, 0.85)
const SIZES := [44, 54, 68]
const RISE := [0.8, 1.0, 1.3]
static var enabled := true    ## capture toggle (off = the old yellow popups)

static func tier(n: int) -> int:
	return 2 if n >= BIG_FROM else (1 if n >= MID_FROM else 0)

static func color(n: int) -> Color:
	return [CYAN, GOLD, MAGENTA][tier(n)]

static func font_size(n: int) -> int:
	return SIZES[tier(n)]

static func rise(n: int) -> float:
	return RISE[tier(n)]

## Pop-in scale over the first 0.2 s: 0.6 -> 1.18 (overshoot) -> 1.0, then steady.
static func pop_scale(t: float) -> float:
	if t < 0.1: return lerpf(0.6, 1.18, clampf(t / 0.1, 0.0, 1.0))
	if t < 0.2: return lerpf(1.18, 1.0, (t - 0.1) / 0.1)
	return 1.0
