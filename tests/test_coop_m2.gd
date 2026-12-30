extends GutTest
## v10.35: co-op stage M2, Wi-Fi play (docs/coop_scope.md). Message format, smoothing and the permission.
## (Named for the stage, not the version, so it does not clash with the touch-layout test_v10_35.gd in PR #69.)

func test_version_is_10_35():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.35.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=45"))

func test_only_internet_is_added():
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_true(cfg.contains("permissions/internet=true"), "the owner approved INTERNET on 2026-12-30")
	assert_true(cfg.contains("permissions/access_network_state=false"))
	assert_true(cfg.contains("permissions/access_wifi_state=false"))
	assert_false(cfg.contains("permissions/change_wifi_multicast_state=true"), "no discovery in M2")

func test_ipv4_checks():
	assert_true(NetCodec.valid_ipv4("192.168.1.20"))
	assert_true(NetCodec.valid_ipv4(" 10.0.0.5 "))
	for bad in ["", "192.168.1", "192.168.1.256", "a.b.c.d", "1.2.3.4.5", "-1.2.3.4", "1..2.3"]:
		assert_false(NetCodec.valid_ipv4(bad), bad)
	assert_eq(NetCodec.lan_ipv4(["127.0.0.1", "192.168.1.9", "fe80::1", "10.1.2.3", "172.20.0.4", "172.40.0.1", "8.8.8.8", "169.254.1.1", "192.168.1.9"]),
		["10.1.2.3", "172.20.0.4", "192.168.1.9"])

func test_angles_round_trip():
	for a in [0.0, 1.0, -2.5, PI - 0.001, 7.0]:
		assert_almost_eq(angle_difference(NetCodec.i16_to_angle(NetCodec.angle_to_i16(a)), a), 0.0, 0.001)

func test_hello_and_start():
	var h := NetCodec.decode(NetCodec.hello("10.35.0", "rook"))
	assert_eq(h.type, NetCodec.T.HELLO); assert_eq(h.protocol, NetCodec.PROTOCOL); assert_eq(h.version, "10.35.0"); assert_eq(h.char, "rook")
	var s := NetCodec.decode(NetCodec.start(123456, 1, [{"id": 0, "char": "rook"}, {"id": 1, "char": "medic"}]))
	assert_eq(s.seed, 123456); assert_eq(s.your_id, 1); assert_eq(s.players.size(), 2); assert_eq(s.players[1].char, "medic")

func test_move_hit_kill_spawn():
	var m := NetCodec.decode(NetCodec.move(7, 3.5, Vector3(1, 2, 3), 0.5, -0.2, NetCodec.P_USE))
	assert_eq(m.seq, 7); assert_almost_eq(m.t, 3.5, 0.0001); assert_eq(m.pos, Vector3(1, 2, 3)); assert_eq(m.flags, NetCodec.P_USE)
	var h := NetCodec.decode(NetCodec.hit(42, 999999, "head", NetCodec.H_HEAD, Vector3(100, 0, 0)))
	assert_eq(h.nid, 42); assert_eq(h.dmg, NetCodec.MAX_DAMAGE, "damage is clamped"); assert_eq(h.part, "head")
	assert_almost_eq(h.force.length(), NetCodec.MAX_FORCE, 0.01, "force is clamped")
	var k := NetCodec.decode(NetCodec.kill(42, NetCodec.H_EXPLOSIVE, 1, 300, Vector3(0, 3, 0)))
	assert_eq(k.killer, 1); assert_eq(k.flags, NetCodec.H_EXPLOSIVE)
	var sp := NetCodec.decode(NetCodec.spawn(5, "walker", "nurse", "w_west", 3, 77, Vector3(4, 0, -2)))
	assert_eq(sp.ztype, "walker"); assert_eq(sp.archetype, "nurse"); assert_eq(sp.window, "w_west"); assert_eq(sp.look_seed, 77)

func _snap() -> Dictionary:
	return {"tick": 9, "t": 12.25, "round": 4, "flags": NetCodec.S_INTERMISSION,
		"you": {"points": 1500, "health": 87.0, "max_health": 100.0, "bleed": 12.3},
		"players": [{"id": 0, "pos": Vector3(0, 0.1, 3), "yaw": 1.0, "pitch": 0.1, "flags": NetCodec.P_DOWNED, "hp01": 0.5}],
		"zombies": [{"nid": 3, "pos": Vector3(5, 0, 5), "yaw": -1.0, "state": Zombie.State.CHASE, "flags": NetCodec.Z_CRAWLER, "hp01": 1.0}],
		"planks": [6, 0, 3]}

func test_snapshot_round_trip_and_size():
	var raw := NetCodec.snap(_snap())
	var d := NetCodec.decode(raw)
	assert_eq(d.round, 4); assert_eq(d.you.points, 1500); assert_almost_eq(d.you.bleed, 12.3, 0.05)
	assert_eq(d.players[0].flags, NetCodec.P_DOWNED); assert_almost_eq(d.players[0].hp01, 0.5, 0.01)
	assert_eq(d.zombies[0].nid, 3); assert_eq(d.zombies[0].state, Zombie.State.CHASE); assert_eq(d.planks, [6, 0, 3])
	# docs/coop_scope.md section 4: about 19 B a zombie and a player
	var s := _snap()
	for i in 23: s.zombies.append(s.zombies[0].duplicate())
	var full := NetCodec.snap(s)
	assert_lt(full.size(), 520, "24 zombies fit the budget (%d B)" % full.size())

func test_malformed_packets_are_dropped():
	var raw := NetCodec.snap(_snap())
	assert_eq(NetCodec.decode(raw.slice(0, raw.size() - 1)), {}, "cut short")
	var longer := raw.duplicate(); longer.append(0)
	assert_eq(NetCodec.decode(longer), {}, "trailing bytes")
	assert_eq(NetCodec.decode(PackedByteArray([99, 1, 2])), {}, "unknown type")
	assert_eq(NetCodec.decode(PackedByteArray()), {})
	assert_eq(NetCodec.decode(NetCodec.move(1, 0.0, Vector3(9999, 0, 0), 0.0, 0.0, 0)), {}, "off the map")
	assert_eq(NetCodec.decode(NetCodec.spawn(1, "dragon", "", "w", 1, 1, Vector3.ZERO)), {}, "unknown zombie type")
	var nan_move := NetCodec.move(1, 0.0, Vector3.ZERO, 0.0, 0.0, 0)
	nan_move.encode_float(9, NAN)
	assert_eq(NetCodec.decode(nan_move), {}, "not a number")

func test_interp_blends_and_holds():
	var it := NetInterp.new()
	assert_eq(it.sample(1.0), {})
	it.push(1.0, Vector3(0, 0, 0), 0.0)
	it.push(2.0, Vector3(10, 0, 0), 1.0)
	assert_eq(it.sample(0.5).pos, Vector3(0, 0, 0), "before the first: hold it")
	assert_almost_eq(it.sample(1.5).pos.x, 5.0, 0.001)
	assert_almost_eq(it.sample(1.5).yaw, 0.5, 0.001)
	assert_almost_eq(it.sample(2.1).pos.x, 11.0, 0.001, "short extrapolation")
	assert_almost_eq(it.sample(5.0).pos.x, 10.0 + 10.0 * NetInterp.MAX_EXTRAPOLATE, 0.001, "then it holds")
	it.push(1.5, Vector3(99, 0, 0), 0.0)
	assert_almost_eq(it.sample(1.5).pos.x, 5.0, 0.001, "late packets are dropped")

func test_clock_follows_the_host():
	var c := NetInterp.Clock.new()
	c.advance(1.0); assert_eq(c.t, 0.0, "nothing before the first sample")
	c.on_sample(10.0); assert_eq(c.t, 10.0)
	c.advance(0.05); c.on_sample(10.1)
	assert_true(c.t > 10.05 and c.t < 10.1, "small drift is eased")
	c.on_sample(20.0); assert_eq(c.t, 20.0, "a big jump snaps")
	assert_almost_eq(c.render_time(), 20.0 - NetInterp.DELAY, 0.0001)

func test_session_starts_idle():
	var n := NetSession.new()
	assert_false(n.active()); assert_false(n.is_host()); assert_false(n.is_client())
	assert_eq(n.join("not an address", "rook"), ERR_INVALID_PARAMETER)
	assert_false(n.active())
	n.free()
