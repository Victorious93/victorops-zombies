extends GutTest
## v10.28: walkers and sprinters are human undead (Quaternius Universal Base Characters, CC0), men and women.

const RIG := ["Hips", "Abdomen", "Torso", "Neck", "Head", "Shoulder.L", "Shoulder.R", "UpperArm.L", "UpperArm.R",
	"LowerArm.L", "LowerArm.R", "UpperLeg.L", "UpperLeg.R", "LowerLeg.L", "LowerLeg.R"]
const CLIPS := ["Walk", "Idle", "Run", "Run_Arms", "Punch", "Idle_Attack", "Run_Attack", "HitReact", "Death"]

func after_each():
	UndeadLook.humans = true

func test_version_is_10_29_after_10_28():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.37.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=47"))
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/name="10.37.0"'))

func test_walkers_and_sprinters_are_men_and_women():
	for t in ["walker", "sprinter"]:
		assert_eq(UndeadLook.pick_variant(t, 0.1), "human_f", t)
		assert_eq(UndeadLook.pick_variant(t, 0.9), "human_m", t)
	assert_eq(UndeadLook.pick_variant("brute", 0.5), "zombie_a", "heavies keep their silhouettes")
	assert_eq(UndeadLook.pick_variant("warden", 0.5), "zombie_a")
	assert_eq(UndeadLook.pick_variant("bloater", 0.5), "zombie_b")
	assert_eq(UndeadLook.pick_variant("courser", 0.5), "zombie_a")
	assert_true(UndeadLook.pick_variant("crawler", 0.5).begins_with("zombie_"), "crawlers keep the rig with a Crawl clip")
	assert_true(UndeadLook.pick_variant("special", 0.5).begins_with("zombie_"), "specials keep the rig their accents are fitted to")
	UndeadLook.humans = false
	assert_eq(UndeadLook.pick_variant("walker", 0.9), "zombie_a", "off = the cartoon pair")

func test_human_heads_are_not_shrunk():
	assert_eq(UndeadLook.head_scale_for("walker", "human_m"), 1.0)
	assert_eq(UndeadLook.head_scale_for("sprinter", "human_f"), 1.0)
	assert_lt(UndeadLook.head_scale_for("walker", "zombie_a"), 1.0, "the cartoon heads still shrink")

func _skel(root: Node) -> Skeleton3D:
	var s := root.find_children("*", "Skeleton3D", true, false)
	return s[0] if not s.is_empty() else null

func test_both_bodies_carry_the_game_rig_and_zombie_clips():
	for v in ["human_m", "human_f"]:
		var c := ModelLib.character(v, 1.8); var root: Node3D = c[0]; var ap: AnimationPlayer = c[1]
		add_child_autofree(root)
		var sk := _skel(root)
		assert_not_null(sk, v)
		for b in RIG: assert_gte(sk.find_bone(b), 0, "%s has %s" % [v, b])
		assert_not_null(ap, v)
		for k in CLIPS: assert_ne(ModelLib.anim_name(ap, [k]), "", "%s clip %s" % [v, k])
		# every track of every clip drives a bone that exists, so nothing is silently dropped
		for k in CLIPS:
			var a := ap.get_animation(ModelLib.anim_name(ap, [k]))
			for t in a.get_track_count():
				var bone := str(a.track_get_path(t)).get_slice(":", 1)
				assert_gte(sk.find_bone(bone), 0, "%s %s drives %s" % [v, k, bone])
		assert_not_null(sk.get_node_or_null("Eyes"), v + " has eyeballs")
		assert_not_null(sk.get_node_or_null("Body"), v + " has a body")

func test_height_is_normalised():
	for v in ["human_m", "human_f"]:
		var c := ModelLib.character(v, 1.8); var root: Node3D = c[0]
		add_child_autofree(root)
		var acc := [null]; ModelLib._merge(root, Transform3D(), acc)
		var a: AABB = acc[0]
		assert_almost_eq(a.size.y, 1.8, 0.06, v)
		assert_almost_eq(a.position.y, 0.0, 0.05, v + " feet on the floor")

func test_one_hairstyle_at_most():
	for v in ["human_m", "human_f"]:
		for roll in 6:
			var c := HumanModel.build(v, 1.8, roll); var root: Node3D = c[0]
			add_child_autofree(root)
			var n := 0
			for h in HumanModel.HAIR[v]: if _skel(root).get_node_or_null(String(h)): n += 1
			assert_lte(n, 1, "%s roll %d" % [v, roll])
	assert_eq(HumanModel.hair_index("human_m", 3), -1, "a bald man in the mix")
	assert_gte(HumanModel.hair_index("human_f", 3), 0, "the women always have hair")

func test_skin_hidden_by_the_clothes_is_trimmed():
	for v in ["human_m", "human_f"]:
		var root: Node3D = HumanModel.build(v, 1.8)[0]; add_child_autofree(root)
		var body := _skel(root).get_node("Body") as MeshInstance3D
		var tris := 0
		for s in body.mesh.get_surface_count(): tris += (body.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		assert_lt(tris, 9000, v + ": skin under the clothes is gone (the source bodies have about 12,600 triangles)")
		assert_gt(tris, 3000, v + ": the visible skin is kept")

func test_human_zombie_spawns_with_glowing_eyes_and_baked_arms():
	for v in ["human_m", "human_f"]:
		var z := Zombie.new(); z.variant = v; z.drop_in = true
		add_child_autofree(z)
		assert_true(z.anims.has("Walk") and z.anims.has("Run") and z.anims.has("Death") and z.anims.has("Punch"), v)
		assert_eq(z.eyes.size(), 1, v + ": the real eyeballs glow, no extra spheres")
		assert_true(z.zpose.arms_baked, v)
		assert_eq(z.zpose.head_scale, 1.0, v)
		assert_eq(z.outfit_nodes.size(), 0, v + ": no procedural cloth shells over the real clothes")

func test_human_materials_keep_the_baked_rot():
	var z := Zombie.new(); z.variant = "human_f"; z.drop_in = true
	add_child_autofree(z)
	var found_skin := false
	for mi in z.meshes:
		var m3 := mi as MeshInstance3D
		for s in m3.mesh.get_surface_count():
			var m := m3.get_active_material(s)
			if m is StandardMaterial3D and Zombie.human_kind(String(m.resource_name)) == "skin":
				found_skin = true
				var t: Texture2D = (m as StandardMaterial3D).albedo_texture
				assert_true(t != null and t.resource_path.ends_with("_Rot.png"), "rotted skin map")
	assert_true(found_skin)
	var tint := Zombie.human_tint(3, "walker")
	assert_gte(tint.g, tint.r - 0.001, "never orange")
	assert_gt(tint.get_luminance(), 0.7, "the tint only nudges the baked texture")

func test_rot_textures_and_licences_are_shipped():
	for f in ["T_Superhero_Male_Rot.png", "T_Superhero_Female_Rot.png", "T_Regular_Male_Rot.png", "T_Peasant_Rot.png",
			"T_Hair_1_Rot.png", "T_Hair_2_Rot.png", "License_UniversalBaseCharacters.txt", "License_ModularCharacterOutfits.txt",
			"License_UniversalAnimationLibrary.txt", "License_UniversalAnimationLibrary2.txt"]:
		assert_true(FileAccess.file_exists("res://assets/models/humans/" + f), f)
	assert_true(FileAccess.get_file_as_string("res://ASSETS.md").contains("Universal Base Characters"))

func test_archetypes_dye_the_real_clothes_instead_of_adding_shells():
	var was := HordeLook.enabled
	HordeLook.enabled = true
	for v in ["human_m", "human_f"]:
		var z := Zombie.new(); z.variant = v; z.drop_in = true
		add_child_autofree(z)
		for a in HordeLook.ARCHETYPES:
			z.set_archetype(a)
			var big := 0
			for ba in z.outfit_nodes:
				for mi in ba.get_children():
					if mi is MeshInstance3D and (mi as MeshInstance3D).mesh == Zombie.part_mesh("shell") and (mi as MeshInstance3D).transform.basis.get_scale().y >= Zombie.HUMAN_SHELL_MAX_H * 0.9:
						big += 1
			assert_eq(big, 0, "%s %s: no coat or skirt shell over the real clothes" % [v, a])
			var dyed := false
			for mi in z.meshes:
				if String(mi.name).ends_with("_Peasant_Body"):
					var m := (mi as MeshInstance3D).get_active_material(0) as StandardMaterial3D
					dyed = m != null and m != (mi as MeshInstance3D).get_meta("undyed_0")
			assert_true(dyed, "%s %s: shirt dyed with the archetype colour" % [v, a])
		z.set_archetype("")
		for mi in z.meshes:
			if String(mi.name).ends_with("_Peasant_Body"):
				assert_eq((mi as MeshInstance3D).get_active_material(0), (mi as MeshInstance3D).get_meta("undyed_0"), v + ": undyed again")
	HordeLook.enabled = was

func test_dye_keeps_cloth_detail_readable():
	for c in [Color(0.08, 0.08, 0.10), Color(0.66, 0.30, 0.44), Color(0.9, 0.9, 0.9)]:
		var d := Zombie.human_dye_color(c)
		assert_gte(maxf(d.r, maxf(d.g, d.b)), 0.69, "brightest channel lifted")
		assert_lte(maxf(d.r, maxf(d.g, d.b)), 1.0)
