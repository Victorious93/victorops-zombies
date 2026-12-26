class_name HpLook
## v10.26: the health number beside the health bar ("100 HP") is light pink text with only a thin outline.
## In the Victory Diner the neon cyan stair-edge strips can run right behind it, and the number gets hard to read,
## especially on the low preset. It now sits on a small dark fleet-navy plate with a thin cyan edge.
## Visual only. "enabled" is the capture toggle (off = the v10.25 look).

static var enabled := true
const PLATE := Color(0.043, 0.059, 0.102, 0.82)   ## fleet #0B0F1A
const EDGE := Color(0.0, 0.9, 1.0, 0.75)            ## fleet #00E5FF

static func plate() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PLATE
	sb.border_color = EDGE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	return sb
