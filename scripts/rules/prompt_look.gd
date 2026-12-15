class_name PromptLook
## v10.14: the interact prompt gets a dark neon plate and a colour that says whether you can pay. Cyan = affordable
## (or free), magenta-red = "need N more", light blue-white for plain prompts. Same cyan/magenta-red pair as the wall-gun
## frames from v10.11/v10.12. Pure functions; Hud draws the plate.

const PROMPT_Y := 46.0        ## v10.15: prompt centre, px below screen centre (was 120; it crowded the info line and the timer chips)
const INFO_TOP_Y := 94.0      ## top of the info line box, px below screen centre (was 150; that sat on the weapon slots)
const PLATE_HALF_H := 26.0    ## about half the plate height at 28 px text
## v10.15 touch layout: the stick and button clusters cover the sides, so prompt and info line wrap into the free centre band.
const TOUCH_W := 330.0        ## wrap width of prompt and info line (v10.16: 390 -> 330 for a 24 px margin to the buttons)
const TOUCH_DX := -158.0      ## band centre, px left of screen centre
const TOUCH_PROMPT_Y := 34.0  ## two-line prompt centre, px below screen centre
const TOUCH_INFO_TOP_Y := 84.0
const TOUCH_FONT := 22
## v10.16: measured on the touch capture at 1280x720 - the sprint button ends at x ~269, the grenade button starts at ~694.
const TOUCH_BTN_LEFT_X := 269.0
const TOUCH_BTN_RIGHT_X := 694.0
const TOUCH_MARGIN := 24.0
const SLOTS_TOP_Y := 155.0     ## top of the gadget slot bar (GearHud: 205 px above the bottom), px below screen centre at 720 px
const INFO_GAP := 6.0
const INFO_W := 1100.0         ## desktop info line box width (was 900) so long lines stay at two lines
const INFO_SIZES := [24, 20, 17]
const TOUCH_INFO_SIZES := [22, 19, 16]
const TOUCH_PROMPT_SIZES := [22, 19, 17]
const TOUCH_PROMPT_MAX_H := 68.0
static var fit_enabled := true  ## capture toggle (off = fixed 24 px info line that can reach the slots)
const AFFORD := Color(0.0, 0.9, 1.0)
const COLD := Color(0.95, 0.2, 0.55)
const PLAIN := Color(0.78, 0.9, 1.0)
const PLATE_BG := Color(0.043, 0.059, 0.102, 0.78)   ## fleet #0B0F1A
const PAD := Vector2(22.0, 8.0)
const BORDER := 2.0
static var enabled := true    ## capture toggle (off = the old plain white text)

static func is_unaffordable(prompt: String) -> bool:
	return prompt.contains("(need ") and prompt.contains(" more)")

static func is_priced(prompt: String) -> bool:
	return prompt.contains(" points")

static func color_for(prompt: String) -> Color:
	if is_unaffordable(prompt): return COLD
	if is_priced(prompt): return AFFORD
	return PLAIN

## Height available to the info line before it would touch the gadget slots.
static func info_avail(touch: bool) -> float:
	return SLOTS_TOP_Y - INFO_GAP - (TOUCH_INFO_TOP_Y if touch else INFO_TOP_Y)

## Wrapped height of text at a font size, including the Label's 3 px line spacing.
static func wrapped_h(font: Font, text: String, width: float, size: int) -> float:
	var h := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, size).y
	var lines := maxi(1, roundi(h / font.get_height(size)))
	return h + 3.0 * lines

## First size in the list whose wrapped text fits max_h; the smallest if none does.
static func fit_size(font: Font, text: String, width: float, max_h: float, sizes: Array) -> int:
	for sz in sizes:
		if wrapped_h(font, text, width, sz) <= max_h: return sz
	return sizes.back()

## Plate x range on touch (centre band between the stick-side and button-side clusters).
static func touch_plate_span(vp_w := 1280.0) -> Vector2:
	var half := (TOUCH_W + PAD.x * 2.0) * 0.5
	var cx := vp_w * 0.5 + TOUCH_DX
	return Vector2(cx - half, cx + half)

## v10.17: text that still does not fit at the smallest (legible) size is shortened instead of shrunk: first the first
## sentence, then whole words with an ellipsis. Returns {"text": String, "size": int}.
static func fit_text(font: Font, text: String, width: float, max_h: float, sizes: Array) -> Dictionary:
	for sz in sizes:
		if wrapped_h(font, text, width, sz) <= max_h: return {"text": text, "size": sz}
	var smallest: int = sizes.back()
	var first := text.split(". ")[0].strip_edges()
	if first.ends_with("."): first = first.trim_suffix(".")
	var cut := first + "…" if first != text else first
	if wrapped_h(font, cut, width, smallest) <= max_h: return {"text": cut, "size": smallest}
	var words := first.split(" ")
	while words.size() > 1:
		words.remove_at(words.size() - 1)
		var t := " ".join(words) + "…"
		if wrapped_h(font, t, width, smallest) <= max_h: return {"text": t, "size": smallest}
	return {"text": words[0], "size": smallest}
