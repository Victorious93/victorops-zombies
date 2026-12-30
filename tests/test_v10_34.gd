extends GutTest
## v10.34 added the dual-stick layout. v10.37 removed it again at the owner's request: the checks for the
## restored classic controls (left move stick, drag-to-look, a FIRE button on each side) live in test_v10_37.gd.

func test_dual_stick_code_is_gone():
	for f in ["res://scripts/game/touch_controls.gd", "res://scripts/rules/touch_layout.gd", "res://scripts/game/player.gd"]:
		var src := FileAccess.get_file_as_string(f)
		for sym in ["look_stick", "aim_home", "aim_shape", "TOUCH_STICK_LOOK", "stick_overlaps"]:
			assert_false(src.contains(sym), "%s no longer uses %s" % [f, sym])
