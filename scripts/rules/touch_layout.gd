class_name TouchLayout
## v10.34 dual-stick layout. Two floating sticks sit in the bottom corners (move left, aim right; see
## [method stick_home]). A FIRE button sits above and inside each stick, reachable by that thumb.
## The right-thumb actions form a compact cluster above the right FIRE, the left-thumb actions
## (sprint, ability) sit above the left FIRE, and USE is on the inner edge of the right cluster.
## Everything is laid out inside the device safe area and scales with [code]scale[/code]. Players can
## drag any button in Settings > Controls; those positions are stored as fractions of the safe area
## and re-clamped on every layout.

const HIT_PAD := 1.15  ## touch hit area is a bit bigger than the drawn circle
const MARGIN := 10.0   ## px (at 720p) kept clear of the safe-area edge
## v10.31 pause centre (720p HUD units): right of the touch health plate (ends x 418, y 144-170)
## and below the objective plate, so it no longer covers the round tally (x 24-250, y 14-100).
const PAUSE_AT := Vector2(470.0, 157.0)
## Stick home (resting ring) and radius at 720p: x from the safe-area side edge, y up from the bottom.
const STICK_HOME := Vector2(190.0, 170.0)
const STICK_R := 90.0
## Right-side buttons: [x left from the safe-area right edge, y up from the safe-area bottom, radius] at 720p.
## v10.35: the upper part of the right cluster is lower and compact, clear of the objective banner
## and the points counter even when a bottom gesture bar lifts the safe area.
const RIGHT := {
	"fire": [270.0, 330.0, 68.0],     # right FIRE: above and inside the aim stick
	"reload": [415.0, 450.0, 48.0],
	"jump": [274.0, 469.0, 52.0],
	"crouch": [160.0, 470.0, 46.0],
	"ads": [450.0, 325.0, 56.0],
	"grenade": [434.0, 555.0, 40.0],
	"swap": [340.0, 554.0, 41.0],
	"knife": [202.0, 557.0, 38.0],
	"gadget": [90.0, 560.0, 36.0],
	"use": [80.0, 350.0, 56.0],       # contextual buy/interact: only drawn when something is in reach
}
## Left-side buttons: [x from the safe-area left, y up from the safe-area bottom, radius], all at 720p.
const LEFT := {
	"fire_l": [150.0, 350.0, 62.0],   # left FIRE: above the move stick, inside the prompt band's left margin
	"sprint": [64.0, 490.0, 40.0],
	"skill": [200.0, 462.0, 40.0],
}
const ORDER := ["fire", "fire_l", "ads", "reload", "jump", "crouch", "grenade", "swap", "knife", "skill", "gadget", "use", "sprint", "pause"]

## v10.35: reserved top HUD areas in the 720-high viewport (Hud and TouchControls share it).
## The objective area covers the long objective plate; the points area covers the counter, its pop
## animation and the neon underline at y 72.
static func top_hud_rects(s: Vector2) -> Dictionary:
	return {
		"objective": Rect2(s.x * 0.5 - 520.0, 0.0, 1084.0, 62.0),
		"points": Rect2(s.x - 440.0, 0.0, 440.0, 76.0),
	}

## Resting centre of a stick (right = aim stick) in the same pixels as [param s].
static func stick_home(s: Vector2, safe := Rect2(), right := false) -> Vector2:
	if safe.size == Vector2.ZERO: safe = Rect2(Vector2.ZERO, s)
	var u := s.y / 720.0
	var x := safe.end.x - STICK_HOME.x * u if right else safe.position.x + STICK_HOME.x * u
	return Vector2(x, safe.end.y - STICK_HOME.y * u)

## Returns name -> [center, radius] in pixels.
## [param s] screen size, [param safe] safe-area rect in the same pixels, [param scale] button size
## multiplier (0.7-1.4), [param fire_scale] FIRE size, [param left_fire] kept for saved settings (v10.34
## always shows both FIRE buttons), [param custom] name -> Vector2 fraction of the safe rect.
static func buttons(s: Vector2, safe := Rect2(), scale := 1.0, fire_scale := 1.3, left_fire := false, custom := {}) -> Dictionary:
	if safe.size == Vector2.ZERO: safe = Rect2(Vector2.ZERO, s)
	var u := s.y / 720.0
	var k := u * scale
	var out := {}
	# auto-fit: shrink the buttons (positions stay anchored to the safe-area corners)
	for _i in 16:
		out = _place(s, safe, u, k, fire_scale)
		if overlaps(out).is_empty() and _fits(out, safe, MARGIN * u) and stick_overlaps(out, s, safe).is_empty(): break
		k *= 0.94
	for n in custom:
		if out.has(n) and custom[n] is Vector2:
			out[n][0] = safe.position + safe.size * (custom[n] as Vector2)
	clamp_to_safe(out, safe, MARGIN * u)
	return out

static func _place(s: Vector2, safe: Rect2, u: float, k: float, fire_scale: float) -> Dictionary:
	var out := {}
	var fk := fire_scale / 1.3   # FIRE size setting, relative to its default
	for n in RIGHT:
		var d: Array = RIGHT[n]
		var r: float = d[2] * k * (fk if n == "fire" else 1.0)
		out[n] = [Vector2(safe.end.x - d[0] * u, safe.end.y - d[1] * u), r]
	for n in LEFT:
		var l: Array = LEFT[n]
		var r: float = l[2] * k * (fk if n == "fire_l" else 1.0)
		out[n] = [Vector2(safe.position.x + l[0] * u, safe.end.y - l[1] * u), r]
	var m := MARGIN * u + 2.0
	var pr := 26.0 * k
	var pc := PAUSE_AT * u
	pc.x = clampf(pc.x, safe.position.x + pr * HIT_PAD + m, safe.end.x - pr * HIT_PAD - m)
	pc.y = clampf(pc.y, safe.position.y + pr * HIT_PAD + m, safe.end.y - pr * HIT_PAD - m)
	out["pause"] = [pc, pr]
	return out

## Buttons whose padded touch area reaches into a stick's resting ring (should be empty).
static func stick_overlaps(b: Dictionary, s: Vector2, safe := Rect2()) -> Array:
	var bad := []
	var sr := STICK_R * s.y / 720.0
	for right in [false, true]:
		var home := stick_home(s, safe, right)
		for n in b:
			if b[n][0].distance_to(home) < sr + b[n][1] * HIT_PAD: bad.append(n)
	return bad

static func _fits(b: Dictionary, safe: Rect2, pad: float) -> bool:
	for n in b:
		var r: float = b[n][1] * HIT_PAD + pad
		var c: Vector2 = b[n][0]
		if c.x - r < safe.position.x or c.y - r < safe.position.y or c.x + r > safe.end.x or c.y + r > safe.end.y: return false
	return true

## Push every button fully inside the safe rect (keeping [param pad] px of breathing room).
static func clamp_to_safe(b: Dictionary, safe: Rect2, pad := 0.0) -> void:
	for n in b:
		var r: float = b[n][1] * HIT_PAD + pad
		var c: Vector2 = b[n][0]
		b[n][0] = Vector2(clampf(c.x, safe.position.x + r, safe.end.x - r), clampf(c.y, safe.position.y + r, safe.end.y - r))

## Pairs of buttons whose touch areas overlap (should be empty).
static func overlaps(b: Dictionary) -> Array:
	var bad := []
	var names := b.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			var x: Array = b[names[i]]; var y: Array = b[names[j]]
			if x[0].distance_to(y[0]) < (x[1] + y[1]) * HIT_PAD: bad.append([names[i], names[j]])
	return bad

## Buttons whose (padded) touch area leaves the safe rect (should be empty).
static func outside_safe(b: Dictionary, safe: Rect2) -> Array:
	var bad := []
	for n in b:
		var r: float = b[n][1] * HIT_PAD
		var c: Vector2 = b[n][0]
		if c.x - r < safe.position.x - 0.5 or c.y - r < safe.position.y - 0.5 or c.x + r > safe.end.x + 0.5 or c.y + r > safe.end.y + 0.5:
			bad.append(n)
	return bad

## True when moving [param name] to [param center] would not overlap any other button (editor drop check).
static func can_place(b: Dictionary, name: String, center: Vector2) -> bool:
	for n in b:
		if n == name: continue
		if center.distance_to(b[n][0]) < (b[n][1] + b[name][1]) * HIT_PAD: return false
	return true

## Simulated safe area for a phone of the given aspect (landscape): notch on the left, gesture bar at the bottom.
static func phone_safe(s: Vector2, notch := 0.0, bottom := 0.0) -> Rect2:
	return Rect2(Vector2(notch, 0), Vector2(s.x - notch * 2.0, s.y - bottom))
