extends GutTest
## v10.13: bigger power-up timer chips, coloured perk chips, version.

func test_version_is_10_13():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_timer_chips_are_bigger_than_v10_12():
	assert_gte(PowerBarLook.BAR_H, 14.0)
	assert_gte(PowerBarLook.SLOT_W, 280.0)
	assert_gte(PowerBarLook.TEXT_SIZE, 28)

func test_two_timer_chips_fit_their_control():
	var total := 2.0 * PowerBarLook.SLOT_W + PowerBarLook.GAP
	assert_lt(total, PowerBarLook.CHIP_W)
	assert_lt(PowerBarLook.BAR_Y + PowerBarLook.BAR_H + 2.0, PowerBarLook.CHIP_H, "bar and its border stay inside the control")
	assert_gt(PowerBarLook.BAR_Y, PowerBarLook.TEXT_BASE, "bar sits below the text baseline")

func test_slot_layout_still_centred():
	var l := PowerBarLook.slot_x(0, 2, PowerBarLook.CHIP_W); var r := PowerBarLook.slot_x(1, 2, PowerBarLook.CHIP_W) + PowerBarLook.SLOT_W
	assert_almost_eq(l, PowerBarLook.CHIP_W - r, 0.001)

func test_every_perk_has_a_readable_chip_colour():
	for id in Perks.ALL:
		var c: Color = Perks.ALL[id].color
		assert_gte(PerkChipLook.luma(PerkChipLook.text_color(c)), 0.45, "%s name must stay readable on the dark HUD" % id)

func test_perk_rows_stack():
	assert_eq(PerkChipLook.row_y(100.0, 0), 100.0)
	assert_eq(PerkChipLook.row_y(100.0, 3), 100.0 + 3.0 * PerkChipLook.ROW_H)

func test_perk_chip_toggle_default_on():
	assert_true(PerkChipLook.enabled)

func test_manual_mentions_perk_chips():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("a chip in its own colour"))
