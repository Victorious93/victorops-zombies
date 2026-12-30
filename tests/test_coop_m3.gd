extends GutTest
## v10.36: co-op stage M3 (docs/coop_scope.md): buying, doors, the crate and power-ups from the joining phone.

func test_version_is_10_36():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.37.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=47"))
	assert_eq(NetCodec.PROTOCOL, 2, "a phone on 10.35 is turned away instead of misreading the new messages")

func test_use_spend_give():
	var u := NetCodec.decode(NetCodec.use(37))
	assert_eq(u.type, NetCodec.T.USE); assert_eq(u.idx, 37)
	var sp := NetCodec.decode(NetCodec.spend(5, 1200))
	assert_eq(sp.seq, 5); assert_eq(sp.amount, 1200)
	assert_eq(NetCodec.decode(NetCodec.Writer.new(NetCodec.T.SPEND).u32(1).u32(5000000).bytes()), {}, "absurd amounts are dropped")
	assert_eq(NetCodec.decode(NetCodec.give("rifle")).weapon, "rifle")
	assert_eq(NetCodec.decode(NetCodec.give("not_a_gun")), {}, "unknown weapons are dropped")

func test_inv():
	var d := NetCodec.decode(NetCodec.inv(["ironhide", "lazarus"], 1, 2, 287.6))
	assert_eq(d.perks, ["ironhide", "lazarus"]); assert_eq(d.lazarus_buys, 1); assert_eq(d.armor_tier, 2); assert_eq(d.armor_value, 288.0)
	assert_eq(NetCodec.decode(NetCodec.inv(["flying"], 0, 0, 0.0)), {}, "unknown perks are dropped")
	assert_eq(NetCodec.decode(NetCodec.inv([], 0, ArmorState.TIERS.size() + 1, 0.0)), {}, "no armour tier past the last")
	assert_false(NetCodec.decode(NetCodec.inv([], 0, ArmorState.TIERS.size(), 400.0)).is_empty(), "the last tier is fine")

func test_world():
	var door: String = Facility.DOORS.keys()[0]
	var wd := {"doors": [door], "power": true, "cranks": 4, "annex": false, "crate_state": CrateNode.State.ROLLING,
		"crate_result": "lmg", "crate_move": true, "crate_spot": 2}
	var d := NetCodec.decode(NetCodec.world(wd))
	assert_eq(d.doors, [door]); assert_true(d.power); assert_eq(d.cranks, 4); assert_false(d.annex)
	assert_eq(d.crate_state, CrateNode.State.ROLLING); assert_eq(d.crate_result, "lmg"); assert_true(d.crate_move); assert_eq(d.crate_spot, 2)
	wd.doors = ["not_a_door"]
	assert_eq(NetCodec.decode(NetCodec.world(wd)), {}, "unknown doors are dropped")

func test_drops():
	var d := NetCodec.decode(NetCodec.drop(9, "restock", Vector3(1, 0, 2)))
	assert_eq(d.did, 9); assert_eq(d.power, "restock"); assert_eq(d.pos, Vector3(1, 0, 2))
	assert_eq(NetCodec.decode(NetCodec.pickup(9, "")).power, "", "timed out")
	assert_eq(NetCodec.decode(NetCodec.pickup(9, "doublepay")).power, "doublepay")
	assert_eq(NetCodec.decode(NetCodec.drop(9, "free_money", Vector3.ZERO)), {})

func test_snapshot_carries_spend_ack_and_armor():
	var s := {"tick": 1, "t": 0.5, "round": 1, "flags": 0,
		"you": {"points": 500, "health": 100.0, "max_health": 100.0, "bleed": 0.0, "spend_ack": 7, "armor": 150.0},
		"players": [], "zombies": [], "planks": []}
	var d := NetCodec.decode(NetCodec.snap(s))
	assert_eq(d.you.spend_ack, 7); assert_eq(d.you.armor, 150.0)

func test_pending_spend_until_the_host_acks():
	var n := NetSession.new()
	n.started = true; n.role = NetSession.Role.CLIENT   # no peer: sends are dropped, the bookkeeping still runs
	n.send_spend(1000); n.send_spend(250)
	assert_eq(n.unacked_spend(0), 1250, "nothing acked yet: both stay off the points shown")
	assert_eq(n.unacked_spend(1), 250, "the first is in the host's total now")
	assert_eq(n.unacked_spend(2), 0)
	n.free()
