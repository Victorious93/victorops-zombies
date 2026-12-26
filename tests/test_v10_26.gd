extends GutTest
## v10.26: floor-side DOWNSTAIRS signs raised clear of the UPSTAIRS signs, and a dark plate behind the health number.

func before_each():
	StairLook.far_readable = true
	HpLook.enabled = true

func after_all():
	StairLook.far_readable = true
	HpLook.enabled = true

func test_version_is_10_26():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.26.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=36"))
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/name="10.26.0"'))

func test_floor_side_downstairs_is_raised_but_stays_under_the_spawn_banner():
	assert_gt(StairLook.DOWN_FLOOR_Y, 1.2, "higher than the v10.25 placement that crossed the UPSTAIRS sign")
	assert_lte(StairLook.DOWN_FLOOR_Y, 1.5, "not so high that the spawn view pushes it into the objective plate")
	var src := FileAccess.get_file_as_string("res://scripts/game/facility_map.gd")
	assert_true(src.contains('label("DOWNSTAIRS", Vector3(x, UPPER_Y + StairLook.DOWN_FLOOR_Y, UPPER_Z1 + 0.12), 0.0, StairLook.DOWN_SIZE'))
	assert_false(src.contains("UPPER_Y + 1.2, UPPER_Z1 + 0.12"))

func test_floor_side_signs_keep_their_sideways_position():
	var src := FileAccess.get_file_as_string("res://scripts/game/facility_map.gd")
	# same x as the staircase and the same diner-side z: the fix is vertical, not a sideways shift
	assert_true(src.contains("Vector3(x, UPPER_Y + StairLook.DOWN_FLOOR_Y, UPPER_Z1 + 0.12)"))

func test_health_plate_is_fleet_navy_with_a_cyan_edge():
	assert_almost_eq(HpLook.PLATE.r, 11.0 / 255.0, 0.01)
	assert_almost_eq(HpLook.PLATE.g, 15.0 / 255.0, 0.01)
	assert_almost_eq(HpLook.PLATE.b, 26.0 / 255.0, 0.01)
	assert_lt(HpLook.PLATE.a, 1.0)
	assert_gt(HpLook.EDGE.b, 0.8)
	assert_lt(HpLook.EDGE.r, 0.1)
	var sb := HpLook.plate()
	assert_eq(sb.bg_color, HpLook.PLATE)
	assert_gt(sb.content_margin_left, 0.0)

func test_hud_applies_the_health_plate():
	var src := FileAccess.get_file_as_string("res://scripts/game/hud.gd")
	assert_true(src.contains("_apply_hp_look()"))
	assert_true(src.contains('hp_lbl.add_theme_stylebox_override("normal", HpLook.plate())'))

func test_manual_mentions_the_changes():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("the UPSTAIRS sign is lowered"))
	assert_true(src.contains("health number beside the health bar sits on a small dark plate"))

func test_upstairs_signs_are_lowered_for_a_vertical_gap():
	assert_lt(StairLook.UP_Y, 2.75, "lower than the v10.25 UPSTAIRS height")
	assert_gt(StairLook.UP_Y, 1.4, "still above the stair foot, not buried in the floor")
	var src := FileAccess.get_file_as_string("res://scripts/game/facility_map.gd")
	assert_true(src.contains('label("UPSTAIRS", Vector3(x, StairLook.UP_Y, STAIR_Z0 + 0.35), 0.0, StairLook.SIGN_SIZE'))
	assert_false(src.contains('label("UPSTAIRS", Vector3(x, 2.75, STAIR_Z0 + 0.35)'))
