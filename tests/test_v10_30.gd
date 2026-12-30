extends GutTest
## v10.30: human walkers drop to the procedural crawl after a leg shot.

func test_version_is_10_30():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.34.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=44"))
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/name="10.34.0"'))

func test_humans_can_crawl():
	for v in ["human_m", "human_f"]:
		var z := Zombie.new(); z.variant = v; z.drop_in = true
		add_child_autofree(z)
		assert_true(z.can_crawl(), v)
		z._become_crawler(true)
		assert_true(z.crawler and z.proc_crawl, v + ": procedural crawl (no Crawl clip on the human rig)")
		assert_true(z.zpose.crawl, v)
		for b in ["UpperLeg.L", "UpperLeg.R"]:
			assert_true(z.has_meta("popped_" + b.replace(".", "_")), v + ": " + b + " torn off")
			assert_lt(z.skel.get_bone_pose_scale(z.skel.find_bone(b)).x, 0.01, v + ": " + b + " collapsed")
		assert_lt((z.shape.shape as CapsuleShape3D).height, 1.0, v + ": low collider")

func test_human_crawl_pose_lies_prone():
	var z := Zombie.new(); z.variant = "human_f"; z.drop_in = true
	add_child_autofree(z)
	z._become_crawler(true)
	for i in 30: z._crawl_pose(0.3)
	assert_almost_eq(z.model.rotation.x, Zombie.CRAWL_PITCH, 0.05)
