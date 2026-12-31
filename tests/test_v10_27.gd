extends GutTest
## v10.27: varied undead horde (8+ mixed walker archetypes, no adjacent duplicates, crawler & glowing special,
## consistent cyan eyes + magenta rim, AGENTS.md + TASKS.md, version 10.28.0 / code 37).

func after_all():
	HordeLook.enabled = true

func test_version_is_10_27():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.44.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=54"))
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/name="10.44.0"'))

func test_at_least_eight_distinct_walker_archetypes():
	assert_gte(HordeLook.ARCHETYPES.size(), 8)
	var uniq := {}
	for a in HordeLook.ARCHETYPES: uniq[a] = true
	assert_eq(uniq.size(), HordeLook.ARCHETYPES.size(), "all archetype names are unique")
	for req in ["laborer", "nurse", "business", "farmer", "punk", "waitress", "mechanic", "elderly"]:
		assert_true(req in HordeLook.ARCHETYPES, "has archetype %s" % req)

func test_wave_archetype_picker_avoids_adjacent_duplicates():
	var last := ""
	var seen := {}
	for i in 200:
		var next := HordeLook.pick_archetype(last, i * 17 + 3)
		assert_ne(next, last, "never repeats adjacent archetype at step %d" % i)
		assert_true(next in HordeLook.ARCHETYPES)
		seen[next] = true
		last = next
	assert_eq(seen.size(), HordeLook.ARCHETYPES.size(), "all 8 archetypes appear in wave mix")

func test_archetypes_vary_build_height_and_hunch():
	var heights := {}
	var hunches := {}
	for a in HordeLook.ARCHETYPES:
		var sc := HordeLook.archetype_scale(a)
		assert_gt(sc.y, 0.85, a); assert_lt(sc.y, 1.15, a)
		heights[int(round(sc.y * 100))] = true
		hunches[int(round(HordeLook.archetype_hunch(a) * 100))] = true
	assert_gte(heights.size(), 4, "distinct heights across archetypes")
	assert_gte(hunches.size(), 5, "distinct spine hunches across archetypes")

func test_all_archetype_parts_use_real_bones_on_both_rigs():
	for v in ["zombie_a", "zombie_b"]:
		var ch := ModelLib.character(v, Zombie.HEIGHT)
		var model: Node3D = ch[0]
		var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		for a in HordeLook.ARCHETYPES:
			var parts := HordeLook.archetype_parts(a, v)
			assert_gte(parts.size(), 4, "%s has multi-part outfit on %s" % [a, v])
			for pt in parts:
				assert_gt(sk.find_bone(pt[0]), -1, "%s bone %s on %s" % [a, pt[0], v])
		model.free()

func test_grey_green_skins_and_consistent_cyan_eyes_magenta_rim():
	HordeLook.enabled = true
	for i in HordeLook.SKIN_TINTS.size():
		var c: Color = HordeLook.skin_tint(i)
		assert_gt(c.get_luminance(), 0.42, "skin %d readable in dark" % i)
		assert_gte(c.g, c.r, "grey-green, never orange")
	for ty in ["walker", "crawler", "sprinter", "brute", "bloater", "special", "courser", "warden"]:
		assert_eq(HordeLook.eye_color(ty), HordeLook.EYE_CYAN, "%s cyan eyes" % ty)
		assert_eq(HordeLook.rim_color(ty), HordeLook.RIM_MAGENTA if ty == "special" else HordeLook.RIM_DUSK, "%s rim (v10.44: pink is the special's only)" % ty)
	assert_gt(HordeLook.eye_energy("special"), HordeLook.eye_energy("walker"))
	assert_gt(HordeLook.rim_strength("special"), HordeLook.rim_strength("walker"))

func test_roster_includes_crawler_and_glowing_special():
	assert_true(ZombieTypes.ALL.has("crawler"))
	assert_true(ZombieTypes.ALL.has("special"))
	assert_lt(float(ZombieTypes.ALL.crawler.hp), float(ZombieTypes.ALL.walker.hp))
	assert_lt(float(ZombieTypes.ALL.crawler.speed), float(ZombieTypes.ALL.walker.speed))
	assert_gt(float(ZombieTypes.ALL.special.hp), float(ZombieTypes.ALL.walker.hp))
	assert_gt(float(ZombieTypes.ALL.special.speed), float(ZombieTypes.ALL.walker.speed))
	assert_eq(ZombieTypes.crawler_chance(2), 0.0)
	assert_gt(ZombieTypes.crawler_chance(5), 0.0)
	assert_eq(ZombieTypes.special_chance(4), 0.0)
	assert_gt(ZombieTypes.special_chance(6), 0.0)

func test_each_roster_type_builds_cleanly():
	HordeLook.enabled = true
	for ty in ["walker", "crawler", "sprinter", "brute", "bloater", "special"]:
		var z := Zombie.new()
		z.archetype = "punk" if HordeLook.uses_archetype(ty) else ""
		z.ztype = ty
		z.drop_in = true
		add_child_autofree(z)
		assert_not_null(z.model, "%s built model" % ty)
		assert_gt(z.meshes.size(), 0, "%s has meshes" % ty)
		if ty == "crawler":
			assert_true(z.crawler, "crawler spawns already crawling")

func test_repo_docs_and_help_panel_updated():
	assert_true(FileAccess.file_exists("res://AGENTS.md"), "AGENTS.md exists")
	assert_true(FileAccess.file_exists("res://TASKS.md"), "TASKS.md exists")
	assert_true(FileAccess.get_file_as_string("res://CLAUDE.md").contains("AGENTS.md"))
	var hp := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(hp.contains("eight distinct townsfolk archetypes"))
	assert_true(hp.contains("glowing Specials"))
