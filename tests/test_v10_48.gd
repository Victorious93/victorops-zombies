extends GutTest
## v10.48: Static Wisps, floating knots of crackling static, are the special-round creature.

func test_special_rounds_send_wisps():
	assert_eq(WaveSequence.PACK_TYPE, "wisp")
	assert_eq(WaveSequence.spawn_type(5, "walker"), "wisp")
	assert_eq(WaveSequence.spawn_type(6, "walker"), "walker")
	assert_string_contains(WaveSequence.banner(5), "STATIC STORM")
	assert_false(WaveSequence.PACK_HINT.to_lower().contains("hound"))

func test_wisp_is_a_beast_not_a_body():
	assert_true(ZombieTypes.ALL.has("wisp"))
	assert_true(ZombieTypes.is_beast("wisp")); assert_true(ZombieTypes.is_beast("courser"))
	assert_false(ZombieTypes.is_beast("walker"))
	assert_eq(UndeadLook.pick_outfit("wisp", 3), "")
	assert_lt(ZombieTypes.ALL.wisp.hp, ZombieTypes.ALL.walker.hp)
	assert_lt(ZombieTypes.ALL.wisp.dmg, 1.0)

func test_core_is_the_weak_point():
	var y := ZombieTypes.WISP_CORE_Y
	assert_eq(ZombieTypes.head_height("wisp", 1.0), y)
	assert_eq(ZombieTypes.hit_part("wisp", y, y, 0.5), "head")
	assert_eq(ZombieTypes.hit_part("wisp", y + ZombieTypes.WISP_CORE_R + 0.1, y, 0.5), "body")
	assert_eq(ZombieTypes.hit_part("wisp", y - 0.4, y, 0.5), "body", "no legs to shoot")

func test_it_sounds_like_static():
	assert_eq(UndeadEntry.idle_sound("wisp", false, 2, 0), "alt_shock_v7")
	assert_true(FileAccess.file_exists("res://audio/alt_shock_v7.wav"))
	assert_true(FileAccess.file_exists("res://audio/emp_burst_v13.wav"))

func test_bob_and_flicker_stay_in_bounds():
	for i in 40:
		var t := i * 0.137
		assert_between(WispModel.bob(t, 1.0), -0.16, 0.16)
		assert_between(WispModel.flicker(t, 1.0), 0.55, 1.0)

func test_model_builds_with_a_core_and_no_rig():
	var c: Array = WispModel.build()
	var root: Node3D = c[0]
	assert_eq(root.name, "StaticWisp")
	assert_true(c[1] is AnimationPlayer)
	assert_eq(root.find_children("*", "Skeleton3D", true, false).size(), 0)
	assert_not_null(root.find_child("Core", true, false))
	root.free()

func test_version_is_10_48():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.48.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=58"))

func test_capsule_stands_on_the_floor_and_covers_the_core():
	assert_gt(ZombieTypes.WISP_BODY_H, ZombieTypes.WISP_CORE_Y + ZombieTypes.WISP_CORE_R, "the core is inside the capsule")
	var src := FileAccess.get_file_as_string("res://scripts/game/zombie.gd")
	assert_true(src.contains("shape.position.y = ZombieTypes.WISP_BODY_H * 0.5"), "bottom of the capsule at the feet")
