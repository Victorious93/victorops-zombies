extends GutTest
## v10.33: co-op stage M1 rules (docs/coop_scope.md). Solo values stay as they were.

func test_version_is_10_33():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.36.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=46"))

func test_solo_is_unchanged():
	for r in [1, 5, 10, 20]:
		assert_eq(Coop.zombie_count(Rounds.zombie_count(r), 1), Rounds.zombie_count(r), "round %d" % r)
	assert_eq(Coop.bleed_out(0), LastStand.BLEED_OUT)

func test_more_players_more_zombies():
	assert_eq(Coop.zombie_count(20, 2), 30)
	assert_eq(Coop.zombie_count(20, 4), 50)
	assert_eq(Coop.zombie_count(20, 9), 50, "capped at MAX_PLAYERS")
	assert_eq(Coop.bleed_out(1), Coop.BLEED_OUT)

func test_pick_target():
	var pos := [Vector3(0, 0, 0), Vector3(5, 0, 0), Vector3(1, 0, 0)]
	assert_eq(Coop.pick_target(Vector3(0.5, 0, 0), pos, [false, false, false], [false, false, false]), 0, "nearest")
	assert_eq(Coop.pick_target(Vector3(0.5, 0, 0), pos, [true, false, false], [false, false, false]), 2, "skips the downed one")
	assert_eq(Coop.pick_target(Vector3(0.5, 0, 0), pos, [true, false, true], [false, false, false]), 1, "a standing player beats nearer downed ones")
	assert_eq(Coop.pick_target(Vector3(0.5, 0, 0), pos, [true, true, true], [false, false, false]), 0, "all down: nearest downed")
	assert_eq(Coop.pick_target(Vector3(0.5, 0, 0), pos, [false, false, false], [true, true, true]), -1, "spectators are never chased")

func test_all_out():
	assert_false(Coop.all_out([true, false], [false, false], [false, false]), "one standing")
	assert_true(Coop.all_out([true, true], [false, false], [false, false]), "both down, no self-revive")
	assert_false(Coop.all_out([true, true], [false, false], [false, true]), "a self-revive is coming")
	assert_true(Coop.all_out([true, false], [false, true], [false, false]), "the other one is spectating")

func test_last_stand_takes_a_bleed_time():
	var ls := LastStand.new()
	ls.start(false, 30.0); assert_eq(ls.left, 30.0)
	ls.start(true, 30.0); assert_eq(ls.left, LastStand.SELF_REVIVE, "self-revive timing unchanged")
	ls.start(false); assert_eq(ls.left, LastStand.BLEED_OUT)
