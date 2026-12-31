extends GutTest
## v10.47: Holster Brew, a tonic that lets you carry a third gun.

func test_holster_brew_is_a_tonic():
	assert_true(Perks.ALL.has("holster"))
	assert_eq(Perks.ALL.holster.name, "Holster Brew")
	assert_eq(Perks.HOLSTER_SLOTS, Loadout.MAX_SLOTS + 1)

func test_loadout_holds_three_guns_with_a_third_slot():
	var l := Loadout.new(Weapons.make("sidearm"))
	l.give(Weapons.make("rifle")); l.give(Weapons.make("scatter"))
	assert_eq(l.slots.size(), 2, "two slots without the tonic: the third gun replaced the one in hand")
	l.set_max_slots(3)
	l.give(Weapons.make("smg"))
	assert_eq(l.slots.size(), 3)
	assert_eq(l.weapon().id, "smg")
	l.give(Weapons.make("lmg"))
	assert_eq(l.slots.size(), 3, "a fourth gun replaces the one in hand")
	assert_eq(l.weapon().id, "lmg")

func test_cycle_visits_every_gun():
	var l := Loadout.new(Weapons.make("sidearm")); l.set_max_slots(3)
	l.give(Weapons.make("rifle")); l.give(Weapons.make("scatter"))
	var ids := []
	for i in 3:
		ids.append(l.weapon().id); l.cycle()
	ids.sort()
	assert_eq(ids, ["rifle", "scatter", "sidearm"])

func test_shrinking_keeps_the_gun_in_hand():
	var l := Loadout.new(Weapons.make("sidearm")); l.set_max_slots(3)
	l.give(Weapons.make("rifle")); l.give(Weapons.make("scatter"))
	l.current = 2   # holding the newest gun
	var gone := l.set_max_slots(2)
	assert_eq(gone.size(), 1)
	assert_eq(l.weapon().id, "scatter", "the gun in hand stays")
	assert_eq((gone[0] as WeaponDef).id, "rifle")
	l = Loadout.new(Weapons.make("sidearm")); l.set_max_slots(3)
	l.give(Weapons.make("rifle")); l.give(Weapons.make("scatter")); l.current = 0
	gone = l.set_max_slots(2)
	assert_eq(l.weapon().id, "sidearm"); assert_eq((gone[0] as WeaponDef).id, "scatter", "the newest gun not in hand goes")

func test_machine_is_upstairs_and_not_usable_from_below():
	var src := FileAccess.get_file_as_string("res://scripts/game/facility_map.gd")
	assert_true(src.contains('"holster": [Vector3(8.8, UPPER_Y, -8.4)'))
	assert_gt(FacilityMap.UPPER_Y + 1.0, Game.USE_REACH_Y, "the machine front is out of reach from the floor below")
	assert_lt(1.65, Game.USE_REACH_Y, "an upstairs window is still in reach from the upstairs floor")

func test_help_mentions_it():
	assert_string_contains("\n".join(HelpPanel.shop_lines()), "Holster Brew")

func test_version_is_10_47():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.47.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=57"))

func test_dome_end_throws_the_crowd_back():
	# knock decays at 12 m/s2 in Zombie._nav_move: v^2 / 24 metres of push
	var push := HavenDome.SHOVE_PUSH * HavenDome.SHOVE_PUSH / 24.0
	assert_gt(push, 2.0, "the ring round the dome is pushed a couple of metres clear")
	assert_gt(HavenDome.RADIUS + HavenDome.SHOVE, 4.5, "the second ring is shoved too")

func test_dome_zaps_the_ring_pressed_against_it():
	assert_almost_eq(HavenDome.ZAP_EVERY, 1.0, 0.001)
	var per_dome := HavenDome.ZAP_FRAC * floor(HavenDome.TIME / HavenDome.ZAP_EVERY)
	assert_between(per_dome, 0.5, 1.0, "a walker pressed on it all the way loses over half its health, not all of it")
