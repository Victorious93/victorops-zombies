extends GutTest
## v10.34: dual-stick touch layout. Left stick moves, right stick aims, a FIRE button on each side.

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

func test_version_is_10_34():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.35.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=45"))
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/name="10.35.0"'))

func test_aim_stick_dead_zone():
	assert_eq(TouchControls.aim_shape(Vector2(0.1, 0.0)), Vector2.ZERO, "inside the dead zone nothing turns")
	assert_eq(TouchControls.aim_shape(Vector2(0.0, -0.13)), Vector2.ZERO)
	assert_gt(TouchControls.aim_shape(Vector2(0.2, 0.0)).x, 0.0, "past the dead zone it turns")

func test_aim_stick_curve_is_smooth_and_keeps_direction():
	var half := TouchControls.aim_shape(Vector2(0.57, 0.0)).x
	var full := TouchControls.aim_shape(Vector2(1.0, 0.0)).x
	assert_almost_eq(full, 1.0, 0.001, "full tilt is full speed")
	assert_lt(half, 0.5, "half tilt turns slower than half speed (fine aim)")
	var prev := 0.0
	for i in range(15, 101, 5):
		var v := TouchControls.aim_shape(Vector2(i / 100.0, 0.0)).x
		assert_gte(v, prev, "monotonic")
		prev = v
	var d := TouchControls.aim_shape(Vector2(0.6, -0.6))
	assert_almost_eq(d.x, -d.y, 0.001, "direction preserved")
	assert_lte(TouchControls.aim_shape(Vector2(3.0, 0.0)).length(), 1.0, "clamped past the ring")
	var mv := AimAssist.stick(Vector2(0.05, 0.0))
	assert_eq(mv, Vector2.ZERO, "move stick keeps its own dead zone")

func test_two_sticks_and_two_fire_buttons_exist():
	for s in [Vector2(1280, 720), Vector2(1600, 720), Vector2(1440, 720)]:
		var b := TouchLayout.buttons(s)
		assert_true(b.has("fire") and b.has("fire_l"), "FIRE on both sides at %s" % s)
		assert_gt(b["fire"][0].x, s.x * 0.5, "right FIRE on the right")
		assert_lt(b["fire_l"][0].x, s.x * 0.5, "left FIRE on the left")
		assert_lt(b["fire_l"][0].y, TouchLayout.stick_home(s).y, "left FIRE above the move stick")
		assert_lt(b["fire"][0].y, TouchLayout.stick_home(s, Rect2(), true).y, "right FIRE above the aim stick")
		assert_eq(TouchLayout.stick_overlaps(b, s), [], "buttons clear of both stick rings at %s" % s)
		var lh := TouchLayout.stick_home(s); var rh := TouchLayout.stick_home(s, Rect2(), true)
		assert_almost_eq(s.x - rh.x, lh.x, 0.01, "sticks mirrored")
		assert_almost_eq(rh.y, lh.y, 0.01)

func test_sticks_clear_of_buttons_with_safe_area_and_scales():
	for sc in [[Vector2(1920, 1080), 0.0, 0.0], [Vector2(2400, 1080), 110.0, 48.0], [Vector2(2532, 1170), 132.0, 63.0]]:
		var safe := TouchLayout.phone_safe(sc[0], sc[1], sc[2])
		for scale in [0.7, 1.0, 1.4]:
			for fs in [1.0, 1.3, 1.8]:
				var b := TouchLayout.buttons(sc[0], safe, scale, fs)
				var tag := "%s %s %s" % [sc[0], scale, fs]
				assert_eq(TouchLayout.stick_overlaps(b, sc[0], safe), [], "stick overlap " + tag)
				assert_eq(TouchLayout.overlaps(b), [], "overlap " + tag)
				assert_eq(TouchLayout.outside_safe(b, safe), [], "outside " + tag)

func test_left_stick_moves_and_right_stick_aims():
	var t := _tc()
	var r := t.stick_radius()
	var l := t.stick_home(); var a := t.aim_home()
	_touch(t, 0, l, true); _drag(t, 0, l + Vector2(0, -r * 0.8))
	assert_eq(t.stick_idx, 0)
	assert_lt(t.move.y, -0.3, "pushing the left stick forward moves forward")
	assert_eq(t.look_stick, Vector2.ZERO, "the move stick does not aim")
	_touch(t, 1, a, true); _drag(t, 1, a + Vector2(r * 0.8, 0))
	assert_eq(t.look_idx, 1)
	assert_gt(t.look_stick.x, 0.3, "tilting the aim stick right turns right")
	assert_lt(t.move.y, -0.3, "aiming does not disturb movement")
	_drag(t, 1, a + Vector2(r * 0.05, 0))
	assert_eq(t.look_stick, Vector2.ZERO, "aim stick inside its dead zone")
	_touch(t, 1, a, false)
	assert_eq(t.look_idx, -1); assert_eq(t.look_stick, Vector2.ZERO, "lifting the aim thumb stops turning")
	assert_lt(t.move.y, -0.3, "move finger still held")
	t.free()

func test_multi_touch_indices_move_aim_and_fire_together():
	var t := _tc()
	var r := t.stick_radius()
	var l := t.stick_home(); var a := t.aim_home()
	_touch(t, 3, l, true); _drag(t, 3, l + Vector2(r * 0.7, 0))
	_touch(t, 5, a, true); _drag(t, 5, a + Vector2(0, -r * 0.7))
	_touch(t, 7, t.buttons.fire[0], true)
	assert_eq(t.stick_idx, 3); assert_eq(t.look_idx, 5)
	assert_true(t.fire, "right FIRE fires")
	assert_gt(t.move.x, 0.3); assert_lt(t.look_stick.y, -0.2)
	_touch(t, 7, t.buttons.fire[0], false)
	assert_false(t.fire)
	_touch(t, 2, t.buttons.fire_l[0], true)
	assert_true(t.fire, "left FIRE fires")
	assert_eq(t.stick_idx, 3, "left FIRE does not steal the move stick")
	assert_eq(t.look_idx, 5, "left FIRE does not steal the aim stick")
	_touch(t, 9, t.buttons.fire[0], true)
	_touch(t, 2, t.buttons.fire_l[0], false)
	assert_true(t.fire, "still firing while the other FIRE is held")
	_touch(t, 9, t.buttons.fire[0], false)
	assert_false(t.fire)
	assert_eq(t.stick_idx, 3); assert_eq(t.look_idx, 5)
	t.reset()
	assert_eq(t.stick_idx, -1); assert_eq(t.look_idx, -1); assert_false(t.fire)
	assert_eq(t.look_stick, Vector2.ZERO); assert_eq(t.move, Vector2.ZERO)
	t.free()

func test_second_finger_on_the_same_side_does_not_steal_a_stick():
	var t := _tc()
	var a := t.aim_home()
	_touch(t, 0, a, true)
	_touch(t, 1, a + Vector2(-40, 60), true)
	assert_eq(t.look_idx, 0)
	_touch(t, 1, a, false)
	assert_eq(t.look_idx, 0, "releasing the extra finger leaves the aim finger")
	t.free()

func test_fire_finger_drag_still_steers():
	var t := _tc()
	_touch(t, 0, t.buttons.fire[0], true)
	_drag(t, 0, t.buttons.fire[0] + Vector2(30, 0), Vector2(30, 0))
	assert_true(t.fire)
	assert_almost_eq(t.consume_look().x, 30.0, 0.01, "sliding a FIRE finger steers")
	t.free()

func test_top_right_empty_space_is_not_the_aim_stick():
	var t := _tc()
	assert_false(t.in_aim_zone(Vector2(1000, 20)))
	assert_true(t.in_aim_zone(t.aim_home()))
	t.free()

func test_player_reads_the_aim_stick():
	assert_true(FileAccess.get_file_as_string("res://scripts/game/player.gd").contains("touch.look_stick"))

func test_help_describes_two_sticks_and_two_fire_buttons():
	var lines := " ".join(HelpPanel.controls(true))
	assert_true(lines.contains("right thumb stick"))
	assert_true(lines.contains("one FIRE button on each side"))
	assert_false(lines.contains("drag on the right half"))
