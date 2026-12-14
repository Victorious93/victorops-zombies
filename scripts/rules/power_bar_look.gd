class_name PowerBarLook
## v10.12: timed power-ups get a neon bar chip each on the HUD: name and seconds left over a bar that drains in the
## power-up's own pillar colour, and it blinks in the last few seconds so you know to use it. Numbers only here.

const SLOT_W := 200.0
const GAP := 14.0
const BAR_H := 7.0
const WARN_AT := 6.0          ## seconds left when the chip starts blinking
const TEXT_SIZE := 22
static var enabled := true    ## capture toggle (off = the old yellow text line)

static func fill(left: float, total := 30.0) -> float:
	return clampf(left / total, 0.0, 1.0)

## 1.0 while there is time; a fast 0.35..1.0 blink once left drops under WARN_AT.
static func warn_alpha(left: float, t: float) -> float:
	if left > WARN_AT: return 1.0
	return 0.35 + 0.65 * (0.5 + 0.5 * sin(t * (10.0 if left < 3.0 else 6.0)))

## Left edge of chip i of n, centred in a control of the given width.
static func slot_x(i: int, n: int, width: float) -> float:
	var total := n * SLOT_W + maxi(n - 1, 0) * GAP
	return (width - total) * 0.5 + i * (SLOT_W + GAP)
