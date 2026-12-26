extends GutTest
## v10.25: larger objective line on a dark plate, and larger floor-side DOWNSTAIRS signs in the Victory Diner. Version.

func before_each():
	ObjectiveLook.enabled = true
	StairLook.far_readable = true

func after_all():
	ObjectiveLook.enabled = true
	StairLook.far_readable = true

func test_version_is_10_25():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.26.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/code=36'))
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/name="10.26.0"'))

func test_objective_line_is_larger_and_larger_still_on_touch():
	assert_eq(ObjectiveLook.font_size(false), 28)
	assert_eq(ObjectiveLook.font_size(true), 32)
	assert_gt(ObjectiveLook.font_size(true), ObjectiveLook.font_size(false))

func test_objective_toggle_restores_the_old_size():
	ObjectiveLook.enabled = false
	assert_eq(ObjectiveLook.font_size(false), 20)
	assert_eq(ObjectiveLook.font_size(true), 20)

func test_objective_plate_is_fleet_navy_with_cyan_edge_and_centred():
	assert_almost_eq(ObjectiveLook.PLATE.r, 11.0 / 255.0, 0.01)
	assert_lt(ObjectiveLook.PLATE.a, 1.0, "plate is slightly see-through")
	assert_gt(ObjectiveLook.EDGE.b, 0.8)
	assert_lt(ObjectiveLook.EDGE.r, 0.1)
	var r := ObjectiveLook.plate_rect(Vector2(900, 44), 400.0, 36.0)
	assert_almost_eq(r.size.x, 400.0 + ObjectiveLook.PAD_X * 2.0, 0.01)
	assert_almost_eq(r.size.y, 36.0 + ObjectiveLook.PAD_Y * 2.0, 0.01)
	assert_almost_eq(r.position.x + r.size.x * 0.5, 450.0, 0.01, "centred on the label")
	assert_true(r.size.x <= 900.0)

func test_hud_draws_the_plate_behind_the_objective_text():
	var src := FileAccess.get_file_as_string("res://scripts/game/hud.gd")
	assert_true(src.contains("move_child(obj_plate, obj_lbl.get_index())"))
	assert_true(src.contains("_apply_objective_look()"))

func test_floor_side_downstairs_signs_are_larger_and_face_the_floor():
	assert_gt(StairLook.DOWN_SIZE, StairLook.SIGN_SIZE)
	var src := FileAccess.get_file_as_string("res://scripts/game/facility_map.gd")
	assert_true(src.contains('label("DOWNSTAIRS", Vector3(x, UPPER_Y + StairLook.DOWN_FLOOR_Y, UPPER_Z1 + 0.12), 0.0, StairLook.DOWN_SIZE'))
	assert_true(src.contains("dn.billboard = BaseMaterial3D.BILLBOARD_DISABLED"))

func test_manual_mentions_the_changes():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("larger DOWNSTAIRS sign on the diner side"))
	assert_true(src.contains("dark plate with a cyan edge"))
