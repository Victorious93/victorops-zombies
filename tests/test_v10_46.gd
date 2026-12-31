extends GutTest
## v10.46 (owner, 2026-12-30): a thrown force field that keeps zombies off you while you heal, one carried at a time.
## It replaces the Aegis Bubble (gadget id "aegis").

func test_name_and_one_at_a_time():
	assert_eq(Backpack.GADGETS.aegis.name, HavenDome.NAME)
	var b := Backpack.new()
	assert_eq(b.add("aegis"), 0)
	assert_true(b.is_full_for("aegis"))
	assert_eq(b.add("aegis"), -1, "a second dome is refused even with free slots")
	assert_eq(b.add("pulse"), 1, "other gadgets still fit")
	b.use(0)
	assert_eq(b.add("aegis"), 0, "after throwing it you can carry another")

func test_covers_and_pushes_out():
	var d := HavenDome.new(Vector3(5, 0, 5))
	assert_true(d.covers(Vector3(5 + HavenDome.RADIUS - 0.1, 0.1, 5)))
	assert_false(d.covers(Vector3(5 + HavenDome.RADIUS + 0.2, 0.1, 5)))
	assert_false(d.covers(Vector3(5, 3.8, 5)), "not the floor above")
	var p := d.push_out(Vector3(6, 0, 5))
	assert_almost_eq(HavenDome.flat(p, d.at), HavenDome.RADIUS + HavenDome.BODY, 0.001)
	assert_eq(d.push_out(Vector3(20, 0, 5)), Vector3(20, 0, 5), "outside: left alone")

func test_lasts_ten_seconds_and_fades():
	var d := HavenDome.new()
	assert_eq(d.alpha(0.0), 1.0)
	var t := 0.0; var ended := false
	while not ended and t < 20.0: ended = d.update(0.1); t += 0.1
	assert_almost_eq(t, HavenDome.TIME, 0.11)
	assert_false(d.up()); assert_false(d.covers(d.at))

func test_heals_from_low_to_full_inside_it():
	assert_lt(100.0 / HavenDome.HEAL, HavenDome.TIME, "a nearly dead player is full before it ends")

func test_version_is_10_46():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.46.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=56"))

func test_ending_shoves_the_waiting_crowd_back_long_enough_to_break_out():
	# a walker at its edge stands frozen long enough for the player to cross the dome and get clear
	assert_gt(HavenDome.SHOVE_STUN, (HavenDome.RADIUS * 2.0) / 7.0, "frozen longer than a run across the dome")
	assert_gt(HavenDome.SHOVE_SLOW, HavenDome.SHOVE_STUN)
	assert_gt(HavenDome.SHOVE, HavenDome.BODY)

func test_last_zombies_give_up_on_a_chase_that_goes_nowhere():
	assert_gt(Zombie.LAST_GIVE_UP, Zombie.CHASE_GIVE_UP, "slower than the far-chase watch, so it only catches what that one misses")
	assert_lte(Zombie.LAST_FEW, 3, "never the crowd")
