class_name TerminalMenu
extends Control
## v10.43 terminal screen: a roll dial of what the terminal sells. The middle row is the pick; drag or scroll the
## wheel (or tap a row above or below) to turn it, tap the middle row or BUY to buy. The match keeps running, so
## it closes on its own if you walk away, go down or the game ends. Drawn in code, no textures.

signal closed

const ROW_H := 74.0          ## px at 720 p
const VISIBLE := 5           ## rows on the wheel (the pick plus two each side)
const W := 560.0
const H := 430.0
const WALK_AWAY := 3.0       ## metres from the terminal before it closes

var game
var player
var at := Vector3.ZERO
var rows: Array = []
var pick := 0
var _spin := 0.0             ## smooth scroll offset in rows (eases to 0)
var _drag_y := -1.0
var _dragged := 0.0
var _note := ""
var _note_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_refresh()

func _refresh() -> void:
	rows = Terminal.items(player, game.facility.power_on)
	pick = clampi(pick, 0, rows.size() - 1)
	queue_redraw()

func _u() -> float: return size.y / 720.0
func _panel() -> Rect2:
	var u := _u()
	return Rect2(size * 0.5 - Vector2(W, H) * 0.5 * u, Vector2(W, H) * u)

func _buy_rect() -> Rect2:
	var p := _panel(); var u := _u()
	return Rect2(Vector2(p.get_center().x - 110 * u, p.end.y - 70 * u), Vector2(220, 52) * u)

func _close_rect() -> Rect2:
	var p := _panel(); var u := _u()
	return Rect2(Vector2(p.end.x - 56 * u, p.position.y + 10 * u), Vector2(46, 46) * u)

func _wheel_rect() -> Rect2:
	var p := _panel(); var u := _u()
	return Rect2(Vector2(p.position.x + 16 * u, p.position.y + 64 * u), Vector2(p.size.x - 32 * u, ROW_H * VISIBLE * u * 0.7))

func turn(steps: int) -> void:
	if steps == 0 or rows.is_empty(): return
	pick = Terminal.spin(pick, steps, rows.size())
	_spin -= steps
	if game and game.sfx: game.sfx.play("tick", -10, 1.3)
	queue_redraw()

func buy() -> void:
	if rows.is_empty(): return
	var r: Dictionary = rows[pick]
	if not r.ok:
		_say(r.why); return
	if player.economy.points < int(r.cost):
		game._deny_cost(player, int(r.cost)); _say("Need %d more" % (int(r.cost) - player.economy.points)); return
	game.terminal_buy(player, r.id)
	_say("%s bought" % r.name)
	_refresh()

func _say(t: String) -> void:
	_note = t; _note_t = 1.6; queue_redraw()

func close() -> void:
	if is_queued_for_deletion(): return
	closed.emit(); queue_free()

func _process(dt: float) -> void:
	_spin = move_toward(_spin, 0.0, dt * 9.0 * maxf(1.0, absf(_spin)))
	_note_t = maxf(0.0, _note_t - dt)
	if game == null or not is_instance_valid(player) or game.over or player.is_downed or player.spectating \
			or player.global_position.distance_to(at) > WALK_AWAY:
		close(); return
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	var u := _u()
	var pos := Vector2.INF; var pressed := false; var released := false
	if e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: turn(-1); accept_event(); return
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: turn(1); accept_event(); return
		if e.button_index != MOUSE_BUTTON_LEFT: return
		pos = e.position; pressed = e.pressed; released = not e.pressed
	elif e is InputEventScreenTouch:
		pos = e.position; pressed = e.pressed; released = not e.pressed
	elif (e is InputEventMouseMotion and _drag_y >= 0.0) or e is InputEventScreenDrag:
		if _drag_y < 0.0: return
		var dy: float = e.position.y - _drag_y
		_dragged += absf(e.relative.y)
		var step := ROW_H * u * 0.7
		while dy <= -step: turn(1); _drag_y -= step; dy += step
		while dy >= step: turn(-1); _drag_y += step; dy -= step
		accept_event(); return
	else:
		return
	accept_event()
	if pressed:
		if _close_rect().has_point(pos) or not _panel().has_point(pos): close(); return
		if _wheel_rect().has_point(pos): _drag_y = pos.y; _dragged = 0.0
		return
	if released:
		var was_drag := _drag_y >= 0.0 and _dragged > 12.0 * u
		_drag_y = -1.0
		if was_drag: return
		if _buy_rect().has_point(pos): buy(); return
		var wr := _wheel_rect()
		if wr.has_point(pos):
			var mid := wr.get_center().y
			var row := int(round((pos.y - mid) / (ROW_H * u * 0.7)))
			if row == 0: buy()
			else: turn(row)

func _unhandled_key_input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo: return
	match e.physical_keycode:
		KEY_ESCAPE, KEY_TAB: close()
		KEY_UP: turn(-1)
		KEY_DOWN: turn(1)
		KEY_ENTER, KEY_KP_ENTER: buy()
		_: return
	get_viewport().set_input_as_handled()

# ------------------------------------------------------------------------------------------- draw
func _draw() -> void:
	var u := _u()
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55))
	var p := _panel()
	draw_rect(p.grow(-4 * u), Color(0.04, 0.06, 0.08, 1.0))
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.04, 0.06, 0.08, 1.0); sb.set_corner_radius_all(int(16 * u))
	sb.border_color = Color(0.3, 0.95, 0.6, 0.55); sb.set_border_width_all(2); sb.anti_aliasing = true
	draw_style_box(sb, p)
	draw_string(font, p.position + Vector2(22, 40) * u, Terminal.NAME.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(22 * u), Color(0.4, 1.0, 0.65))
	draw_string(font, p.position + Vector2(p.size.x - 240 * u, 40 * u), "%d points" % player.economy.points, HORIZONTAL_ALIGNMENT_RIGHT, 170 * u, int(20 * u), Color(1, 0.9, 0.5))
	var cr := _close_rect()
	draw_line(cr.position + cr.size * 0.28, cr.end - cr.size * 0.28, Color(0.9, 0.95, 1.0), 3.0 * u, true)
	draw_line(Vector2(cr.end.x, cr.position.y) + Vector2(-1, 1) * cr.size * 0.28, Vector2(cr.position.x, cr.end.y) + Vector2(1, -1) * cr.size * 0.28, Color(0.9, 0.95, 1.0), 3.0 * u, true)
	# the wheel: rows shrink and fade away from the middle, as if on a drum
	var wr := _wheel_rect()
	var mid := wr.get_center().y
	var step := ROW_H * u * 0.7
	var hi := Rect2(Vector2(wr.position.x, mid - step * 0.62), Vector2(wr.size.x, step * 1.24))
	var hs := StyleBoxFlat.new(); hs.bg_color = Color(0.3, 0.95, 0.6, 0.14); hs.set_corner_radius_all(int(10 * u)); hs.border_color = Color(0.3, 0.95, 0.6, 0.7); hs.set_border_width_all(2); hs.anti_aliasing = true
	draw_style_box(hs, hi)
	var n := rows.size()
	for k in range(-2, 3):
		if n == 0: break
		var r: Dictionary = rows[Terminal.spin(pick, k, n)]
		var off := float(k) + _spin
		var y := mid + off * step
		if y < wr.position.y - step * 0.2 or y > wr.end.y + step * 0.2: continue
		var near := clampf(1.0 - absf(off) * 0.32, 0.25, 1.0)
		var fs := int(lerpf(15.0, 24.0, near) * u)
		var col := Color(0.95, 0.97, 1.0, near) if r.ok else Color(0.55, 0.58, 0.62, near)
		var x0 := wr.position.x + 18 * u
		draw_string(font, Vector2(x0, y + fs * 0.1), r.name, HORIZONTAL_ALIGNMENT_LEFT, wr.size.x * 0.6, fs, col)
		var price := ("%d" % int(r.cost)) if int(r.cost) > 0 else ""
		var pcol := Color(1, 0.88, 0.45, near) if (r.ok and player.economy.points >= int(r.cost)) else Color(1, 0.5, 0.6, near)
		draw_string(font, Vector2(wr.end.x - 150 * u, y + fs * 0.1), price, HORIZONTAL_ALIGNMENT_RIGHT, 130 * u, fs, pcol)
		if k == 0:
			var sub: String = r.desc if r.ok else "%s  ·  %s" % [r.desc, r.why]
			draw_string(font, Vector2(x0, y + 24 * u), sub, HORIZONTAL_ALIGNMENT_LEFT, wr.size.x - 40 * u, int(15 * u), Color(0.7, 0.85, 0.8))
	# arrows that say the wheel turns
	for s: float in [-1.0, 1.0]:
		var ay := mid + s * step * 2.35
		var ax := wr.get_center().x
		draw_polyline(PackedVector2Array([Vector2(ax - 12 * u, ay - s * 6 * u), Vector2(ax, ay + s * 6 * u), Vector2(ax + 12 * u, ay - s * 6 * u)]), Color(0.4, 1.0, 0.65, 0.7), 2.5 * u, true)
	var br := _buy_rect()
	var can: bool = n > 0 and rows[pick].ok and player.economy.points >= int(rows[pick].cost)
	var bs := StyleBoxFlat.new(); bs.bg_color = Color(0.3, 0.95, 0.6, 0.95) if can else Color(0.3, 0.32, 0.35, 0.9); bs.set_corner_radius_all(int(12 * u)); bs.anti_aliasing = true
	draw_style_box(bs, br)
	draw_string(font, Vector2(br.position.x, br.get_center().y + 8 * u), "BUY", HORIZONTAL_ALIGNMENT_CENTER, br.size.x, int(24 * u), Color(0.03, 0.05, 0.06))
	if _note_t > 0.0:
		draw_string(font, Vector2(p.position.x, br.position.y - 14 * u), _note, HORIZONTAL_ALIGNMENT_CENTER, p.size.x, int(18 * u), Color(1, 0.9, 0.5, minf(1.0, _note_t * 2.0)))
