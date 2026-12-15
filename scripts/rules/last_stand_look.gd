class_name LastStandLook
## v10.17: the downed state was one line of red text near the bottom of the screen (on top of the gadget slots, and on
## touch on top of the ammo block). It now sits on a plate in the freed prompt slot (you cannot shop from the floor) with
## a draining bar: red-pink while you bleed out, cyan while Lazarus Fizz gets you up. Pure functions; Hud draws it.

const LABEL_Y := 40.0          ## label centre, px below screen centre (the prompt slot; the prompt is empty while downed)
const BAR_DY := 34.0           ## bar top, px below the label centre
const BAR_H := 12.0
const BAR_W := 420.0
const PLATE_W := 520.0
const PAD := 8.0
const TOUCH_BAR_W := 300.0
const TOUCH_FONT := 32
const WARN_AT := 3.0           ## seconds left when bleed-out starts to blink
const OLD_RED := Color(1.0, 0.25, 0.2)
static var enabled := true     ## capture toggle (off = the old red text at +220)

static func total(will_revive: bool) -> float:
	return LastStand.SELF_REVIVE if will_revive else LastStand.BLEED_OUT

static func fill(left: float, will_revive: bool) -> float:
	return clampf(left / total(will_revive), 0.0, 1.0)

static func color(will_revive: bool) -> Color:
	if not enabled: return OLD_RED
	return BannerLook.CYAN if will_revive else BannerLook.DANGER

## Bleed-out blinks in its last seconds; getting up never blinks.
static func alpha(left: float, will_revive: bool, t: float) -> float:
	if will_revive or left > WARN_AT: return 1.0
	return 0.35 + 0.65 * (0.5 + 0.5 * sin(t * (10.0 if left < 1.5 else 6.0)))

## Plate rect for a label centred at (cx, cy); the bar sits at the bottom.
static func plate_rect(cx: float, cy: float, plate_w := PLATE_W) -> Rect2:
	return Rect2(cx - plate_w * 0.5, cy - 32.0, plate_w, 32.0 + BAR_DY + BAR_H + PAD - 0.0)

static func bar_rect(cx: float, cy: float, bar_w := BAR_W) -> Rect2:
	return Rect2(cx - bar_w * 0.5, cy + BAR_DY, bar_w, BAR_H)
