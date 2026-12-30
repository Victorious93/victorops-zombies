class_name NetCodec
extends RefCounted
## v10.34 co-op stage M2 (docs/coop_scope.md): the Wi-Fi message format. Pure: bytes in, dictionaries out.
## Every decoder checks lengths and value ranges and returns {} for anything malformed, so a bad or hostile
## packet is dropped instead of reaching the game. The host is the authority; see docs/coop_scope.md section 3.

const PORT := 27741            ## UDP port the host listens on while hosting (closed again when it stops)
const PROTOCOL := 4            ## bumped whenever a message layout changes (2: v10.36 stage M3, 3: v10.38, 4: v10.39 rejoin)
const MAX_NAME := 48           ## longest string field in bytes
const MAX_ZOMBIES := 64        ## zombies per snapshot (more alive than this: the nearest to the receiver)
const MAX_PLANK_WINDOWS := 32
const SNAP_HZ := 15.0          ## host -> each client, unreliable
const MOVE_HZ := 20.0          ## client -> host, unreliable
const MAX_FORCE := 20.0        ## hit impulse clamp (metres per second)
const MAX_DAMAGE := 60000      ## one hit's damage clamp
const WORLD := 400.0           ## |x| and |z| bound for any position; y must be within -40..80
const NO_PLAYER := 255

enum T { HELLO = 1, WELCOME, REJECT, START, MOVE, HIT, SNAP, SPAWN, KILL, LEFT, END, USE, SPEND, INV, WORLD, GIVE, DROP, PICKUP, EFFECT, GEAR_DROP, GEAR_PICKUP }
enum Fx { PULSE, FORTIFY, AEGIS }   ## EFFECT kinds: a joining phone's gadget or ability the host must run
const MAX_LIST := 16           ## longest id list (open doors, perks)
enum End { GAME_OVER, HOST_LEFT, SIM_DONE }

## Player flags (snapshot and move).
const P_DOWNED := 1
const P_SPECTATING := 2
const P_CROUCHED := 4
const P_USE := 8
const P_FIRING := 16
## Zombie flags.
const Z_CRAWLER := 1
const Z_ATTACK := 2
## Snapshot header flags.
const S_INTERMISSION := 1
const S_OVER := 2
## Hit flags.
const H_HEAD := 1
const H_KNIFE := 2
const H_EXPLOSIVE := 4

# ------------------------------------------------------------------------------------------- helpers
static func sane_pos(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z) and absf(v.x) <= WORLD and absf(v.z) <= WORLD and v.y >= -40.0 and v.y <= 80.0

static func angle_to_i16(a: float) -> int:
	if not is_finite(a): return 0
	return clampi(int(round(wrapf(a, -PI, PI) / PI * 32767.0)), -32767, 32767)

static func i16_to_angle(v: int) -> float:
	return float(clampi(v, -32767, 32767)) / 32767.0 * PI

static func unit_to_u8(f: float) -> int:
	return clampi(int(round(clampf(f, 0.0, 1.0) * 255.0)), 0, 255)

## A dotted IPv4 address with four parts in 0..255 (what the Join box accepts).
static func valid_ipv4(s: String) -> bool:
	var parts := s.strip_edges().split(".")
	if parts.size() != 4: return false
	for p in parts:
		if p.is_empty() or p.length() > 3 or not p.is_valid_int(): return false
		var n := int(p)
		if n < 0 or n > 255: return false
	return true

## This phone's addresses that a friend on the same Wi-Fi can reach: private IPv4 only (10/8, 172.16/12,
## 192.168/16), sorted, no loopback, no link-local, no IPv6.
static func lan_ipv4(addresses: Array) -> Array:
	var out: Array = []
	for a in addresses:
		var s := str(a)
		if not valid_ipv4(s): continue
		var p := s.split(".")
		var a0 := int(p[0]); var a1 := int(p[1])
		var private := a0 == 10 or (a0 == 172 and a1 >= 16 and a1 <= 31) or (a0 == 192 and a1 == 168)
		if private and not out.has(s): out.append(s)
	out.sort()
	return out

class Writer:
	var b := StreamPeerBuffer.new()
	func _init(t: int) -> void: b.big_endian = false; b.put_u8(t)
	func u8(v: int) -> Writer: b.put_u8(clampi(v, 0, 255)); return self
	func u16(v: int) -> Writer: b.put_u16(clampi(v, 0, 65535)); return self
	func i16(v: int) -> Writer: b.put_16(clampi(v, -32768, 32767)); return self
	func u32(v: int) -> Writer: b.put_u32(clampi(v, 0, 4294967295)); return self
	func i32(v: int) -> Writer: b.put_32(clampi(v, -2147483648, 2147483647)); return self
	func f32(v: float) -> Writer: b.put_float(v if is_finite(v) else 0.0); return self
	func vec(v: Vector3) -> Writer: f32(v.x); f32(v.y); f32(v.z); return self
	func text(s: String) -> Writer:
		var raw := s.to_utf8_buffer()
		if raw.size() > NetCodec.MAX_NAME: raw = raw.slice(0, NetCodec.MAX_NAME)
		b.put_u8(raw.size()); b.put_data(raw); return self
	func bytes() -> PackedByteArray: return b.data_array

class Reader:
	var b := StreamPeerBuffer.new()
	var ok := true
	func _init(data: PackedByteArray) -> void: b.big_endian = false; b.data_array = data
	func _need(n: int) -> bool:
		if not ok or b.get_available_bytes() < n: ok = false
		return ok
	func u8() -> int: return b.get_u8() if _need(1) else 0
	func u16() -> int: return b.get_u16() if _need(2) else 0
	func i16() -> int: return b.get_16() if _need(2) else 0
	func u32() -> int: return b.get_u32() if _need(4) else 0
	func i32() -> int: return b.get_32() if _need(4) else 0
	func f32() -> float:
		var v := b.get_float() if _need(4) else 0.0
		if not is_finite(v): ok = false; return 0.0
		return v
	func vec() -> Vector3: return Vector3(f32(), f32(), f32())
	func text() -> String:
		var n := u8()
		if n > NetCodec.MAX_NAME or not _need(n): ok = false; return ""
		if n == 0: return ""
		var r := b.get_data(n)
		if r[0] != OK: ok = false; return ""
		return (r[1] as PackedByteArray).get_string_from_utf8()
	func done() -> bool: return ok and b.get_available_bytes() == 0

static func type_of(data: PackedByteArray) -> int:
	return data[0] if data.size() > 0 else 0

# -------------------------------------------------------------------------------------------- encoders
## token: 0 to join a lobby; the WELCOME token to come back to a match after the connection dropped (v10.39).
static func hello(version: String, char_id: String, token := 0) -> PackedByteArray:
	return Writer.new(T.HELLO).u16(PROTOCOL).text(version).text(char_id).u32(token).bytes()

static func welcome(your_id: int, token := 0) -> PackedByteArray:
	return Writer.new(T.WELCOME).u8(your_id).u32(token).bytes()

static func reject(reason: String) -> PackedByteArray:
	return Writer.new(T.REJECT).text(reason).bytes()

## players: [{id, char}]
static func start(seed_v: int, your_id: int, players: Array) -> PackedByteArray:
	var w := Writer.new(T.START).u32(seed_v).u8(your_id).u8(players.size())
	for p in players: w.u8(p.id).text(p.char)
	return w.bytes()

static func move(seq: int, t: float, pos: Vector3, yaw: float, pitch: float, flags: int) -> PackedByteArray:
	return Writer.new(T.MOVE).u32(seq).f32(t).vec(pos).i16(angle_to_i16(yaw)).i16(angle_to_i16(pitch)).u8(flags).bytes()

static func hit(nid: int, dmg: int, part: String, flags: int, force: Vector3) -> PackedByteArray:
	var pi := 1 if part == "head" else (2 if part == "legs" else 0)
	return Writer.new(T.HIT).u16(nid).u16(mini(dmg, MAX_DAMAGE)).u8(pi).u8(flags).vec(force.limit_length(MAX_FORCE)).bytes()

## s: {tick, t, round, flags, you:{points, health, max_health, bleed}, players:[{id,pos,yaw,pitch,flags,hp01}],
##     zombies:[{nid,pos,yaw,state,flags,hp01}], planks: Array[int]}
static func snap(s: Dictionary) -> PackedByteArray:
	var w := Writer.new(T.SNAP).u32(s.tick).f32(s.t).u16(s.round).u8(s.flags)
	var you: Dictionary = s.you
	w.i32(you.points).u16(int(round(you.health))).u16(int(round(you.max_health))).u16(int(round(float(you.bleed) * 10.0)))
	w.u32(int(you.get("spend_ack", 0))).u16(int(round(float(you.get("armor", 0.0)))))
	var ps: Array = s.players
	w.u8(mini(ps.size(), Coop.MAX_PLAYERS))
	for i in mini(ps.size(), Coop.MAX_PLAYERS):
		var p: Dictionary = ps[i]
		w.u8(p.id).vec(p.pos).i16(angle_to_i16(p.yaw)).i16(angle_to_i16(p.pitch)).u8(p.flags).u8(unit_to_u8(p.hp01))
	var zs: Array = s.zombies
	w.u8(mini(zs.size(), MAX_ZOMBIES))
	for i in mini(zs.size(), MAX_ZOMBIES):
		var z: Dictionary = zs[i]
		w.u16(z.nid).vec(z.pos).i16(angle_to_i16(z.yaw)).u8(z.state).u8(z.flags).u8(unit_to_u8(z.hp01))
	var pl: Array = s.planks
	w.u8(mini(pl.size(), MAX_PLANK_WINDOWS))
	for i in mini(pl.size(), MAX_PLANK_WINDOWS): w.u8(pl[i])
	return w.bytes()

static func spawn(nid: int, ztype: String, archetype: String, window_id: String, round_n: int, look_seed: int, pos: Vector3) -> PackedByteArray:
	return Writer.new(T.SPAWN).u16(nid).text(ztype).text(archetype).text(window_id).u16(round_n).u32(look_seed).vec(pos).bytes()

static func kill(nid: int, flags: int, killer: int, dmg: int, force: Vector3) -> PackedByteArray:
	return Writer.new(T.KILL).u16(nid).u8(flags).u8(killer).u16(mini(dmg, MAX_DAMAGE)).vec(force.limit_length(MAX_FORCE)).bytes()

## v10.36 stage M3. Joining phone -> host: use a shared machine (door, generator, window, crate) by its index.
static func use(idx: int) -> PackedByteArray:
	return Writer.new(T.USE).u16(idx).bytes()

## Joining phone -> host: it spent points on its own gear (gun, ammo, perk, armour); seq lets the host ack it.
static func spend(seq: int, amount: int) -> PackedByteArray:
	return Writer.new(T.SPEND).u32(seq).u32(amount).bytes()

## Joining phone -> host: what it now owns that changes the host's rules for it (perks, armour).
static func inv(perks: Array, lazarus_buys: int, armor_tier: int, armor_value: float) -> PackedByteArray:
	var w := Writer.new(T.INV).u8(mini(perks.size(), MAX_LIST))
	for i in mini(perks.size(), MAX_LIST): w.text(perks[i])
	return w.u8(lazarus_buys).u8(armor_tier).u16(int(round(armor_value))).bytes()

## Host -> joining phone: the shared world (sent when it changes).
## world: {doors: Array[String], power: bool, cranks, annex: bool, crate_state, crate_result: String, crate_move: bool, crate_spot}
static func world(wd: Dictionary) -> PackedByteArray:
	var doors: Array = wd.doors
	var w := Writer.new(T.WORLD).u8(mini(doors.size(), MAX_LIST))
	for i in mini(doors.size(), MAX_LIST): w.text(doors[i])
	w.u8(1 if wd.power else 0).u8(wd.cranks).u8(1 if wd.annex else 0).u8(wd.crate_state).text(wd.crate_result).u8(1 if wd.crate_move else 0).u8(wd.crate_spot)
	var parts: Array = wd.get("quest_found", [])
	w.u8(mini(parts.size(), MAX_LIST))
	for i in mini(parts.size(), MAX_LIST): w.text(parts[i])
	return w.u8(1 if wd.get("quest_built", false) else 0).u8(1 if wd.get("quest_taken", false) else 0).u8(int(wd.get("pact_step", 0))).u8(1 if wd.get("pact_done", false) else 0).bytes()

## Joining phone -> host: a gadget or ability that has to act on the host's zombies, windows or players.
static func effect(kind: int, pos: Vector3) -> PackedByteArray:
	return Writer.new(T.EFFECT).u8(kind).vec(pos).bytes()

## Host -> joining phone: an Upgrade Pak or gadget case on the floor, and who took it (taker 255 = it timed out).
static func gear_drop(gid: int, kind: String, id: String, pos: Vector3) -> PackedByteArray:
	return Writer.new(T.GEAR_DROP).u16(gid).text(kind).text(id).vec(pos).bytes()

static func gear_pickup(gid: int, taker: int) -> PackedByteArray:
	return Writer.new(T.GEAR_PICKUP).u16(gid).u8(taker).bytes()

## A weapon id, or "*refill" (every gun refilled) or "*perk:<id>" (a perk granted), as GIVE carries them.
static func valid_give(g: String) -> bool:
	if g == "*refill": return true
	if g.begins_with("*perk:"): return Perks.ALL.has(g.trim_prefix("*perk:"))
	return Weapons.make(g) != null

## Host -> joining phone: a weapon for this player (the crate, the Workbench), or a Pact Stone reward.
static func give(weapon_id: String) -> PackedByteArray:
	return Writer.new(T.GIVE).text(weapon_id).bytes()

## Host -> joining phone: a power-up appeared on the floor, and later went (power "" = it timed out).
static func drop(did: int, power_id: String, pos: Vector3) -> PackedByteArray:
	return Writer.new(T.DROP).u16(did).text(power_id).vec(pos).bytes()

static func pickup(did: int, power_id: String) -> PackedByteArray:
	return Writer.new(T.PICKUP).u16(did).text(power_id).bytes()

static func left(id: int) -> PackedByteArray:
	return Writer.new(T.LEFT).u8(id).bytes()

static func end(reason: int) -> PackedByteArray:
	return Writer.new(T.END).u8(reason).bytes()

# -------------------------------------------------------------------------------------------- decoder
## Returns {} for anything malformed: wrong length, unknown type, a position off the map, a bad id.
static func decode(data: PackedByteArray) -> Dictionary:
	if data.is_empty() or data.size() > 8192: return {}
	var r := Reader.new(data)
	var t := r.u8()
	var d := {"type": t}
	match t:
		T.HELLO:
			d.protocol = r.u16(); d.version = r.text(); d.char = r.text()
			d.token = r.u32() if r.ok and r.b.get_available_bytes() >= 4 else 0   # an older phone sends none: still told to update
		T.WELCOME:
			d.your_id = r.u8(); d.token = r.u32()
			if d.your_id >= Coop.MAX_PLAYERS: return {}
		T.REJECT:
			d.reason = r.text()
		T.START:
			d.seed = r.u32(); d.your_id = r.u8()
			var n := r.u8()
			if n < 1 or n > Coop.MAX_PLAYERS or d.your_id >= Coop.MAX_PLAYERS: return {}
			d.players = []
			for i in n:
				var id := r.u8(); var c := r.text()
				if id >= Coop.MAX_PLAYERS: return {}
				d.players.append({"id": id, "char": c})
		T.MOVE:
			d.seq = r.u32(); d.t = r.f32(); d.pos = r.vec(); d.yaw = i16_to_angle(r.i16()); d.pitch = i16_to_angle(r.i16()); d.flags = r.u8()
			if r.ok and not sane_pos(d.pos): return {}
		T.HIT:
			d.nid = r.u16(); d.dmg = r.u16(); var pi := r.u8(); d.flags = r.u8(); d.force = r.vec()
			if pi > 2 or d.dmg > MAX_DAMAGE: return {}
			d.part = ["body", "head", "legs"][pi]
			if r.ok and d.force.length() > MAX_FORCE + 0.01: return {}
		T.SNAP:
			d.tick = r.u32(); d.t = r.f32(); d.round = r.u16(); d.flags = r.u8()
			d.you = {"points": r.i32(), "health": float(r.u16()), "max_health": float(r.u16()), "bleed": float(r.u16()) / 10.0, "spend_ack": r.u32(), "armor": float(r.u16())}
			var np := r.u8()
			if np > Coop.MAX_PLAYERS: return {}
			d.players = []
			for i in np:
				var p := {"id": r.u8(), "pos": r.vec(), "yaw": i16_to_angle(r.i16()), "pitch": i16_to_angle(r.i16()), "flags": r.u8(), "hp01": float(r.u8()) / 255.0}
				if not r.ok: return {}
				if p.id >= Coop.MAX_PLAYERS or not sane_pos(p.pos): return {}
				d.players.append(p)
			var nz := r.u8()
			if nz > MAX_ZOMBIES: return {}
			d.zombies = []
			for i in nz:
				var z := {"nid": r.u16(), "pos": r.vec(), "yaw": i16_to_angle(r.i16()), "state": r.u8(), "flags": r.u8(), "hp01": float(r.u8()) / 255.0}
				if not r.ok: return {}
				if not sane_pos(z.pos) or z.state > 5: return {}
				d.zombies.append(z)
			var nw := r.u8()
			if nw > MAX_PLANK_WINDOWS: return {}
			d.planks = []
			for i in nw: d.planks.append(r.u8())
		T.SPAWN:
			d.nid = r.u16(); d.ztype = r.text(); d.archetype = r.text(); d.window = r.text(); d.round = r.u16(); d.look_seed = r.u32(); d.pos = r.vec()
			if r.ok and (not ZombieTypes.ALL.has(d.ztype) or not sane_pos(d.pos)): return {}
		T.KILL:
			d.nid = r.u16(); d.flags = r.u8(); d.killer = r.u8(); d.dmg = r.u16(); d.force = r.vec()
			if r.ok and d.force.length() > MAX_FORCE + 0.01: return {}
		T.USE:
			d.idx = r.u16()
		T.SPEND:
			d.seq = r.u32(); d.amount = r.u32()
			if d.amount > 1000000: return {}
		T.INV:
			var n := r.u8()
			if n > MAX_LIST: return {}
			d.perks = []
			for i in n:
				var pk := r.text()
				if r.ok and not Perks.ALL.has(pk): return {}
				d.perks.append(pk)
			d.lazarus_buys = r.u8(); d.armor_tier = r.u8(); d.armor_value = float(r.u16())
			if r.ok and d.armor_tier > ArmorState.TIERS.size(): return {}
		T.WORLD:
			var n := r.u8()
			if n > MAX_LIST: return {}
			d.doors = []
			for i in n:
				var dr := r.text()
				if r.ok and not Facility.DOORS.has(dr): return {}
				d.doors.append(dr)
			d.power = r.u8() != 0; d.cranks = r.u8(); d.annex = r.u8() != 0
			d.crate_state = r.u8(); d.crate_result = r.text(); d.crate_move = r.u8() != 0; d.crate_spot = r.u8()
			if r.ok and (d.crate_state > 2 or (d.crate_result != "" and Weapons.make(d.crate_result) == null)): return {}
			var np := r.u8()
			if np > MAX_LIST: return {}
			d.quest_found = []
			for i in np:
				var pt := r.text()
				if r.ok and not WonderQuest.PARTS.has(pt): return {}
				d.quest_found.append(pt)
			d.quest_built = r.u8() != 0; d.quest_taken = r.u8() != 0; d.pact_step = r.u8(); d.pact_done = r.u8() != 0
			if r.ok and d.pact_step > PactStone.STEPS.size(): return {}
		T.DROP:
			d.did = r.u16(); d.power = r.text(); d.pos = r.vec()
			if r.ok and (not PowerUps.ALL.has(d.power) or not sane_pos(d.pos)): return {}
		T.PICKUP:
			d.did = r.u16(); d.power = r.text()
			if r.ok and d.power != "" and not PowerUps.ALL.has(d.power): return {}
		T.GIVE:
			d.weapon = r.text()
			if r.ok and not valid_give(d.weapon): return {}
		T.EFFECT:
			d.kind = r.u8(); d.pos = r.vec()
			if r.ok and (d.kind > Fx.AEGIS or not sane_pos(d.pos)): return {}
		T.GEAR_DROP:
			d.gid = r.u16(); d.kind = r.text(); d.id = r.text(); d.pos = r.vec()
			if r.ok:
				var known: bool = (d.kind == "pak" and UpgradePaks.ALL.has(d.id)) or (d.kind == "gadget" and Backpack.GADGETS.has(d.id))
				if not known or not sane_pos(d.pos): return {}
		T.GEAR_PICKUP:
			d.gid = r.u16(); d.taker = r.u8()
		T.LEFT:
			d.id = r.u8()
			if d.id >= Coop.MAX_PLAYERS: return {}
		T.END:
			d.reason = r.u8()
			if d.reason > End.SIM_DONE: return {}
		_:
			return {}
	if not r.done(): return {}
	return d
