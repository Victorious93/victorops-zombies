class_name DropLook
## v10.10: power-up drop readability. A tall neon pillar in the drop's colour rises from each pickup so it reads
## from across the street, and collecting one throws a ring burst. Pure numbers here; Game builds the nodes.

const BEAM_HEIGHT := 6.0
const BEAM_RADIUS := 0.14
const BEAM_ALPHA := 0.34
const BEAM_FADE_IN := 0.5      ## seconds for the pillar to rise and brighten after the drop lands
const PICKUP_BURST := 18
static var enabled := true     ## capture toggle (before/after shots); gameplay never changes it

## Pillar opacity by drop age: grows in, then holds.
static func beam_alpha(age: float) -> float:
	return clampf(age / BEAM_FADE_IN, 0.0, 1.0) * BEAM_ALPHA

## Pillar height by drop age (it shoots up out of the floor).
static func beam_height(age: float) -> float:
	var k := clampf(age / BEAM_FADE_IN, 0.0, 1.0)
	return BEAM_HEIGHT * (1.0 - pow(1.0 - k, 3.0))
