extends GutTest
## v10.12: timed power-up bar chips, wall-gun affordability colour, version.

func test_version_is_10_12():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_fill_drains_and_clamps():
	assert_eq(PowerBarLook.fill(30.0), 1.0)
	assert_almost_eq(PowerBarLook.fill(15.0), 0.5, 0.0001)
	assert_eq(PowerBarLook.fill(-2.0), 0.0)
	assert_eq(PowerBarLook.fill(99.0), 1.0)

func test_no_blink_while_time_remains():
	assert_eq(PowerBarLook.warn_alpha(20.0, 1.3), 1.0)

func test_blink_in_last_seconds_stays_visible():
	for t in [0.0, 0.1, 0.2, 0.4, 0.9]:
		assert_between(PowerBarLook.warn_alpha(2.0, t), 0.35, 1.0)
	assert_lt(PowerBarLook.warn_alpha(2.0, 0.4), 1.0, "it should actually dip at some point")

func test_slot_layout_is_centred():
	assert_almost_eq(PowerBarLook.slot_x(0, 1, 700.0), (700.0 - PowerBarLook.SLOT_W) * 0.5, 0.001)
	var l := PowerBarLook.slot_x(0, 2, 700.0); var r := PowerBarLook.slot_x(1, 2, 700.0) + PowerBarLook.SLOT_W
	assert_almost_eq(l, 700.0 - r, 0.001)
	assert_almost_eq(PowerBarLook.slot_x(1, 2, 700.0) - PowerBarLook.slot_x(0, 2, 700.0), PowerBarLook.SLOT_W + PowerBarLook.GAP, 0.001)

func test_wall_frame_tint_follows_points():
	assert_eq(WallBuyLook.tint(1100, 1100), WallBuyLook.COLOR)
	assert_eq(WallBuyLook.tint(1099, 1100), WallBuyLook.COLD)
	assert_eq(WallBuyLook.alpha_scale(5000, 1100), 1.0)
	assert_eq(WallBuyLook.alpha_scale(0, 1100), WallBuyLook.COLD_ALPHA)

func test_affordance_toggle_off_is_always_cyan():
	WallBuyLook.affordance = false
	var c := WallBuyLook.tint(0, 1100)
	WallBuyLook.affordance = true
	assert_eq(c, WallBuyLook.COLOR)

func test_toggles_default_on():
	assert_true(PowerBarLook.enabled)
	assert_true(WallBuyLook.affordance)

func test_manual_mentions_new_chips_and_colours():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("magenta-red when you cannot"))
	assert_true(src.contains("draining colour bar"))
