class_name BannerLook
## v10.16: big centre banners ("Round 6", "Power restored", "LAST STAND") were all the same dark red, which was hard to
## read on dark rooms and said nothing about the event. Now the text takes a colour by kind and sits on a dark fleet-navy
## band with neon edge lines. Pure functions; Hud draws the band.

enum Kind { ROUND, GOOD, DANGER, INFO, STAND }   ## v10.24: STAND = the downed announcement, fleet magenta
const AUTO := -1               ## v10.17: callers pass a Kind; AUTO falls back to guessing from the text (tests keep game code explicit)
## v10.17 touch: the banner lives between the perk chips / tally on the left and the top-right button cluster.
const TOUCH_X0 := 300.0        ## 1280x720 design px
const TOUCH_X1 := 870.0        ## the knife button starts at ~891
const TOUCH_PAD_X := 30.0
const TOUCH_BTN_X := 891.0     ## left edge of the top-right button cluster (measured)
const TOUCH_LEFT_X := 285.0    ## right edge of the left perk chips (measured)
const TOUCH_SIZES := [64, 52, 44]
const TOUCH_WRAP_SIZES := [44, 40]   ## v10.18: when one line would need under 44 px, wrap to two lines at these sizes
const BANNER_BOTTOM_MAX := -100.0   ## a wrapped banner grows upward so its band stays clear of the timer chips
static var touch_wrap := true      ## capture toggle (off = v10.17: shrink a single line down to 36 px)
static var touch_confine := true   ## capture toggle (off = the v10.16 wide centred banner on touch)
const MAGENTA := Color(1.0, 0.17, 0.84)    ## fleet #FF2BD6
const CYAN := Color(0.0, 0.9, 1.0)         ## fleet #00E5FF
const DANGER := Color(1.0, 0.25, 0.4)
const INFO := Color(0.78, 0.9, 1.0)
const OLD_RED := Color(0.85, 0.08, 0.05)
const BAND_BG := Color(0.043, 0.059, 0.102, 0.62)   ## fleet #0B0F1A
const BAND_H := 92.0
const PAD_X := 70.0
const MAX_W := 1100.0
const EDGE := 3.0
const FADE := 0.4              ## seconds of fade-out at the end
const GOOD_WORDS := ["back on your feet", "restored", "survived", "brute down", "falls", "sated", "assembled", "found", "sealed", "built"]
const DANGER_WORDS := ["last stand", "down", "brute", "phantom", "signal", "hold the line"]
static var enabled := true     ## capture toggle (off = the old plain dark red text)
static var stand_split := true  ## v10.24 capture toggle (off = v10.23: LAST STAND / DOWN in the same red-pink as the downed plate)

static func kind(text: String) -> int:
	var t := text.to_lower()
	for w in GOOD_WORDS:
		if t.contains(w): return Kind.GOOD
	for w in DANGER_WORDS:
		if t.contains(w): return Kind.DANGER
	if t.begins_with("round"): return Kind.ROUND
	return Kind.INFO

static func resolve(text: String, k: int) -> int:
	return k if k >= 0 else kind(text)

static func color(text: String, k := AUTO) -> Color:
	if not enabled: return OLD_RED
	match resolve(text, k):
		Kind.ROUND: return MAGENTA
		Kind.GOOD: return CYAN
		Kind.DANGER: return DANGER
		Kind.STAND: return MAGENTA if stand_split else DANGER
	return INFO

static func band_width(text_w: float, touch := false) -> float:
	if touch: return minf(text_w + TOUCH_PAD_X * 2.0, TOUCH_X1 - TOUCH_X0)
	return minf(text_w + PAD_X * 2.0, MAX_W)

## Largest size in the list whose single line fits the width (the smallest if none does).
static func fit_line(font: Font, text: String, width: float, sizes: Array) -> int:
	for sz in sizes:
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= width: return sz
	return sizes.back()

## 1 while the banner has time, fading to 0 over the last FADE seconds.
static func alpha(left: float) -> float:
	return clampf(left / FADE, 0.0, 1.0)

## v10.18 touch fit: {"size": int, "lines": int}. One line at the largest size that fits; otherwise wrap into at most
## two lines at the first wrap size that fits; never below the smallest wrap size.
static func touch_fit(font: Font, text: String, width: float) -> Dictionary:
	if not touch_wrap:
		var all: Array = TOUCH_SIZES + [36]
		return {"size": fit_line(font, text, width, all), "lines": 1}
	for sz in TOUCH_SIZES:
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= width: return {"size": sz, "lines": 1}
	for sz in TOUCH_WRAP_SIZES:
		var lines := wrap_lines(font, text, width, sz)
		if lines <= 2: return {"size": sz, "lines": lines}
	return {"size": TOUCH_WRAP_SIZES.back(), "lines": wrap_lines(font, text, width, TOUCH_WRAP_SIZES.back())}

static func wrap_lines(font: Font, text: String, width: float, size: int) -> int:
	var h := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, size).y
	return maxi(1, roundi(h / font.get_height(size)))

## Banner centre, px from screen centre: -150 for one line, higher for wrapped banners.
static func centre_y(band_h: float) -> float:
	return minf(-150.0, BANNER_BOTTOM_MAX - band_h * 0.5)

## Band height for a fitted banner (one line = BAND_H).
static func band_height(size: int, lines: int, font: Font) -> float:
	if lines <= 1: return BAND_H
	return lines * (font.get_height(size) + 3.0) + 24.0
