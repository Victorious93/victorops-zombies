class_name ActionIcons
## v10.42 (owner: the buttons to board windows, open the Tech Locker and open doors "just suck"): one small,
## original line icon per kind of action, drawn on the interact card and on the touch USE button, so the button
## shows what it will do. Kinds come from PromptLook.kind().

const KINDS := ["board", "door", "buy", "power", "revive", "pick", "use"]

## Draws `kind` centred at `c`, about 2·s across, with strokes of width `w` (0 = from s).
static func draw(ci: CanvasItem, kind: String, c: Vector2, s: float, col: Color, w := 0.0) -> void:
	if w <= 0.0: w = maxf(2.0, s * 0.16)
	match kind:
		"board":   # hammer over a plank
			_ln(ci, [Vector2(-0.75, 0.55), Vector2(0.75, 0.55)], c, s, col, w * 1.3)
			_ln(ci, [Vector2(-0.45, 0.25), Vector2(0.25, -0.45)], c, s, col, w)
			_ln(ci, [Vector2(0.05, -0.65), Vector2(0.45, -0.25)], c, s, col, w * 1.5)
		"door":   # door with a handle and a gap of light
			_ln(ci, [Vector2(-0.5, 0.75), Vector2(-0.5, -0.75), Vector2(0.5, -0.75), Vector2(0.5, 0.75)], c, s, col, w)
			_ln(ci, [Vector2(-0.75, 0.75), Vector2(0.75, 0.75)], c, s, col, w)
			ci.draw_circle(c + Vector2(0.25, 0.05) * s, w * 0.9, col)
		"buy":   # coin with a stroke through it
			ci.draw_arc(c, s * 0.62, 0, TAU, 28, col, w, true)
			_ln(ci, [Vector2(0, -0.38), Vector2(0, 0.38)], c, s, col, w)
			_ln(ci, [Vector2(0.22, -0.22), Vector2(-0.2, -0.22), Vector2(-0.2, 0.0), Vector2(0.2, 0.0), Vector2(0.2, 0.22), Vector2(-0.22, 0.22)], c, s, col, w * 0.8)
		"power":   # lever in a slot
			_ln(ci, [Vector2(-0.6, 0.6), Vector2(0.6, 0.6)], c, s, col, w * 1.3)
			_ln(ci, [Vector2(0.0, 0.6), Vector2(0.45, -0.45)], c, s, col, w)
			ci.draw_circle(c + Vector2(0.45, -0.5) * s, w * 1.5, col)
		"revive":   # plus
			_ln(ci, [Vector2(0, -0.65), Vector2(0, 0.65)], c, s, col, w * 1.4)
			_ln(ci, [Vector2(-0.65, 0), Vector2(0.65, 0)], c, s, col, w * 1.4)
		"pick":   # arrow down into a hand tray
			_ln(ci, [Vector2(0, -0.7), Vector2(0, 0.2)], c, s, col, w)
			_ln(ci, [Vector2(-0.3, -0.1), Vector2(0, 0.2), Vector2(0.3, -0.1)], c, s, col, w)
			_ln(ci, [Vector2(-0.65, 0.35), Vector2(-0.65, 0.65), Vector2(0.65, 0.65), Vector2(0.65, 0.35)], c, s, col, w)
		_:   # hand
			_ln(ci, [Vector2(-0.45, 0.0), Vector2(-0.45, 0.45), Vector2(-0.1, 0.7), Vector2(0.35, 0.7), Vector2(0.5, 0.3), Vector2(0.5, -0.3)], c, s, col, w)
			for x in [-0.25, 0.0, 0.25]:
				_ln(ci, [Vector2(x, 0.15), Vector2(x, -0.55)], c, s, col, w)

static func _ln(ci: CanvasItem, pts: Array, c: Vector2, s: float, col: Color, w: float) -> void:
	var p := PackedVector2Array()
	for v: Vector2 in pts: p.append(c + v * s)
	ci.draw_polyline(p, col, w, true)
