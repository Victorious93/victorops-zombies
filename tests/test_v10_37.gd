extends GutTest
## v10.37: classic touch controls restored (floating move stick on the left, drag-to-look on the right half),
## a FIRE button on each side, always shown, and no overlap with the top HUD or the prompt band.

const SCREENS := [
	[Vector2(1920, 1080), 0.0, 0.0],     # 16:9
	[Vector2(1456, 819), 0.0, 0.0],      # 16:9
	[Vector2(2400, 1080), 0.0, 0.0],     # 20:9
	[Vector2(2400, 1080), 110.0, 48.0],
	[Vector2(1820, 819), 1820.0 * 0.046, 819.0 * 0.044],   # 20:9 with notch + gesture bar
	[Vector2(1774, 819), 1774.0 * 0.052, 819.0 * 0.054],   # 19.5:9
	[Vector2(2532, 1170), 0.0, 0.0],     # 19.5:9
	[Vector2(2532, 1170), 132.0, 63.0],
	[Vector2(1600, 720), 0.0, 0.0],
	[Vector2(1280, 720), 0.0, 0.0],
]

func _tc(s := Vector2(1280, 720)) -> TouchControls:
	var t := TouchControls.new()
	t.size = s
	t.visible = true
	t._layout()
	return t

func _touch(t: TouchControls, idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = idx; e.position = pos; e.pressed = pressed
	t._input(e)

func _drag(t: TouchControls, idx: int, pos: Vector2, rel := Vector2.ZERO) -> void:
	var e := InputEventScreenDrag.new(); e.index = idx; e.position = pos; e.relative = rel
	t._input(e)

func _hits(c: Vector2, r: float, rect: Rect2) -> bool:
	var q := Vector2(clampf(c.x, rect.position.x, rect.end.x), clampf(c.y, rect.position.y, rect.end.y))
	return q.distance_to(c) < r

## Top HUD areas in the 720-high viewport: objective plate, points counter, touch health plate.
static func hud_rects(s: Vector2) -> Dictionary:
	return {
		"objective": Rect2(s.x * 0.5 - 520.0, 0.0, 1084.0, 62.0),
		"points": Rect2(s.x - 440.0, 0.0, 440.0, 76.0),
		"health": Rect2(0.0, 110.0, 418.0, 64.0),
	}

func test_version_is_10_37():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.49.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=59"))
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/name="10.49.0"'))

func test_no_aim_stick():
	var t := _tc()
	assert_false("look_stick" in t, "no aim-stick deflection")
	assert_false(t.has_method("aim_home"), "no aim stick home")
	# a touch on the lower right half is the look finger, and only dragging turns
	var p := Vector2(1000, 600)
	_touch(t, 0, p, true)
	assert_eq(t.look_idx, 0)
	assert_eq(t.consume_look(), Vector2.ZERO, "touching down does not turn")
	t.free()

func test_drag_to_look_on_the_right_half():
	var t := _tc()
	_touch(t, 1, Vector2(900, 300), true)
	_drag(t, 1, Vector2(940, 290), Vector2(40, -10))
	_drag(t, 1, Vector2(960, 290), Vector2(20, 0))
	var l := t.consume_look()
	assert_almost_eq(l.x, 60.0, 0.01, "drag distance turns the view (same as v10.33)")
	assert_almost_eq(l.y, -10.0, 0.01)
	_touch(t, 1, Vector2(960, 290), false)
	assert_eq(t.look_idx, -1)
	# the left half never becomes the look finger
	_touch(t, 2, Vector2(300, 300), true)
	assert_eq(t.stick_idx, 2); assert_eq(t.look_idx, -1)
	t.free()

func test_left_stick_moves_and_floats():
	var t := _tc()
	var p := Vector2(260, 520)
	_touch(t, 0, p, true)
	assert_eq(t.stick_origin, p, "floating stick appears under the thumb")
	_drag(t, 0, p + Vector2(0, -70))
	assert_lt(t.move.y, -0.3, "pushing forward moves forward")
	_touch(t, 0, p, false)
	assert_eq(t.move, Vector2.ZERO)
	t.free()

func test_two_fire_buttons_always_shown():
	for s in [Vector2(1280, 720), Vector2(1600, 720), Vector2(1440, 720)]:
		for lf in [false, true]:
			var b := TouchLayout.buttons(s, Rect2(), 1.0, 1.3, lf)
			assert_true(b.has("fire") and b.has("fire_l"), "FIRE on both sides at %s (saved left_fire=%s)" % [s, lf])
			assert_gt(b["fire"][0].x, s.x * 0.75, "right FIRE bottom-right")
			assert_lt(b["fire_l"][0].x, s.x * 0.25, "left FIRE on the left")
		var home := Vector2(190, 720 - 170)
		var b2 := TouchLayout.buttons(s)
		assert_gt(b2["fire_l"][0].distance_to(home), 90.0 + b2["fire_l"][1] * TouchLayout.HIT_PAD, "left FIRE clear of the resting move stick")

func test_both_fire_buttons_fire_and_steer():
	var t := _tc()
	for n in ["fire", "fire_l"]:
		var c: Vector2 = t.buttons[n][0]
		_touch(t, 4, c, true)
		assert_true(t.fire, n + " fires")
		_drag(t, 4, c + Vector2(30, 0), Vector2(30, 0))
		assert_almost_eq(t.consume_look().x, 30.0, 0.01, n + " finger drag steers the look")
		_touch(t, 4, c, false)
		assert_false(t.fire, n + " released")
	t.free()

func test_multi_touch_move_look_and_fire_together():
	var t := _tc()
	var l := Vector2(220, 540)
	_touch(t, 3, l, true); _drag(t, 3, l + Vector2(0, -70))
	_touch(t, 5, Vector2(880, 280), true)
	_touch(t, 7, t.buttons.fire_l[0], true)
	assert_eq(t.stick_idx, 3); assert_eq(t.look_idx, 5)
	assert_true(t.fire, "left FIRE fires")
	assert_lt(t.move.y, -0.3, "left FIRE does not steal the move stick")
	_drag(t, 5, Vector2(910, 280), Vector2(30, 0))
	assert_almost_eq(t.consume_look().x, 30.0, 0.01, "look finger still turns while firing")
	_touch(t, 7, t.buttons.fire_l[0], false)
	_touch(t, 2, t.buttons.fire[0], true)
	assert_true(t.fire, "right FIRE fires")
	assert_eq(t.stick_idx, 3); assert_eq(t.look_idx, 5)
	_touch(t, 9, t.buttons.fire_l[0], true)
	_touch(t, 2, t.buttons.fire[0], false)
	assert_true(t.fire, "still firing while the other FIRE is held")
	_touch(t, 9, t.buttons.fire_l[0], false)
	assert_false(t.fire)
	t.reset()
	assert_eq(t.stick_idx, -1); assert_eq(t.look_idx, -1); assert_false(t.fire)
	assert_eq(t.move, Vector2.ZERO)
	t.free()

func test_saved_left_fire_setting_still_loads():
	var st := GameSettings.new()
	st.from_dict({"left_fire": false, "button_scale": 1.1})
	assert_false(st.left_fire)
	var t := _tc()
	t.left_fire = st.left_fire; t._layout()
	assert_true(t.buttons.has("fire_l"), "both FIRE buttons show even if the old setting was off")
	t.free()

func test_buttons_clear_of_each_other_safe_area_and_hud():
	for sc in SCREENS:
		var px: Vector2 = sc[0]
		var ratio := 720.0 / px.y
		var s := Vector2(px.x * ratio, 720.0)
		var safe := TouchLayout.phone_safe(s, float(sc[1]) * ratio, float(sc[2]) * ratio)
		var hud := hud_rects(s)
		for scale in [0.7, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.4]:
			for fs in [1.0, 1.2, 1.3, 1.5, 1.8]:
				var b := TouchLayout.buttons(s, safe, scale, fs)
				var tag := "%s safe=%s scale=%s fire=%s" % [px, safe, scale, fs]
				assert_eq(TouchLayout.overlaps(b), [], "overlap " + tag)
				assert_eq(TouchLayout.outside_safe(b, safe), [], "outside " + tag)
				var covered := []
				for n in b:
					for h in hud:
						if h == "health" and n == "pause": continue   # pause sits right of the health plate by design
						if _hits(b[n][0], b[n][1], hud[h]): covered.append("%s/%s" % [n, h])
				assert_eq(covered, [], "buttons cover HUD: " + tag)

func test_hud_rects_contain_actual_hud():
	var h := Hud.new()
	add_child_autofree(h)
	h.set_process(false)
	h.touch_layout = true
	h.obj_lbl.text = "▸ Restore power  ·  open the Back Alley (750) behind the diner"
	h._apply_objective_look()
	var s := h.get_viewport().get_visible_rect().size
	var rects := hud_rects(s)
	var font := h.obj_lbl.get_theme_font("font")
	var fs := h.obj_lbl.get_theme_font_size("font_size")
	var tw := font.get_string_size(h.obj_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var plate := ObjectiveLook.plate_rect(h.obj_lbl.size, tw, font.get_height(fs))
	plate.position += h.obj_lbl.position
	assert_true((rects["objective"] as Rect2).encloses(plate), "objective plate %s inside %s" % [plate, rects["objective"]])
	assert_true((rects["points"] as Rect2).has_point(Vector2(s.x - 250.0, 73.5)), "points underline")

func test_help_describes_classic_controls_and_two_fire_buttons():
	var lines := " ".join(HelpPanel.controls(true))
	assert_true(lines.contains("drag on the right half"))
	assert_true(lines.contains("one FIRE button on each side"))
	assert_false(lines.contains("right thumb stick"))
