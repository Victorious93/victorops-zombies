extends GutTest
## v10.4: original undead look (variant / outfit selection) and classic wave-sequence rules.

func test_specials_keep_early_frenzy_slots_and_skip_elites():
	assert_false(WaveSequence.is_special(4))
	assert_false(Rounds.is_special(4))
	assert_true(Rounds.is_special(5))
	assert_true(Rounds.is_special(10))
	assert_false(Rounds.is_special(15), "Warden rounds stay boss rounds")
	assert_false(Rounds.is_special(8), "Brute rounds stay Brute rounds")
	assert_false(Rounds.is_special(12))
	assert_false(Rounds.is_special(16))
	assert_false(Rounds.is_special(20))
	assert_true(WaveSequence.is_reserved(4))
	assert_true(WaveSequence.is_reserved(15))
	assert_false(WaveSequence.is_reserved(5))

func test_special_gaps_are_four_to_six_and_never_hit_reserved():
	var prev := 0
	var seen := 0
	for r in range(1, 61):
		if not WaveSequence.is_special(r): continue
		assert_false(WaveSequence.is_reserved(r), "pack round %d collides with Brute/Warden" % r)
		if prev > 0:
			var gap := r - prev
			assert_gte(gap, WaveSequence.GAP_MIN, "round %d" % r)
			assert_lte(gap, WaveSequence.GAP_MAX, "round %d" % r)
		prev = r; seen += 1
	assert_gte(seen, 10)

func test_pack_identity_is_original():
	assert_eq(WaveSequence.PACK_TYPE, "wisp", "v10.48: the special round is a Static Storm")
	assert_eq(WaveSequence.PACK_NAME, "Static Wisp")
	assert_eq(WaveSequence.PACK_DROP, "restock")
	assert_true(ZombieTypes.ALL.has("courser"))
	assert_false(WaveSequence.PACK_NAME.to_lower().contains("hell"))
	assert_false(WaveSequence.PACK_TYPE.contains("hound"))
	assert_eq(ZombieTypes.guaranteed_drop("courser"), "")
	assert_eq(PowerUps.ALL[WaveSequence.PACK_DROP].name, "RESTOCK")
	assert_lt(ZombieTypes.ALL.courser.hp, ZombieTypes.ALL.walker.hp)
	assert_gt(ZombieTypes.ALL.courser.speed, ZombieTypes.ALL.walker.speed)
	assert_lt(ZombieTypes.ALL.courser.dmg, 1.0)

func test_scaling_curve_and_caps_hold():
	assert_eq(Rounds.zombie_count(1), 6)
	assert_eq(Rounds.zombie_health(1), 150)
	assert_eq(Rounds.zombie_count(5), int((6 + 12 + 4) * WaveSequence.PACK_COUNT_SCALE))
	assert_eq(Rounds.MAX_ALIVE, 24)
	assert_eq(Rounds.INTERMISSION, WaveSequence.INTERMISSION)
	assert_eq(WaveSequence.max_alive(1), 24)
	assert_eq(WaveSequence.max_alive(5), WaveSequence.PACK_MAX_ALIVE)
	assert_lte(WaveSequence.PACK_MAX_ALIVE, Rounds.MAX_ALIVE)
	assert_gt(Rounds.zombie_count(12), Rounds.zombie_count(3) * 2)
	assert_lt(Rounds.spawn_interval(12), Rounds.spawn_interval(3))
	assert_gt(ZombieTypes.sprinter_chance(12), ZombieTypes.sprinter_chance(3))
	assert_gt(Gait.mix(12)[2], Gait.mix(3)[2])

func test_wave_table_rows_match_live_rules():
	var rows: Array = WaveSequence.table(20)
	assert_eq(rows.size(), 20)
	for row in rows:
		var r: int = row.round
		assert_eq(row.count, Rounds.zombie_count(r))
		assert_eq(row.health, Rounds.zombie_health(r))
		assert_eq(row.special, Rounds.is_special(r))
		assert_eq(row.brute, ZombieTypes.is_brute_round(r))
		assert_eq(row.boss, Rounds.is_boss(r))
		if row.special:
			assert_eq(row.type, WaveSequence.PACK_TYPE)
			assert_false(row.brute); assert_false(row.boss)

func test_outfit_and_variant_selection():
	assert_eq(Zombie.OUTFITS, UndeadLook.OUTFITS)
	assert_true("soldier" in UndeadLook.OUTFITS)
	assert_true("diner" in UndeadLook.OUTFITS)
	assert_true("mechanic" in UndeadLook.OUTFITS)
	var seen := {}
	for r in UndeadLook.OUTFITS.size() + 1:
		seen[UndeadLook.pick_outfit("walker", r)] = true
	for o in UndeadLook.OUTFITS:
		assert_true(seen.has(o), o)
	assert_eq(UndeadLook.pick_outfit("brute", 3), "")
	assert_eq(UndeadLook.pick_outfit("bloater", 3), "")
	assert_eq(UndeadLook.pick_outfit("courser", 3), "")
	assert_eq(Zombie.pick_outfit("courser", 3), "")
	assert_eq(UndeadLook.pick_variant("brute", 0.9), "zombie_a")
	assert_eq(UndeadLook.pick_variant("courser", 0.9), "zombie_a")
	UndeadLook.humans = false   # v10.27: the cartoon pair is the fallback with humans off
	assert_eq(UndeadLook.pick_variant("walker", 0.1), "zombie_b")
	assert_eq(UndeadLook.pick_variant("walker", 0.8), "zombie_a")
	UndeadLook.humans = true

func test_new_outfits_use_real_bones():
	var m = load("res://assets/models/zombie_a.glb").instantiate()
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	for o in ["soldier", "diner", "mechanic"]:
		assert_gt(Zombie.outfit_parts(o).size(), 0, o)
		for pt in Zombie.outfit_parts(o):
			assert_gt(sk.find_bone(pt[0]), -1, "%s on %s" % [o, pt[0]])
	m.free()

func test_eyes_are_neon_and_skins_stay_grey_green():
	assert_eq(UndeadLook.eye_color(1, "walker"), UndeadLook.NEON_CYAN)
	assert_eq(UndeadLook.eye_color(5, "walker"), UndeadLook.NEON_MAGENTA)
	assert_eq(UndeadLook.eye_color(8, "walker"), UndeadLook.NEON_MAGENTA)
	assert_eq(UndeadLook.eye_color(9, "walker"), UndeadLook.NEON_AMBER)
	assert_eq(UndeadLook.eye_color(6, "courser"), UndeadLook.NEON_AMBER)
	for c in [UndeadLook.NEON_CYAN, UndeadLook.NEON_MAGENTA, UndeadLook.NEON_AMBER]:
		var m := UndeadLook.eye_mat(c)
		assert_eq(m.shading_mode, BaseMaterial3D.SHADING_MODE_UNSHADED)
		assert_gt(m.emission_energy_multiplier, 1.0)
	assert_gte(UndeadLook.SKINS.size(), 6)
	for i in UndeadLook.SKINS.size():
		var c: Color = UndeadLook.SKINS[i]
		assert_true(c.g >= c.r - 0.03, "skin %d stays grey-green" % i)
	var a := UndeadLook.tint_cloth(Color(0.2, 0.3, 0.15), "soldier", 1)
	var b := UndeadLook.tint_cloth(Color(0.2, 0.3, 0.15), "soldier", 99)
	assert_ne(a, b, "tint variety across the crowd")

func test_help_names_the_pack_and_restock():
	var loop := "\n".join(HelpPanel.loop_lines())
	assert_string_contains(loop, "STATIC STORM")
	assert_string_contains(loop, "RESTOCK")
	assert_false(loop.to_lower().contains("hellhound"))

func test_hud_slam_and_banner_helpers():
	assert_string_contains(WaveSequence.banner(5), "STATIC STORM")
	assert_string_contains(WaveSequence.banner(4), "BRUTE")
	assert_string_contains(WaveSequence.banner(15), "WARDEN")
	assert_eq(WaveSequence.banner(1), "Round 1")
	assert_eq(Hud.tally(3), "|||")
	assert_eq(Hud.painted_strokes(7), 7)
	assert_eq(Hud.painted_strokes(11), 0)
	assert_gt(Hud.slam_scale(0.0), 2.0)
	assert_string_contains(Hud.countdown_text(6, 9.2), "6")
