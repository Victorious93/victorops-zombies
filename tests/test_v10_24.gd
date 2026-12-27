extends GutTest
## v10.24: magenta LAST STAND / DOWN banners (split from the red-pink downed plate), neon stair nosings and signs in
## the Victory Diner, and the revealed Mystery Crate weapon name. Version.

func before_each():
	BannerLook.stand_split = true
	StairLook.enabled = true
	CrateLook.enabled = true

func test_version_is_10_24():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.26.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/code=36'))

func test_downed_banner_is_magenta_and_plate_stays_red_pink():
	assert_eq(BannerLook.color("LAST STAND", BannerLook.Kind.STAND), BannerLook.MAGENTA)
	assert_eq(BannerLook.color("DOWN", BannerLook.Kind.STAND), BannerLook.MAGENTA)
	assert_eq(LastStandLook.color(false), BannerLook.DANGER, "bleeding-out plate keeps its red-pink")
	assert_ne(BannerLook.color("LAST STAND", BannerLook.Kind.STAND), LastStandLook.color(false))
	var src := FileAccess.get_file_as_string("res://scripts/game/game.gd")
	assert_true(src.contains('hud.banner("LAST STAND", 1.8, BannerLook.Kind.STAND)'))
	assert_true(src.contains('hud.banner("DOWN", 1.8, BannerLook.Kind.STAND)'))

func test_stand_toggle_restores_the_old_colour_and_other_kinds_are_unchanged():
	BannerLook.stand_split = false
	assert_eq(BannerLook.color("LAST STAND", BannerLook.Kind.STAND), BannerLook.DANGER)
	BannerLook.stand_split = true
	assert_eq(BannerLook.color("Round 7 · BRUTE", BannerLook.Kind.DANGER), BannerLook.DANGER)
	assert_eq(BannerLook.color("Round 6", BannerLook.Kind.ROUND), BannerLook.MAGENTA)
	assert_eq(BannerLook.color("Power restored", BannerLook.Kind.GOOD), BannerLook.CYAN)

func test_stair_nosing_material_is_neon_cyan_and_unshaded():
	var m := StairLook.nosing_material()
	assert_true(m.emission_enabled)
	assert_eq(m.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert_gt(m.albedo_color.b, m.albedo_color.r)
	assert_gt(m.albedo_color.g, 0.7)
	assert_eq(StairLook.SIGN_COLOR, BannerLook.CYAN)
	assert_gt(StairLook.SIGN_SIZE, 40, "bigger than the old 40 px UPSTAIRS label")

func test_stair_signs_are_built_for_both_staircases():
	var src := FileAccess.get_file_as_string("res://scripts/game/facility_map.gd")
	assert_true(src.contains('label("UPSTAIRS", Vector3(x, StairLook.UP_Y, STAIR_Z0 + 0.35)'))
	assert_true(src.contains('label("DOWNSTAIRS", Vector3(x, UPPER_Y + 2.3, UPPER_Z1 - 0.3)'))
	assert_true(src.contains("StairLook.nosing_material()"))

func test_crate_reveal_name_label():
	var c := CrateNode.new()
	add_child_autofree(c)
	c.build()
	assert_not_null(c.name_lbl)
	assert_false(c.name_lbl.visible, "hidden while idle")
	c.result = "rifle"
	c.state = CrateNode.State.READY
	c._show_name()
	assert_true(c.name_lbl.visible)
	assert_eq(c.name_lbl.text, Weapons.make("rifle").name)
	c.close()
	assert_false(c.name_lbl.visible, "hidden again once the crate closes")

func test_crate_name_toggle_and_colour():
	var c := CrateNode.new()
	add_child_autofree(c)
	c.build()
	CrateLook.enabled = false
	c.result = "rifle"
	c._show_name()
	assert_false(c.name_lbl.visible)
	assert_eq(CrateLook.NAME_COLOR, BannerLook.CYAN)
	assert_gt(CrateLook.NAME_Y, 1.36 + 0.5, "floats above the revealed gun")

func test_manual_mentions_the_changes():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("magenta"))
	assert_true(src.contains("DOWNSTAIRS sign"))
	assert_true(src.contains("weapon name floats above the crate"))
