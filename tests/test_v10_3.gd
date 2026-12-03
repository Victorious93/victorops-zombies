extends GutTest
## v10.3 features: Extra Guns crate pack, wall-buy loadouts, persisted performance / audio
## settings, and the Save log file writer. All original IP.

func test_extra_guns_are_original_and_complete() -> void:
	assert_eq(Weapons.EXTRA_IDS.size(), 4)
	assert_true(Weapons.EXTRA_IDS.has(Weapons.EXTRA_WONDER))
	for id in Weapons.EXTRA_IDS:
		assert_false(Weapons.ALL_IDS.has(id), "%s stays out of the classic crate roster" % id)
		var w := Weapons.make(id)
		assert_not_null(w, id)
		assert_eq(w.id, id)
		assert_ne(w.name, "")
		assert_ne(w.upgrade_name, "")
		assert_gt(w.damage, 0)
		assert_gt(w.ads_time, 0.0)
		assert_gt(w.recoil_pattern.size(), 0)
		assert_true(Weapons.MODELS.has(id), id)
		var up := w.upgraded_version()
		assert_eq(up.display_name(), w.upgrade_name)
		assert_gt(up.damage, w.damage)

func test_prism_veil_is_a_rare_wonder_style_weapon() -> void:
	var w := Weapons.make(Weapons.EXTRA_WONDER)
	assert_eq(w.name, "Prism Veil")
	assert_gt(w.pierce, 0)
	assert_gt(w.splash, 0.0)
	assert_false(Weapons.WALL_PRICES.has(Weapons.EXTRA_WONDER), "wonder-style gun is not a wall buy")
	assert_false(Weapons.WALL_PRICES.has(Weapons.WONDER))
	assert_false(Weapons.WALL_PRICES.has(Weapons.QUEST_WONDER))

func test_classic_crate_table_unchanged() -> void:
	var t: Array = MysteryCrate.table_for(false)
	assert_eq(t, MysteryCrate.DEFAULT_TABLE)
	for id in Weapons.EXTRA_IDS:
		var present := false
		for e in t:
			if e[0] == id: present = true
		assert_false(present, id)
	var c := MysteryCrate.new()
	assert_almost_eq(c.probability_of("nova"), 0.05, 1e-9)

func test_extra_crate_table_adds_the_pack_and_keeps_classic_rolls() -> void:
	var t: Array = MysteryCrate.table_for(true)
	assert_eq(t.size(), MysteryCrate.DEFAULT_TABLE.size() + MysteryCrate.EXTRA_TABLE.size())
	var ids: Array = []
	for e in t: ids.append(e[0])
	for e in MysteryCrate.DEFAULT_TABLE:
		assert_true(ids.has(e[0]), e[0])
	for id in Weapons.EXTRA_IDS:
		assert_true(ids.has(id), id)
	var c := MysteryCrate.new(); c.use_extra(true)
	assert_gt(c.probability_of("smg"), 0.0)
	assert_gt(c.probability_of(Weapons.EXTRA_WONDER), 0.0)
	assert_lt(c.probability_of(Weapons.EXTRA_WONDER), c.probability_of("burst"))
	# the const default table must not be mutated
	assert_eq(MysteryCrate.table_for(false).size(), MysteryCrate.DEFAULT_TABLE.size())

func test_extra_crate_rolls_cover_the_new_guns_and_exclude_owned() -> void:
	var c := MysteryCrate.new(); c.use_extra(true)
	var rng := RandomNumberGenerator.new(); rng.seed = 19
	var seen := {}
	for i in 4000:
		seen[c.roll(rng)] = true
	for id in Weapons.EXTRA_IDS:
		assert_true(seen.has(id), "rolled %s" % id)
	for i in 800:
		assert_ne(c.roll(rng, Weapons.EXTRA_WONDER), Weapons.EXTRA_WONDER)
	var classic := MysteryCrate.new(); classic.use_extra(false)
	rng.seed = 5
	for i in 1500:
		assert_false(Weapons.EXTRA_IDS.has(classic.roll(rng)))

func test_wall_loadout_tables_are_data_driven() -> void:
	assert_eq(WallBuys.SPOTS.size(), 3)
	assert_eq(WallBuys.guns(WallBuys.CLASSIC), ["smg", "scatter", "rifle"])
	assert_eq(WallBuys.guns(WallBuys.SWAPPED), ["burst", "slug", "twin"])
	assert_eq(WallBuys.normalize("bogus"), WallBuys.CLASSIC)
	assert_eq(WallBuys.label_for(WallBuys.SWAPPED), "Swapped")
	for mode in WallBuys.MODES:
		for e in WallBuys.entries(mode):
			assert_true(Weapons.WALL_PRICES.has(e[1]), e[1])
			assert_eq(WallBuys.price(e[1]), e[2])
			assert_between(e[2], 500, 1500, e[1])
			assert_eq(Weapons.ammo_price(e[1]), e[2] / 2)
			assert_not_null(Weapons.make(e[1]))
			assert_ne(e[1], Weapons.EXTRA_WONDER)
			assert_ne(e[1], Weapons.WONDER)

func test_wall_arrangement_moves_the_starter_to_the_diner() -> void:
	var classic := WallBuys.arranged(WallBuys.CLASSIC, "rifle")
	assert_eq(classic[0][0], "rifle")
	assert_eq(classic.size(), 3)
	var ids: Array = []
	for row in classic: ids.append(row[0])
	assert_eq(ids.size(), 3)
	for id in WallBuys.guns(WallBuys.CLASSIC):
		assert_true(ids.has(id), id)
	var swapped := WallBuys.arranged(WallBuys.SWAPPED, "twin")
	assert_eq(swapped[0][0], "twin")
	var unknown := WallBuys.arranged(WallBuys.SWAPPED, "smg")
	assert_eq(unknown[0][0], "burst", "a Classic starter is ignored on the Swapped table")

func test_feature_settings_round_trip_and_validation() -> void:
	var s := GameSettings.new()
	assert_false(s.extra_guns)
	assert_eq(s.wall_loadout, WallBuys.CLASSIC)
	assert_eq(s.frame_limit, "unlimited")
	assert_eq(s.resolution_scale, "preset")
	assert_eq(s.audio_driver, "default")
	assert_eq(s.audio_mix, "balanced")
	assert_eq(s.frame_limit_fps(), 0)
	assert_almost_eq(s.resolution_value(0.75), 0.75, 0.0001)
	s.extra_guns = true
	s.wall_loadout = WallBuys.SWAPPED
	s.frame_limit = "30"
	s.resolution_scale = "50"
	s.audio_driver = "aaudio"
	s.audio_mix = "low_latency"
	s.audio_device = "Speaker"
	s.starter_gun = "burst"
	assert_eq(s.frame_limit_fps(), 30)
	assert_almost_eq(s.resolution_value(0.75), 0.5, 0.0001)
	var t := GameSettings.new(); t.from_dict(s.to_dict())
	assert_true(t.extra_guns)
	assert_eq(t.wall_loadout, WallBuys.SWAPPED)
	assert_eq(t.frame_limit, "30")
	assert_eq(t.resolution_scale, "50")
	assert_eq(t.audio_driver, "aaudio")
	assert_eq(t.audio_mix, "low_latency")
	assert_eq(t.audio_device, "Speaker")
	assert_eq(t.starter_gun, "burst")
	var c := GameSettings.new()
	c.from_dict({frame_limit = "90", resolution_scale = "25", audio_driver = "wasapi", audio_mix = "ultra", wall_loadout = "random", starter_gun = "bogus"})
	assert_eq(c.frame_limit, "unlimited")
	assert_eq(c.resolution_scale, "preset")
	assert_eq(c.audio_driver, "default")
	assert_eq(c.audio_mix, "balanced")
	assert_eq(c.wall_loadout, WallBuys.CLASSIC)
	assert_eq(c.starter_gun, "smg")
	# JSON round-trip, the way the cfg file stores the dictionary
	var j := GameSettings.new()
	j.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true(j.extra_guns); assert_eq(j.wall_loadout, WallBuys.SWAPPED); assert_eq(j.resolution_scale, "50")

func test_log_dumper_writes_a_timestamped_report() -> void:
	var now := {year = 2026, month = 11, day = 30, hour = 20, minute = 55, second = 7}
	assert_eq(LogDumper.filename(now), "victor-zombies-log-20261130-205507.txt")
	var s := GameSettings.new(); s.extra_guns = true; s.frame_limit = "60"
	var text := LogDumper.report(s, {fps_notes = "probe-line"})
	assert_string_contains(text, "VICTOR ZOMBIES bug report")
	assert_string_contains(text, "package com.victorious.zombie")
	assert_string_contains(text, "== device / renderer ==")
	assert_string_contains(text, "== fps / frame time ==")
	assert_string_contains(text, "probe-line")
	assert_string_contains(text, "== settings ==")
	assert_string_contains(text, "extra_guns")
	assert_string_contains(text, "true")
	var r: Dictionary = LogDumper.save(s, {}, now)
	assert_true(r.ok, str(r.error))
	assert_string_contains(r.path, "victor-zombies-log-20261130-205507.txt")
	assert_true(FileAccess.file_exists(r.path))
	var body := FileAccess.get_file_as_string(r.path)
	assert_string_contains(body, "frame_limit")
	assert_string_contains(body, "godot:")
	DirAccess.remove_absolute(r.path)
	if str(r.alt_path) != "" and FileAccess.file_exists(r.alt_path):
		DirAccess.remove_absolute(r.alt_path)

func test_help_and_shop_text_name_the_new_options() -> void:
	var help := "\n".join(HelpPanel.settings_lines())
	var shop := "\n".join(HelpPanel.shop_lines())
	assert_string_contains(help, Weapons.make("burst").name)
	assert_string_contains(help, Weapons.make(Weapons.EXTRA_WONDER).name)
	assert_string_contains(help, "Classic")
	assert_string_contains(help, "Swapped")
	assert_string_contains(help, "Save log file")
	assert_string_contains(help, "Frame limit")
	assert_string_contains(shop, Weapons.make("twin").name)
	var p := HelpPanel.make(false); assert_not_null(p); p.free()
