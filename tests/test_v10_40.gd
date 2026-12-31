extends GutTest
## v10.40: touch controls out of the way (owner, 2026-12-30): grenade / gadget / knife moved off the thumb
## arc to the right edge, grenade and gadget need a short hold, a calmer button look.

func _tc(s := Vector2(1280, 720)) -> TouchControls:
	var t := TouchControls.new(); t.size = s; t.visible = true; t._layout()
	return t

func _touch(t: TouchControls, idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new(); e.index = idx; e.position = pos; e.pressed = pressed
	t._input(e)

func _drag(t: TouchControls, idx: int, pos: Vector2, rel := Vector2.ZERO) -> void:
	var e := InputEventScreenDrag.new(); e.index = idx; e.position = pos; e.relative = rel
	t._input(e)

func test_a_quick_tap_on_the_grenade_throws_nothing():
	var t := _tc()
	var at: Vector2 = t.buttons["grenade"][0]
	_touch(t, 0, at, true)
	t._process(0.05)
	_touch(t, 0, at, false)
	t._process(0.5)
	assert_false(t.take("grenade"), "a brush of the thumb is not a throw")
	t.free()

func test_holding_the_grenade_throws_once():
	var t := _tc()
	var at: Vector2 = t.buttons["grenade"][0]
	_touch(t, 0, at, true)
	t._process(TouchControls.HOLD_TIME * 0.5)
	assert_false(t.take("grenade"))
	t._process(TouchControls.HOLD_TIME)
	assert_true(t.take("grenade"), "held long enough: throw")
	t._process(1.0)
	assert_false(t.take("grenade"), "one throw per press")
	_touch(t, 0, at, false)
	t.free()

func test_a_swipe_that_starts_on_the_grenade_aims_instead():
	var t := _tc()
	var at: Vector2 = t.buttons["grenade"][0]
	_touch(t, 0, at, true)
	_drag(t, 0, at + Vector2(-60, 10), Vector2(-60, 10))
	t._process(1.0)
	assert_false(t.take("grenade"), "no throw")
	assert_eq(t.look_idx, 0, "the finger now turns the view")
	t.free()

func test_the_aiming_space_is_clear():
	var t := _tc()
	for p in [Vector2(900, 300), Vector2(1000, 250), Vector2(850, 200)]:
		var b := t._button_at(p)
		assert_true(b == "" or b == "use", "%s is free for aiming (got %s)" % [p, b])
	t.free()

func test_version_is_10_40():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.44.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=54"))
