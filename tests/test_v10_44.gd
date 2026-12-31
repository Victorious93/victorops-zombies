extends GutTest
## v10.44 (owner, 2026-12-30): the undead "look like they're glowing instead of wounds", and the gun hand
## "just doesn't look like a hand".

func test_pink_edge_is_only_for_the_special():
	for ty in ["walker", "sprinter", "crawler", "brute", "bloater", "courser", "warden"]:
		assert_ne(HordeLook.rim_color(ty), HordeLook.RIM_MAGENTA, ty)
		assert_lt(HordeLook.rim_color(ty).get_luminance(), 0.4, "%s: a dull edge, not a glow" % ty)
	assert_eq(HordeLook.rim_color("special"), HordeLook.RIM_MAGENTA)

func test_no_glowing_hair_on_the_horde():
	for arch in HordeLook.ARCHETYPES:
		for v in ["human_m", "human_f", ""]:
			for pt in HordeLook.archetype_parts(arch, v):
				assert_false(bool(pt[5]), "%s %s part %s glows" % [arch, v, pt[1]])

func test_human_skin_has_no_self_glow_and_is_darker():
	var t := Zombie.human_tint(0, "walker")
	assert_lt(t.get_luminance(), 0.85, "not a pale mint")
	var src := StandardMaterial3D.new(); src.resource_name = "Regular"
	var m := Zombie._human_mat(src, "walker", 0)
	assert_false(m.emission_enabled)

func test_humans_show_wounds_from_the_start():
	UndeadLook.grim = true
	assert_gte(UndeadLook.base_wound(), 1)

func test_hand_vertices_are_marked():
	var scn: Node3D = load("res://assets/models/fps_arms.glb").instantiate()
	var sk: Skeleton3D = scn.find_children("*", "Skeleton3D", true, false)[0]
	var mi: MeshInstance3D = scn.find_children("*", "MeshInstance3D", true, false)[0]
	var marked := FpsArms.hand_marked(mi.mesh, sk)
	var cols: PackedColorArray = marked.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var hand := 0; var arm := 0
	for c in cols:
		if c.r > 0.85: hand += 1
		elif c.r < 0.2: arm += 1
	assert_gt(hand, 100, "hands and fingers"); assert_gt(arm, 100, "sleeves")
	assert_eq(FpsArms.hand_marked(mi.mesh, sk), marked, "shared, not rebuilt per player")
	assert_true(FpsArms.hand_bone("finger_index2.r")); assert_true(FpsArms.hand_bone("wrist.l")); assert_false(FpsArms.hand_bone("forearm.r"))
	scn.free()

func test_version_is_10_44():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.47.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=57"))
