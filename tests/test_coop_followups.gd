extends GutTest
## v10.38: the last host-only co-op pieces (docs/coop_scope.md): Pulse, Fortify and Aegis from the joining
## phone, Upgrade Pak and gadget floor drops, the Workbench quest and the Pact Stone.

func test_version_is_10_38():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.38.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=48"))
	assert_eq(NetCodec.PROTOCOL, 3, "a phone on 10.36 or 10.37 is turned away instead of misreading the new messages")

func test_effect():
	var d := NetCodec.decode(NetCodec.effect(NetCodec.Fx.PULSE, Vector3(2, 0, 3)))
	assert_eq(d.kind, NetCodec.Fx.PULSE); assert_eq(d.pos, Vector3(2, 0, 3))
	assert_eq(NetCodec.decode(NetCodec.Writer.new(NetCodec.T.EFFECT).u8(9).vec(Vector3.ZERO).bytes()), {}, "unknown effects are dropped")

func test_gear_drops():
	var pak: String = UpgradePaks.ALL.keys()[0]
	var d := NetCodec.decode(NetCodec.gear_drop(4, "pak", pak, Vector3(1, 0, 1)))
	assert_eq(d.gid, 4); assert_eq(d.kind, "pak"); assert_eq(d.id, pak)
	assert_false(NetCodec.decode(NetCodec.gear_drop(4, "gadget", "pulse", Vector3.ZERO)).is_empty())
	assert_eq(NetCodec.decode(NetCodec.gear_drop(4, "gadget", pak, Vector3.ZERO)), {}, "a pak id is not a gadget")
	assert_eq(NetCodec.decode(NetCodec.gear_drop(4, "chest", "pulse", Vector3.ZERO)), {})
	assert_eq(NetCodec.decode(NetCodec.gear_pickup(4, 1)).taker, 1)

func test_give_rewards():
	assert_true(NetCodec.valid_give("*refill"))
	assert_true(NetCodec.valid_give("*perk:ironhide"))
	assert_false(NetCodec.valid_give("*perk:flying"))
	assert_true(NetCodec.valid_give(Weapons.QUEST_WONDER))
	assert_eq(NetCodec.decode(NetCodec.give("*perk:lazarus")).weapon, "*perk:lazarus")

func test_world_carries_quest_and_pact():
	var wd := {"doors": [], "power": false, "cranks": 0, "annex": false, "crate_state": 0, "crate_result": "", "crate_move": false, "crate_spot": 0,
		"quest_found": ["core", "frame"], "quest_built": true, "quest_taken": false, "pact_step": 2, "pact_done": false}
	var d := NetCodec.decode(NetCodec.world(wd))
	assert_eq(d.quest_found, ["core", "frame"]); assert_true(d.quest_built); assert_false(d.quest_taken); assert_eq(d.pact_step, 2)
	wd.quest_found = ["rocket"]
	assert_eq(NetCodec.decode(NetCodec.world(wd)), {}, "unknown parts are dropped")
	wd.quest_found = []; wd.pact_step = 9
	assert_eq(NetCodec.decode(NetCodec.world(wd)), {}, "no Pact step past the last")
