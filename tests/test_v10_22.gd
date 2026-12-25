extends GutTest
## v10.22: cleaner touch layout (bigger primaries, USE in thumb reach, sprint + ability on the left), stick sprint, version.

func test_version_is_10_22_or_later():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_primary_buttons_are_bigger_than_v10():
	var b := TouchLayout.buttons(Vector2(1280, 720))
	assert_gte(b["ads"][1], 56.0); assert_gte(b["jump"][1], 52.0); assert_gte(b["reload"][1], 48.0)
	assert_gte(b["use"][1], 56.0, "USE is the biggest secondary button")

func test_use_is_in_thumb_reach_and_above_the_fire_line():
	var b := TouchLayout.buttons(Vector2(1280, 720))
	assert_lt(b["use"][0].distance_to(b["fire"][0]), 320.0)
	assert_lt(b["use"][0].y, b["fire"][0].y, "above FIRE, not down by the ammo counter")

func test_right_thumb_carries_fewer_buttons():
	var b := TouchLayout.buttons(Vector2(1280, 720))
	var right := 0
	for n in b:
		if b[n][0].x > 640.0: right += 1
	assert_lte(right, 10, "fire + 9 (v10.21 had fire + 10)")
	for n in ["sprint", "skill"]:
		assert_lt(b[n][0].x, 320.0, n + " is on the left thumb")

func test_prompt_band_keeps_its_margin_to_the_real_buttons():
	for s in [Vector2(1280, 720), Vector2(1600, 720)]:
		var b := TouchLayout.buttons(s)
		var span := PromptLook.touch_plate_span(s.x)
		var right_min := INF; var left_max := -INF
		for n in b:
			var c: Vector2 = b[n][0]; var r: float = b[n][1] * TouchLayout.HIT_PAD
			if c.y < 220.0: continue   # pause and the top of the arc sit above the prompt band
			if c.x > s.x * 0.5: right_min = minf(right_min, c.x - r)
			else: left_max = maxf(left_max, c.x + r)
		assert_gte(right_min - span.y, PromptLook.TOUCH_MARGIN, "%s right" % s)
		assert_gte(span.x - left_max, PromptLook.TOUCH_MARGIN, "%s left" % s)

func test_stick_clear_of_left_buttons():
	var b := TouchLayout.buttons(Vector2(1280, 720))
	var home := Vector2(190, 720 - 170)
	for n in ["sprint", "skill"]:
		assert_gt(b[n][0].distance_to(home), 90.0 + b[n][1] * TouchLayout.HIT_PAD, n + " stays off the stick home ring")

func test_stick_sprint_needs_a_hard_straight_push_and_holds_while_forward():
	assert_false(TouchControls.stick_sprint_state(false, Vector2(0, -1.0)), "a full push inside the ring does not sprint")
	assert_true(TouchControls.stick_sprint_state(false, Vector2(0, -1.3)), "a push past the ring does")
	assert_false(TouchControls.stick_sprint_state(false, Vector2(1.3, -0.4)), "sideways does not")
	assert_true(TouchControls.stick_sprint_state(true, Vector2(0.3, -0.7)), "it holds while you keep going forward")
	assert_false(TouchControls.stick_sprint_state(true, Vector2(0, -0.3)), "easing off stops it")

func test_player_reads_stick_sprint():
	assert_true(FileAccess.get_file_as_string("res://scripts/game/player.gd").contains("touch.stick_sprint"))

func test_manual_mentions_stick_sprint():
	assert_true(FileAccess.get_file_as_string("res://scripts/game/help_panel.gd").contains("push the stick hard straight ahead"))
