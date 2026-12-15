class_name BannerLook
## v10.16: big centre banners ("Round 6", "Power restored", "LAST STAND") were all the same dark red, which was hard to
## read on dark rooms and said nothing about the event. Now the text takes a colour by kind and sits on a dark fleet-navy
## band with neon edge lines. Pure functions; Hud draws the band.

enum Kind { ROUND, GOOD, DANGER, INFO }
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

static func kind(text: String) -> int:
	var t := text.to_lower()
	for w in GOOD_WORDS:
		if t.contains(w): return Kind.GOOD
	for w in DANGER_WORDS:
		if t.contains(w): return Kind.DANGER
	if t.begins_with("round"): return Kind.ROUND
	return Kind.INFO

static func color(text: String) -> Color:
	if not enabled: return OLD_RED
	match kind(text):
		Kind.ROUND: return MAGENTA
		Kind.GOOD: return CYAN
		Kind.DANGER: return DANGER
	return INFO

static func band_width(text_w: float) -> float:
	return minf(text_w + PAD_X * 2.0, MAX_W)

## 1 while the banner has time, fading to 0 over the last FADE seconds.
static func alpha(left: float) -> float:
	return clampf(left / FADE, 0.0, 1.0)
