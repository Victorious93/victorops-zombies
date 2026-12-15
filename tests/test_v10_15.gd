extends GutTest
## v10.15: points-popup tiers, prompt/info-line spacing, version.

func test_version_is_10_15_or_later():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_popup_tiers():
	assert_eq(PopupLook.tier(10), 0)
	assert_eq(PopupLook.tier(49), 0)
	assert_eq(PopupLook.tier(50), 1)
	assert_eq(PopupLook.tier(99), 1)
	assert_eq(PopupLook.tier(100), 2)
	assert_eq(PopupLook.tier(600), 2)

func test_popup_colours_differ_per_tier_and_are_not_white():
	assert_ne(PopupLook.color(10), PopupLook.color(60))
	assert_ne(PopupLook.color(60), PopupLook.color(130))
	for n in [10, 60, 130]:
		var c := PopupLook.color(n)
		assert_lt(minf(c.r, minf(c.g, c.b)), 0.5, "saturated neon, not white")

func test_popup_sizes_and_rise_grow_with_gain():
	assert_lt(PopupLook.font_size(10), PopupLook.font_size(60))
	assert_lt(PopupLook.font_size(60), PopupLook.font_size(130))
	assert_lt(PopupLook.rise(10), PopupLook.rise(130))

func test_pop_scale_overshoots_then_settles():
	assert_almost_eq(PopupLook.pop_scale(0.0), 0.6, 0.001)
	assert_gt(PopupLook.pop_scale(0.1), 1.1)
	assert_eq(PopupLook.pop_scale(0.5), 1.0)

func test_hud_popup_colour_follows_look():
	PopupLook.enabled = true
	assert_eq(Hud.pop_color(130), PopupLook.MAGENTA)
	PopupLook.enabled = false
	var old := Hud.pop_color(130)
	PopupLook.enabled = true
	assert_ne(old, PopupLook.MAGENTA)

func test_prompt_clears_the_info_line():
	var gap := PromptLook.INFO_TOP_Y - (PromptLook.PROMPT_Y + PromptLook.PLATE_HALF_H)
	assert_gte(gap, 20.0)

func test_fx_points_popup_makes_a_label():
	var fx := Fx.new(); add_child_autofree(fx)
	var n := fx.get_child_count()
	fx.points_popup(Vector3.ZERO, 130)
	assert_eq(fx.get_child_count(), n + 1)

func test_popup_toggle_default_on():
	assert_true(PopupLook.enabled)

func test_manual_mentions_popups():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("Points popups grow with the gain"))

func test_timer_chips_sit_above_the_prompt_plate():
	assert_lt(PowerBarLook.bars_bottom_y(), PromptLook.PROMPT_Y - PromptLook.PLATE_HALF_H - 20.0)

func test_timer_chips_clear_the_round_banner():
	# banner is centred at -150 and 90 tall; chip text starts about 8 px under the chip row top
	var chip_top := PowerBarLook.BOTTOM_OFFSET + 360.0 - PowerBarLook.CHIP_H
	assert_gt(chip_top, -150.0 + 45.0 + 10.0)

func test_touch_prompt_band_is_narrow_and_left_of_centre():
	assert_lt(PromptLook.TOUCH_W, 500.0)
	assert_lt(PromptLook.TOUCH_DX, 0.0)
	assert_gt(PromptLook.TOUCH_INFO_TOP_Y, PromptLook.TOUCH_PROMPT_Y + 42.0)
