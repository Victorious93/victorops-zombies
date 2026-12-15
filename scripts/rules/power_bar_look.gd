class_name PowerBarLook
## v10.12: timed power-ups get a neon bar chip each on the HUD: name and seconds left over a bar that drains in the
## power-up's own pillar colour, and it blinks in the last few seconds so you know to use it. Numbers only here.

const SLOT_W := 300.0          ## v10.13: wider chips (was 200)
const GAP := 20.0
const BAR_H := 16.0            ## v10.13: thick bar (was 7)
const TEXT_BASE := 32.0        ## text baseline y inside the chip control
const BAR_Y := 42.0
const CHIP_H := 64.0
const CHIP_W := 760.0
const BOTTOM_OFFSET := -380.0  ## v10.15: chip row sits just above the crosshair (was -250, which sat under the prompt plate)
const WARN_AT := 6.0          ## seconds left when the chip starts blinking
const TEXT_SIZE := 30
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

## Bottom edge of the chip bars, px relative to screen centre on a 720 px tall screen.
static func bars_bottom_y() -> float:
	return BOTTOM_OFFSET + 360.0 - CHIP_H + BAR_Y + BAR_H
