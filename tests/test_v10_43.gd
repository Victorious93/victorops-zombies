extends GutTest
## v10.43 (owner, 2026-12-30): a computer terminal with a roll dial replaces the Tech Locker and armour racks,
## and armour upgrades can be bought there.

func _player() -> Player:
	var p := Player.new()
	p.economy = Economy.new(5000); p.backpack = Backpack.new(); p.armor = ArmorState.new()
	return p

func test_menu_lists_every_gadget_armour_and_plating():
	var p := _player()
	var rows := Terminal.items(p, false)
	assert_eq(rows.size(), Backpack.GADGETS.size() + 4)
	var ids := rows.map(func(r): return r.id)
	for g in Backpack.GADGETS: assert_has(ids, "gadget:" + g)
	for a in ["light", "medium", "heavy"]: assert_has(ids, "armor:" + a)
	assert_has(ids, "plating")
	p.free()

func test_plating_needs_power_and_shows_next_tier():
	var p := _player()
	var r: Dictionary = Terminal.items(p, false).filter(func(x): return x.id == "plating")[0]
	assert_false(r.ok); assert_eq(r.why, "Needs power")
	r = Terminal.items(p, true).filter(func(x): return x.id == "plating")[0]
	assert_true(r.ok); assert_eq(r.name, ArmorState.TIERS[0].name); assert_eq(int(r.cost), int(ArmorState.TIERS[0].cost))
	p.armor.tier = ArmorState.TIERS.size()
	r = Terminal.items(p, true).filter(func(x): return x.id == "plating")[0]
	assert_false(r.ok); assert_eq(r.why, "Maxed")
	p.free()

func test_full_armour_greys_out_packs():
	var p := _player()
	p.armor.value = p.armor.max_value
	for r in Terminal.items(p, true):
		if r.kind == "armor": assert_false(r.ok)
	p.free()

func test_wheel_wraps_both_ways():
	assert_eq(Terminal.spin(0, -1, 7), 6)
	assert_eq(Terminal.spin(6, 1, 7), 0)
	assert_eq(Terminal.spin(2, 9, 7), 4)
	assert_eq(Terminal.spin(0, 3, 0), 0)

func test_version_is_10_43():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.46.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=56"))
