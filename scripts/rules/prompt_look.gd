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
const TOUCH_BTN_RIGHT_X := 700.0   ## v10.22: the USE button now starts here (test_v10_22 measures it from TouchLayout)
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
## v10.19 rounded chip in place of the square box: a soft pill with a coloured accent bar under the text and a round
## badge on the left (the E key on desktop, a hand on touch, matching the USE button). [member pill] off = the v10.14 box.
static var pill := true
const RADIUS := 22.0          ## corner radius at 720 px (clamped to half the chip height)
const BADGE_R := 15.0         ## badge circle radius at 720 px
const BADGE_W := 62.0         ## room the icon tile takes on the left of the text, at 720 px (v10.42: 40 -> 62, a square tile)
const ACCENT_H := 2.0         ## accent bar under the text
const PILL_BG := Color(0.03, 0.045, 0.08, 0.72)
const PRESSED_BG := Color(0.06, 0.12, 0.16, 0.86)
const TOUCH_HIT_PAD := 14.0   ## extra touch area around the chip, px at 720 p

## Text shown in the prompt. The key/button is drawn as the badge, so the text no longer carries "[USE]" or "[E]".
## v10.42: the action on the first line and its price or reward on the second ("Open Back Alley" / "750 points").
static func label_text(prompt: String, touch: bool) -> String:
	if prompt == "": return ""
	if pill and enabled:
		var parts := split(prompt)
		return parts[0] if parts[1] == "" else "%s\n%s" % [parts[0], parts[1]]
	return "%s %s" % ["[USE]" if touch else "[E]", prompt]

## [action, detail]: "Buy Rifle — 1400 points" -> ["Buy Rifle", "1400 points"]; "Hold to rebuild barricade (+10 points)"
## -> ["Hold to rebuild barricade", "+10 points"]; "Hold to crank the generator  2/4" -> [..., "2/4"].
static func split(prompt: String) -> PackedStringArray:
	var i := prompt.find(" — ")
	if i > 0: return PackedStringArray([prompt.substr(0, i), prompt.substr(i + 3)])
	if prompt.ends_with(")"):
		i = prompt.rfind(" (")
		if i > 0: return PackedStringArray([prompt.substr(0, i), prompt.substr(i + 2, prompt.length() - i - 3)])
	i = prompt.find("  ")
	if i > 0: return PackedStringArray([prompt.substr(0, i), prompt.substr(i + 2).strip_edges()])
	return PackedStringArray([prompt, ""])

## Which ActionIcons icon fits the prompt.
static func kind(prompt: String) -> String:
	var p := prompt.to_lower()
	if p.contains("barricade") or p.contains("rebuild") or p.contains("board"): return "board"
	if p.contains("generator") or p.contains("power") or p.contains("lever") or p.contains("switch") or p.contains("breaker"): return "power"
	if p.contains("revive"): return "revive"
	if p.begins_with("open"): return "door"
	if p.begins_with("pick up") or p.begins_with("take "): return "pick"
	if p.begins_with("buy") or is_priced(prompt): return "buy"
	return "use"

## Chip rectangle around text of size [param text_sz] centred at [param c], with room for the badge on the left.
static func chip_rect(c: Vector2, text_sz: Vector2, u := 1.0) -> Rect2:
	var bw := BADGE_W * u if pill else 0.0
	var w := text_sz.x + PAD.x * 2.0 * u + bw
	var h := text_sz.y + PAD.y * 2.0 * u
	return Rect2(c.x - text_sz.x * 0.5 - PAD.x * u - bw, c.y - h * 0.5, w, h)

static func corner_radius(rect: Rect2, u := 1.0) -> float:
	return minf(RADIUS * u, rect.size.y * 0.5)

## Hold prompts ("Hold to rebuild…", "Hold to crank…") get a hold hint on the chip.
static func is_hold(prompt: String) -> bool:
	return prompt.begins_with("Hold ")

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
