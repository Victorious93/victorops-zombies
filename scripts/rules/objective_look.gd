class_name ObjectiveLook
## v10.25: the objective line at the top centre ("Restore power · open the Back Alley (750) behind the diner") was a
## 20 px amber line with only a thin outline, small on a phone and easy to lose over bright or busy scenes. It is now
## larger (28 px on desktop, 32 px on touch) and sits on a dark fleet-navy plate with a thin cyan edge.
## Visual only. "enabled" is the capture toggle (off = the v10.24 look).

static var enabled := true
const OLD_SIZE := 20
const SIZE := 28
const TOUCH_SIZE := 32
const PLATE := Color(0.043, 0.059, 0.102, 0.74)   ## fleet #0B0F1A
const EDGE := Color(0.0, 0.9, 1.0, 0.8)            ## fleet #00E5FF
const PAD_X := 16.0
const PAD_Y := 4.0
const RADIUS := 8.0

static func font_size(touch: bool) -> int:
	if not enabled: return OLD_SIZE
	return TOUCH_SIZE if touch else SIZE

## Plate rect around the centred text, in the label's own coordinates.
static func plate_rect(label_size: Vector2, text_w: float, text_h: float) -> Rect2:
	var w := text_w + PAD_X * 2.0
	var h := text_h + PAD_Y * 2.0
	return Rect2((label_size.x - w) * 0.5, (label_size.y - h) * 0.5, w, h)
