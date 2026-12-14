class_name DropLook
## v10.10 power-up drop readability, v10.11 colour fix. A tall neon pillar rises from each pickup so it reads from
## across the street. v10.10 multiplied the drop colour above 1.0 in an additive material, which blew out to white
## (and One Touch's own colour is near-white). v10.11 gives every drop its own saturated pillar hue (kept at or below
## 0.95 per channel, no HDR boost), a thin coloured core inside a wide soft glow, and a pulsing floor ring.

const BEAM_HEIGHT := 6.0
const BEAM_RADIUS := 0.07       ## the coloured core
const BEAM_ALPHA := 0.6         ## core peak opacity
const GLOW_RADIUS := 0.34       ## the soft outer glow
const GLOW_ALPHA := 0.14
const RING_RADIUS := 0.62
const RING_ALPHA := 0.7
const BEAM_FADE_IN := 0.5      ## seconds for the pillar to rise and brighten after the drop lands
const PICKUP_BURST := 18
static var enabled := true     ## capture toggle (before/after shots); gameplay never changes it

## One distinct, saturated fleet-neon hue per power-up (not the near-white drop colour).
const PILLARS := {
	"restock": Color(0.10, 0.95, 0.35),
	"onetouch": Color(0.95, 0.15, 0.85),
	"doublepay": Color(0.95, 0.75, 0.05),
	"blackout": Color(0.95, 0.28, 0.08),
	"handyman": Color(0.10, 0.65, 0.95),
}

static func pillar_color(id: String, fallback := Color(0.0, 0.9, 1.0)) -> Color:
	return PILLARS.get(id, fallback)

## Pillar opacity by drop age: grows in, then holds at the given peak.
static func beam_alpha(age: float, peak := BEAM_ALPHA) -> float:
	return clampf(age / BEAM_FADE_IN, 0.0, 1.0) * peak

## Pillar height by drop age (it shoots up out of the floor).
static func beam_height(age: float) -> float:
	var k := clampf(age / BEAM_FADE_IN, 0.0, 1.0)
	return BEAM_HEIGHT * (1.0 - pow(1.0 - k, 3.0))

## Floor ring scale: a slow breathing pulse.
static func ring_scale(t: float) -> float:
	return 1.0 + 0.14 * sin(t * 4.0)
