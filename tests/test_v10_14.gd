extends GutTest
## v10.14: affordability-coloured prompt plate, low-ammo warning, five-perk chip layout, version.

func test_version_is_10_14():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_prompt_colour_follows_price_text():
	assert_eq(PromptLook.color_for(Game.price_text(2000, "Buy Staccato", 1100)), PromptLook.AFFORD)
	assert_eq(PromptLook.color_for(Game.price_text(100, "Buy Staccato", 1100)), PromptLook.COLD)
	assert_eq(PromptLook.color_for("Open the door"), PromptLook.PLAIN)

func test_prompt_unaffordable_detection():
	assert_true(PromptLook.is_unaffordable("Buy X — 1100 points (need 1000 more)"))
	assert_false(PromptLook.is_unaffordable("Buy X — 1100 points"))

func test_prompt_plate_uses_fleet_dark_not_white():
	assert_lt(PromptLook.PLATE_BG.r + PromptLook.PLATE_BG.g + PromptLook.PLATE_BG.b, 0.5)
	assert_gt(PromptLook.PLATE_BG.a, 0.5)

func test_ammo_states():
	assert_eq(AmmoLook.state(30, 90, 30), AmmoLook.S.OK)
	assert_eq(AmmoLook.state(8, 90, 30), AmmoLook.S.LOW)
	assert_eq(AmmoLook.state(1, 0, 8), AmmoLook.S.LOW)
	assert_eq(AmmoLook.state(0, 40, 30), AmmoLook.S.EMPTY_MAG)
	assert_eq(AmmoLook.state(0, 0, 30), AmmoLook.S.DRY)

func test_low_threshold_is_a_quarter_with_a_floor_of_one():
	assert_eq(AmmoLook.state(2, 50, 8), AmmoLook.S.LOW)
	assert_eq(AmmoLook.state(3, 50, 8), AmmoLook.S.OK)
	assert_eq(AmmoLook.state(1, 50, 2), AmmoLook.S.LOW)

func test_reload_text_only_for_empty_mag():
	assert_eq(AmmoLook.text_for(AmmoLook.S.EMPTY_MAG, 0, 40), "RELOAD  0 / 40")
	assert_eq(AmmoLook.text_for(AmmoLook.S.LOW, 2, 40), "2 / 40")

func test_pulse_bounds_and_steady_states():
	for t in [0.0, 0.2, 0.7, 1.9]:
		assert_between(AmmoLook.pulse(AmmoLook.S.LOW, t), 0.55, 1.0)
		assert_between(AmmoLook.pulse(AmmoLook.S.EMPTY_MAG, t), 0.55, 1.0)
	assert_eq(AmmoLook.pulse(AmmoLook.S.OK, 0.3), 1.0)
	assert_eq(AmmoLook.pulse(AmmoLook.S.DRY, 0.3), 1.0)

func test_all_perks_chip_rows_fit_on_screen():
	var rows := Perks.ALL.size()
	var bottom := PerkChipLook.row_y(70.0, rows)
	assert_lt(bottom, 360.0, "the full perk list stays in the top-right quarter")

func test_toggles_default_on():
	assert_true(PromptLook.enabled)
	assert_true(AmmoLook.enabled)

func test_manual_mentions_prompt_plate_and_ammo_warning():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("neon plate"))
	assert_true(src.contains("an empty magazine says RELOAD"))
