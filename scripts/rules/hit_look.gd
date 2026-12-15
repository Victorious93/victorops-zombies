class_name HitLook
## v10.18: hit-markers in the fleet palette. Body hits were plain white and kills plain red; now body = cyan, head = gold,
## armour = steel blue, kill = magenta, headshot kill = hot magenta, each on a dark outline so it reads on bright walls,
## and a kill also sends out an expanding ring that lingers a little longer. Pure functions; Hud draws it.

const DUR := 0.25
const KILL_DUR := 0.38
const BODY := Color(0.0, 0.9, 1.0)              ## fleet #00E5FF
const HEAD := Color(1.0, 0.85, 0.3)
const ARMOR := Color(0.6, 0.78, 1.0)
const KILL := Color(1.0, 0.17, 0.84)            ## fleet #FF2BD6
const HEAD_KILL := Color(1.0, 0.42, 0.92)
const OUTLINE := Color(0.043, 0.059, 0.102, 0.75)   ## fleet #0B0F1A
const RING_FROM := 12.0
const RING_TO := 42.0
static var enabled := true     ## capture toggle (off = the old white/red marks)

static func color(mark: int) -> Color:
	if not enabled: return GunFeel.hitmarker_color(mark)
	match mark:
		GunFeel.Mark.HEAD: return HEAD
		GunFeel.Mark.ARMOR: return ARMOR
		GunFeel.Mark.KILL: return KILL
		GunFeel.Mark.HEAD_KILL: return HEAD_KILL
	return BODY

static func duration(kill: bool) -> float:
	return KILL_DUR if (kill and enabled) else DUR

static func line_width(kill: bool, head: bool) -> float:
	if not enabled: return 4.0 if kill else 3.0
	if kill: return 5.0
	return 4.0 if head else 3.0

## Expanding kill ring: progress 0..1 over the marker's life.
static func ring_radius(progress: float) -> float:
	return lerpf(RING_FROM, RING_TO, clampf(progress, 0.0, 1.0))

static func ring_alpha(progress: float) -> float:
	return clampf(1.0 - progress, 0.0, 1.0) * 0.9
