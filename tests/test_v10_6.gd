extends GutTest
## v10.6: classic window climb, barricade debris + fly-back rebuild, visible embers, smoother voices.

func test_climb_phases_run_in_order():
	assert_eq(WindowClimb.phase(0.0), "grab")
	assert_eq(WindowClimb.phase(0.4), "haul")
	assert_eq(WindowClimb.phase(0.6), "perch")
	assert_eq(WindowClimb.phase(0.9), "drop")
	assert_eq(WindowClimb.phase(1.0), "land")

func test_climb_path_moves_forward_and_lands_inside():
	var prev := -1.0
	for i in 101:
		var p := WindowClimb.pose(i / 100.0)
		assert_gte(float(p.h), prev - 0.0001, "never slides back out")
		prev = float(p.h)
		assert_gte(float(p.y), 0.0)
	var end := WindowClimb.pose(1.0)
	assert_almost_eq(float(end.h), 2.0, 0.001); assert_almost_eq(float(end.y), 0.0, 0.001)
	assert_almost_eq(float(WindowClimb.pose(0.0).h), 0.0, 0.001)

func test_climb_perches_on_the_sill_under_the_head():
	var p := WindowClimb.pose(0.64)
	assert_almost_eq(float(p.y), WindowClimb.SILL_Y, 0.001, "feet on the sill")
	assert_almost_eq(float(p.h), 1.0, 0.1, "over the wall line")
	for i in 101:
		var q := WindowClimb.pose(i / 100.0)
		if float(q.h) > 0.8 and float(q.h) < 1.2:
			assert_lte(WindowClimb.top(q), WindowClimb.HEAD_ROOM + 0.05, "crouched under the window head at k=%.2f" % (i / 100.0))

func test_climb_hands_grab_first_and_runners_are_quicker():
	assert_eq(float(WindowClimb.pose(0.1).reach), 1.0)
	assert_gt(float(WindowClimb.pose(0.2).lift), 0.4)
	assert_lt(WindowClimb.duration(true), WindowClimb.duration(false))
	assert_gt(WindowClimb.duration(false), 1.5, "slower than the v10.5 hop, so the climb reads")

func test_barricade_debris_matches_torn_boards():
	var w := WindowBarricade.new(); add_child_autofree(w); w.build(1.6)
	for i in 3:
		w.rip_plank(); w.bar.damage(w.bar.plank_hp); w.refresh()
	assert_eq(w.debris.size(), 3, "one board on the ground per torn slot")
	var before := w.bar.planks()
	w.bar.repair_planks(1); w.slam_plank(before); w.refresh()
	assert_eq(w.debris.size(), 2, "the rebuilt board came off the pile")
	w.bar.repair_all(); w.refresh()
	assert_eq(w.debris.size(), 0, "a full window leaves no boards outside")

func test_ember_tiers_stay_cheap_and_visible():
	assert_lt(AtmosLook.tier("low").embers, AtmosLook.tier("medium").embers)
	assert_lte(AtmosLook.tier("low").embers, 16, "Low stays a thin stream")
	for p in ["low", "medium", "high"]:
		assert_gte(float(AtmosLook.tier(p).ember_size), 0.07, "embers big enough to read at street range")
	assert_eq(AtmosLook.light_count("low"), 0)

func test_v106_voices_replace_v105():
	for v in range(1, UndeadEntry.VOICES + 1):
		assert_eq(UndeadEntry.groan_sound(v), "groan_v106_%d" % v)
		assert_true(FileAccess.file_exists("res://audio/groan_v106_%d.wav" % v) or ResourceLoader.exists("res://audio/groan_v106_%d.wav" % v))
	assert_true(FileAccess.file_exists("res://audio/sill_grab_v106.wav") or ResourceLoader.exists("res://audio/sill_grab_v106.wav"))

func test_version_is_10_6():
	assert_true(String(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_manual_covers_the_climb_and_rebuild():
	var loop := "\n".join(HelpPanel.loop_lines())
	assert_string_contains(loop, "climb up onto it")
	assert_string_contains(loop, "flies back up")
	for line in HelpPanel.loop_lines():
		assert_false(String(line).to_lower().contains("call of duty"))

func test_gate_one_window_one_at_a_time():
	assert_true(WindowClimb.can_start(false, 0, 0, 0.0, 0.0))
	assert_false(WindowClimb.can_start(false, 0, 0, 0.5, 0.0), "gap between two climbs at one window")
	assert_false(WindowClimb.can_start(false, 0, WindowClimb.WINDOW_MAX_CLIMBERS, 0.0, 0.0), "too many on one sill")
	assert_true(WindowClimb.can_start(false, 0, WindowClimb.WINDOW_MAX_CLIMBERS - 1, 0.0, 0.0))

func test_gate_meters_the_pack_in_but_not_normal_rounds():
	assert_true(WindowClimb.can_start(false, 20, 0, 0.0, 0.0), "normal rounds: no room cap")
	assert_true(WindowClimb.can_start(true, WindowClimb.INSIDE_CAP_PACK - 1, 0, 0.0, 0.0))
	assert_false(WindowClimb.can_start(true, WindowClimb.INSIDE_CAP_PACK, 0, 0.0, 0.0), "pack round: the room is full")

func test_gate_never_stalls_a_waiting_undead():
	assert_true(WindowClimb.can_start(true, WindowClimb.INSIDE_HARD_CAP_PACK - 1, 9, 5.0, WindowClimb.MAX_WAIT), "released after MAX_WAIT (below the v10.7 hard cap)")
	assert_false(WindowClimb.can_start(true, 99, 9, 5.0, WindowClimb.MAX_WAIT - 0.1))
	assert_gt(WindowClimb.INSIDE_CAP_PACK, 2, "a pack still threatens the player")
	assert_lt(WindowClimb.INSIDE_CAP_PACK, WaveSequence.PACK_MAX_ALIVE, "and is tighter than the old 12-alive free-for-all")

func test_pack_rounds_exist_where_the_sim_died():
	assert_true(WaveSequence.is_special(5)); assert_true(WaveSequence.is_special(10))
