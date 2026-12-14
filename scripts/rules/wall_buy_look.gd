class_name WallBuyLook
## v10.11: every wall gun gets a slim cyan neon frame so the buy spots read from across a room on every tier
## (unshaded, so Low shows it too). It breathes gently; numbers live here, FacilityMap builds the bars.

const FRAME_W := 1.5
const FRAME_H := 0.66
const BAR := 0.035
const BASE_ALPHA := 0.55
const COLOR := Color(0.0, 0.9, 1.0)
static var enabled := true     ## capture toggle

## Breathing opacity (0.35..0.75 of the base), offset per frame so a row does not blink in lockstep.
static func alpha(t: float, phase: float) -> float:
	return BASE_ALPHA * (0.75 + 0.25 * sin(t * 2.2 + phase))

## The four bars as [lateral offset, height offset, length, thickness-axis]: top, bottom, left, right.
static func bars() -> Array:
	var hw := FRAME_W * 0.5; var hh := FRAME_H * 0.5
	return [[0.0, hh, FRAME_W, BAR], [0.0, -hh, FRAME_W, BAR], [-hw, 0.0, BAR, FRAME_H], [hw, 0.0, BAR, FRAME_H]]
