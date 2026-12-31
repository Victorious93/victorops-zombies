extends GutTest
## v10.29: sharper zombies, softer glow. Version 10.29.0 / code 39.

func after_all():
	HordeLook.enabled = true
	HordeLook.sharp = true

func test_version_is_10_29():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.45.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=55"))
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/name="10.45.0"'))

func test_sharper_heads_and_softer_rim():
	HordeLook.enabled = true
	HordeLook.sharp = true
	assert_gt(HordeLook.head_scale_for("walker", UndeadLook.head_scale("walker")), UndeadLook.head_scale("walker"))
	assert_eq(HordeLook.head_scale_for("brute", UndeadLook.head_scale("brute")), 1.0)
	assert_lt(HordeLook.rim_strength("walker"), HordeLook.RIM_STRENGTH)
	assert_lt(HordeLook.rim_strength("special"), HordeLook.SPECIAL_RIM_STRENGTH)
	assert_gt(HordeLook.eye_energy("walker"), 2.0, "cyan eyes stay bright")
	HordeLook.sharp = false
	assert_eq(HordeLook.head_scale_for("walker", UndeadLook.head_scale("walker")), UndeadLook.head_scale("walker"))
	assert_eq(HordeLook.rim_strength("special"), HordeLook.SPECIAL_RIM_STRENGTH)
	HordeLook.sharp = true

func test_face_parts_and_outfit_details():
	var faces := HordeLook.face_parts()
	assert_gte(faces.size(), 8, "brow, sockets, nose, ears, jaw, teeth")
	for a in HordeLook.ARCHETYPES:
		var d := HordeLook.sharp_details(a, "zombie_a")
		assert_gte(d.size(), 2, "%s gains outfit detail" % a)
		var d2 := HordeLook.sharp_details(a, "zombie_b")
		assert_eq(d2.size(), d.size(), "%s details on both rigs" % a)

func test_roster_still_builds_with_sharp_look():
	HordeLook.enabled = true
	HordeLook.sharp = true
	for ty in ["walker", "crawler", "sprinter", "brute", "special"]:
		var z := Zombie.new()
		z.archetype = "farmer" if HordeLook.uses_archetype(ty) else ""
		z.ztype = ty
		z.variant = "zombie_a"   # the cartoon body the face parts are fitted to (walkers may be human since v10.28)
		z.drop_in = true
		add_child_autofree(z)
		assert_not_null(z.model, ty)
		if HordeLook.uses_archetype(ty):
			assert_gt(z.face_nodes.size(), 0, "%s has face detail" % ty)

func test_no_zombie_guide_file():
	assert_false(FileAccess.file_exists("res://docs/ZOMBIE_ART_GUIDE.md"))

func test_human_bodies_keep_their_own_faces():
	HordeLook.enabled = true
	HordeLook.sharp = true
	for v in ["human_m", "human_f"]:
		var z := Zombie.new(); z.archetype = "punk"; z.variant = v; z.drop_in = true
		add_child_autofree(z)
		assert_eq(z.face_nodes.size(), 0, v + ": no procedural face over the real one")
		assert_false(z.zpose.head_lift, v + ": no extra head lift on the human clips")
		assert_eq(z.zpose.head_scale, 1.0, v)
		assert_gt(z.outfit_nodes.size(), 0, v + ": archetype marks still fitted")
