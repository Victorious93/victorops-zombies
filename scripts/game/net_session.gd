class_name NetSession
extends Node
## v10.34 co-op stage M2 (docs/coop_scope.md): play on two phones over the same Wi-Fi.
## One phone hosts (it runs the real game and is the authority for zombies, rounds, damage and points);
## the other joins by typing the host's address. ENet over UDP, port NetCodec.PORT, open only while hosting.
## Lobby and in-game traffic both live here; the messages are in NetCodec.
## Stage M2 covers: lobby, join and leave, player and zombie snapshots, matching zombie looks, hits from the
## joining phone, downs, revives and bleed-outs as the host decides them, and game over. Shops, doors, the crate,
## perks and power-ups on the joining phone are stage M3.

signal lobby_changed
signal start_match
signal closed(reason: String)

enum Role { NONE, HOST, CLIENT }

const MAX_CLIENTS := 1          ## stage M2: two players (owner's pick); the format already carries up to 4
const CONNECT_TIMEOUT := 10.0   ## seconds a join may take before it gives up
const STALE_ZOMBIE := 1.5       ## seconds a puppet may go unseen before it is removed
## v10.39 reconnect (docs/coop_scope.md, M4): a dropped phone's player waits on the host this long (real
## seconds) for it to come back with its token; the joining phone keeps trying for a little less.
const REJOIN_WINDOW := 90.0
const CLIENT_REJOIN := 75.0
const RETRY_EVERY := 2.0
const PEER_TIMEOUT_MS := 8000   ## ENet gives up on a silent phone after at most this (its default is 30 s)

var role := Role.NONE
var peer: ENetMultiplayerPeer
var my_id := 0
var char_id := Characters.DEFAULT
var version := ""
var game = null                ## the Game while a match runs
var lobby: Array = []          ## [{id, char, peer}] everyone in the match, the host first
var match_seed := 0
var started := false
var status := ""
var _peer_ids := {}            ## host: ENet peer id -> player id
var _welcomed := false
var _connect_t := 0.0
var _closing := false

# in-game state
var game_time := 0.0           ## seconds of game time since the match started
var clock := NetInterp.Clock.new()   ## joining phone: the host's clock
var zmap := {}                 ## network id -> Zombie
var _next_nid := 1
var _snap_acc := 0.0
var _move_acc := 0.0
var _tick := 0
var _move_seq := 0
var _last_tick := -1
var _last_move := {}           ## host: player id -> last move seq
var end_reason := -1           ## joining phone: why the host ended the match (NetCodec.End), -1 while it runs

# numbers for the sim report and the bandwidth check (docs/coop_scope.md section 4)
var stats := {"payload_out": 0, "payload_in": 0, "wire_out": 0, "wire_in": 0, "snaps": 0, "moves": 0,
	"hits_sent": 0, "hits_applied": 0, "hits_dropped": 0, "spawns": 0, "kills": 0, "bad": 0, "max_snap": 0,
	"uses_sent": 0, "uses_applied": 0, "uses_dropped": 0, "spends": 0, "spent": 0, "worlds": 0, "gives": 0}

# v10.36 co-op M3
var _spend_seq := 0
var _pending_spend: Array = []   ## joining phone: [[seq, amount]] the host has not acked yet
var _spend_ack := {}             ## host: player id -> last spend seq applied
var _inv_sig := ""
var _world_sig := ""
# v10.39 reconnect
var token := 0                  ## joining phone: what the host gave us to come back with
var reconnecting := false
var _address := ""
var _rejoin_left := 0.0
var _retry_t := 0.0
var _say_t := 0.0
var _tokens := {}               ## host: player id -> token
var away := {}                  ## host: player id -> real seconds left to come back
var _blackout := 0.0            ## CI: real seconds this phone pretends its Wi-Fi is gone

var _look_log := OS.has_environment("VOZ_NET_LOOKS")   ## CI: both phones print each zombie's look to compare

## What a zombie looks and sounds like; both phones must build the same one from the host's SPAWN.
static func look_signature(z) -> String:
	return "%s|%s|%s|%d|%s|%d|%.3f|%s|%s" % [z.ztype, z.variant, z.archetype, z.skin, z.outfit, z.voice, z.voice_pitch, str(z.pre_maimed), str(z.drop_in)]

func is_host() -> bool: return role == Role.HOST
func is_client() -> bool: return role == Role.CLIENT
func active() -> bool: return role != Role.NONE

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	version = str(ProjectSettings.get_setting("application/config/version", ""))

# ------------------------------------------------------------------------------------------ lobby
func host(p_char: String) -> int:
	close()
	char_id = p_char
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(NetCodec.PORT, MAX_CLIENTS + 1)   # +1: a phone coming back before ENet drops its old link
	if err != OK:
		peer = null; status = "Could not open the game on this phone (error %d)" % err
		return err
	peer.peer_connected.connect(_on_peer_connected)
	peer.peer_disconnected.connect(_on_peer_disconnected)
	role = Role.HOST; my_id = 0; started = false; _tokens = {}; away = {}
	lobby = [{"id": 0, "char": char_id, "peer": 0}]
	status = "Waiting for a friend to join"
	lobby_changed.emit()
	return OK

func join(address: String, p_char: String) -> int:
	close()
	if not NetCodec.valid_ipv4(address):
		status = "That address doesn't look right: four numbers like 192.168.1.20"
		return ERR_INVALID_PARAMETER
	char_id = p_char
	_address = address.strip_edges(); token = 0; reconnecting = false
	var err := _open_client()
	if err != OK:
		status = "Could not start joining (error %d)" % err
		return err
	role = Role.CLIENT; started = false; _welcomed = false; _connect_t = 0.0
	status = "Connecting to %s" % address.strip_edges()
	lobby_changed.emit()
	return OK

func _open_client() -> int:
	if peer: peer.close()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(_address, NetCodec.PORT)
	if err != OK:
		peer = null; return err
	peer.peer_connected.connect(_on_peer_connected)
	peer.peer_disconnected.connect(_on_peer_disconnected)
	return OK

## Host: everyone in the lobby goes into the match with one shared seed.
func begin() -> void:
	if not is_host() or started: return
	match_seed = randi()
	peer.refuse_new_connections = true
	var plist: Array = []
	for e in lobby: plist.append({"id": e.id, "char": e.char})
	for e in lobby:
		if e.id != 0: _send(e.peer, NetCodec.start(match_seed, e.id, plist), true)
	started = true
	start_match.emit()

func close(reason := "") -> void:
	if peer == null:
		role = Role.NONE; return
	if not _closing:
		_closing = true
		if is_host(): _broadcast(NetCodec.end(NetCodec.End.HOST_LEFT), true)
		if peer.host: peer.host.flush()
	peer.close()
	peer = null; role = Role.NONE; started = false; game = null
	lobby = []; _peer_ids = {}; zmap = {}; away = {}; _tokens = {}; reconnecting = false; token = 0
	_closing = false
	if reason != "": closed.emit(reason)

func _on_peer_connected(pid: int) -> void:
	var link = peer.get_peer(pid)
	if link: link.set_timeout(32, 3000, PEER_TIMEOUT_MS)
	if is_client() and pid == 1:
		_send(1, NetCodec.hello(version, char_id, token if reconnecting else 0), true, true)
		if not reconnecting:
			status = "Connected. Checking versions..."
			lobby_changed.emit()

func _on_peer_disconnected(pid: int) -> void:
	if is_client():
		if pid != 1: return
		if reconnecting:   # this try failed; _process tries again
			_welcomed = false; return
		# deferred: this runs inside peer.poll(), and dropping the peer there frees it under the engine's feet
		if started and token != 0 and end_reason < 0 and game and is_instance_valid(game) and not game.over:
			_start_reconnect.call_deferred(); return
		close.call_deferred("The host left the game" if started else "Lost the connection to the host")
		return
	if not _peer_ids.has(pid): return
	var id: int = _peer_ids[pid]
	_peer_ids.erase(pid)
	if started and game and is_instance_valid(game) and not game.over:
		away[id] = REJOIN_WINDOW   # v10.39: keep their player for a while in case the phone comes back
		stats.aways = int(stats.get("aways", 0)) + 1
		for e in lobby:
			if e.id == id: e.peer = -1
		peer.refuse_new_connections = false
		game.net_player_away(id)
		lobby_changed.emit()
		return
	for e in lobby.duplicate():
		if e.id == id: lobby.erase(e)
	if started and game: game.net_player_left(id)
	if started: _broadcast(NetCodec.left(id), true)
	status = "Your friend left" if not started else status
	lobby_changed.emit()

# -------------------------------------------------------------------------------------------- loop
func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.001)
	if reconnecting: _reconnect_tick(real)
	if is_host() and not away.is_empty(): _away_tick(real)
	if _blackout > 0.0:
		_blackout -= real
		if started and game and is_instance_valid(game) and not game.over:
			game_time += dt; clock.advance(dt)
		return
	if peer == null:
		if reconnecting and started and game and is_instance_valid(game) and not game.over:
			game_time += dt; clock.advance(dt); _drop_stale()
		return
	peer.poll()
	if peer == null: return
	while peer != null and peer.get_available_packet_count() > 0:
		var from := peer.get_packet_peer()
		var data := peer.get_packet()
		stats.payload_in += data.size()
		_handle(from, data)
	if peer == null: return
	if peer.host:
		stats.wire_out += peer.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA)
		stats.wire_in += peer.host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
	if is_client() and not _welcomed and not reconnecting:
		_connect_t += dt
		if _connect_t > CONNECT_TIMEOUT or peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
			close("Couldn't reach the host. Check that both phones are on the same Wi-Fi and the address is right.")
			return
	if started and game and is_instance_valid(game) and not game.over:
		game_time += dt
		if is_host():
			_snap_acc += dt
			if _snap_acc >= 1.0 / NetCodec.SNAP_HZ:
				_snap_acc = fmod(_snap_acc, 1.0 / NetCodec.SNAP_HZ); _send_snaps()
		else:
			clock.advance(dt)
			_move_acc += dt
			if _move_acc >= 1.0 / NetCodec.MOVE_HZ:
				_move_acc = fmod(_move_acc, 1.0 / NetCodec.MOVE_HZ); _send_move()
			_drop_stale()

func _send(pid: int, data: PackedByteArray, reliable: bool, before_welcome := false) -> void:
	if peer == null: return
	if is_client() and not _welcomed and not before_welcome: return   # not linked (yet, or again)
	peer.set_target_peer(pid)
	peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	peer.put_packet(data)
	stats.payload_out += data.size()

func _broadcast(data: PackedByteArray, reliable: bool) -> void:
	for pid in _peer_ids: _send(pid, data, reliable)

func _handle(from: int, data: PackedByteArray) -> void:
	var d := NetCodec.decode(data)
	if d.is_empty():
		stats.bad += 1; return
	if is_host(): _host_handle(from, d)
	else: _client_handle(from, d)

## Called by Game._ready in a Wi-Fi match: number the players and add everyone else's figure.
func attach(g) -> void:
	game = g; game_time = 0.0; zmap = {}; _next_nid = 1; _tick = 0; _move_seq = 0; _last_tick = -1; _last_move = {}
	clock = NetInterp.Clock.new(); end_reason = -1
	_spend_seq = 0; _pending_spend = []; _spend_ack = {}; _inv_sig = ""; _world_sig = ""
	g.auto_pause = false; g.allow_tutorial = false
	g.player.net_id = my_id
	g.player.global_position = Vector3(1.2 * my_id, 0.1, 3.0)
	for e in lobby:
		if e.id != my_id: g.add_net_player(e.id, e.char, Vector3(1.2 * e.id, 0.1, 3.0))
	if _look_log: print("[map] quest ", g.quest.chosen, " crate ", g.crate_mover.current, " uses ", g.crate_mover.uses_left, " windows ", g.map.windows.size())
	if is_client():
		g.auto_rounds = false
		g.hud.info("Wi-Fi co-op: the host phone runs the match", 5.0)

# ---------------------------------------------------------------------------------------- host side
func _host_handle(from: int, d: Dictionary) -> void:
	match d.type:
		NetCodec.T.HELLO:
			if _peer_ids.has(from): return
			var why := ""
			if d.protocol != NetCodec.PROTOCOL or d.version != version:
				why = "Both phones need the same version of VictorOps Zombies (host has %s)" % version
			elif started:
				var back := _away_with(int(d.token))
				if back >= 0:
					_rejoin(from, back); return
				why = "That game has already started"
			elif lobby.size() > MAX_CLIENTS: why = "That game is full"
			if why != "":
				_send(from, NetCodec.reject(why), true)
				if peer.host: peer.host.flush()
				peer.disconnect_peer(from, false)
				return
			var id := _free_id()
			_peer_ids[from] = id
			lobby.append({"id": id, "char": d.char if Characters.ALL.has(d.char) else Characters.DEFAULT, "peer": from})
			_tokens[id] = (randi() & 0x7fffffff) | 1
			_send(from, NetCodec.welcome(id, _tokens[id]), true)
			status = "Your friend joined. Press Start when you're both ready."
			lobby_changed.emit()
		NetCodec.T.MOVE:
			if not started or not _peer_ids.has(from): return
			var id: int = _peer_ids[from]
			if d.seq <= int(_last_move.get(id, -1)): return
			_last_move[id] = d.seq
			stats.moves += 1
			if game: game.net_move(id, d)
		NetCodec.T.HIT:
			if not started or not _peer_ids.has(from) or game == null: return
			if game.net_hit(_peer_ids[from], d): stats.hits_applied += 1
			else: stats.hits_dropped += 1
		NetCodec.T.USE:
			if not started or not _peer_ids.has(from) or game == null: return
			if game.net_use(_peer_ids[from], d.idx): stats.uses_applied += 1
			else: stats.uses_dropped += 1
		NetCodec.T.SPEND:
			if not started or not _peer_ids.has(from) or game == null: return
			var sid: int = _peer_ids[from]
			if d.seq <= int(_spend_ack.get(sid, 0)): return
			_spend_ack[sid] = d.seq
			game.net_spend(sid, d.amount); stats.spends += 1; stats.spent += d.amount
		NetCodec.T.INV:
			if not started or not _peer_ids.has(from) or game == null: return
			game.net_inv(_peer_ids[from], d)
		NetCodec.T.EFFECT:
			if not started or not _peer_ids.has(from) or game == null: return
			if game.net_effect(_peer_ids[from], d.kind, d.pos): stats.effects = int(stats.get("effects", 0)) + 1
		_:
			stats.bad += 1

# ------------------------------------------------------------------------------- v10.39 reconnect
func _away_with(tok: int) -> int:
	if tok == 0: return -1
	for id in away:
		if int(_tokens.get(id, 0)) == tok: return id
	return -1

## Host: the dropped phone is back. Its player rejoins where it was; it is re-sent every live zombie and the
## world, and its snapshots start again.
func _rejoin(from: int, id: int) -> void:
	for pid in _peer_ids.keys():   # its old link, if ENet has not noticed it is gone yet
		if _peer_ids[pid] == id:
			_peer_ids.erase(pid); peer.disconnect_peer(pid, true)
	_peer_ids[from] = id
	away.erase(id)
	for e in lobby:
		if e.id == id: e.peer = from
	if away.is_empty(): peer.refuse_new_connections = true
	_send(from, NetCodec.welcome(id, _tokens[id]), true)
	_world_sig = ""
	for z in game.zombies:
		if not is_instance_valid(z) or z.nid == 0 or z.state == Zombie.State.DEAD: continue
		_send(from, NetCodec.spawn(z.nid, z.ztype, z.archetype, z.net_window_id, z.spawn_round, z.net_look_seed, z.global_position), true)
	game.net_player_back(id)
	stats.rejoins = int(stats.get("rejoins", 0)) + 1
	lobby_changed.emit()

func _away_tick(real: float) -> void:
	if game == null or not is_instance_valid(game) or game.over:
		away = {}; return
	for id in away.keys():
		away[id] -= real
		if away[id] > 0.0: continue
		away.erase(id)
		for e in lobby.duplicate():
			if e.id == id: lobby.erase(e)
		game.net_player_left(id)
		_broadcast(NetCodec.left(id), true)
		stats.gave_up = int(stats.get("gave_up", 0)) + 1
	if away.is_empty() and peer: peer.refuse_new_connections = true

## Joining phone: the link to the host dropped mid-match. Keep the game on screen and keep knocking.
func _start_reconnect() -> void:
	if reconnecting or not is_client(): return
	reconnecting = true; _welcomed = false
	_rejoin_left = CLIENT_REJOIN; _retry_t = RETRY_EVERY; _say_t = 0.0
	if peer: peer.close()
	peer = null
	stats.drops_seen = int(stats.get("drops_seen", 0)) + 1
	if game and is_instance_valid(game): game.net_reconnecting(true)

func _reconnect_tick(real: float) -> void:
	_rejoin_left -= real
	if _rejoin_left <= 0.0:
		reconnecting = false
		close("Lost the connection to the host. Check that both phones are on the same Wi-Fi.")
		return
	_say_t -= real
	if _say_t <= 0.0 and game and is_instance_valid(game):
		_say_t = 10.0
		game.hud.info("Reconnecting to the host... (%d s left)" % int(ceil(_rejoin_left)), 4.0)
	if _blackout > 0.0: return
	if peer != null and peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED: return   # knocking, or let in and waiting for WELCOME
	_retry_t -= real
	if _retry_t > 0.0: return
	_retry_t = RETRY_EVERY
	_open_client()

## Joining phone: the host took us back.
func _rejoined() -> void:
	reconnecting = false
	stats.rejoins = int(stats.get("rejoins", 0)) + 1
	for e in _pending_spend: _send(1, NetCodec.spend(int(e[0]), int(e[1])), true)   # the host drops any it already has
	_inv_sig = ""
	if game and is_instance_valid(game):
		send_inv(game.player)
		game.net_reconnecting(false)

## CI (VOZ_NET_BLACKOUT): stop sending and reading for `secs` real seconds, as if the Wi-Fi went away.
func blackout(secs: float) -> void:
	_blackout = secs

func _free_id() -> int:
	for id in range(1, Coop.MAX_PLAYERS):
		var used := false
		for e in lobby:
			if e.id == id: used = true
		if not used: return id
	return Coop.MAX_PLAYERS - 1

func on_spawned(z, window_id: String, look_seed: int) -> void:
	z.nid = _next_nid; zmap[z.nid] = z
	z.net_window_id = window_id; z.net_look_seed = look_seed   # v10.39: to send it again to a phone that rejoins
	_next_nid = _next_nid % 65535 + 1
	stats.spawns += 1
	if _look_log: print("[look] ", z.nid, " ", look_signature(z))
	_broadcast(NetCodec.spawn(z.nid, z.ztype, z.archetype, window_id, z.spawn_round, look_seed, z.position), true)

func on_zombie_died(z, killer, headshot: bool, force: Vector3, dmg: int) -> void:
	if z.nid == 0: return
	zmap.erase(z.nid)
	stats.kills += 1
	var fl := (NetCodec.H_HEAD if headshot else 0) | (NetCodec.H_KNIFE if z.knifed else 0) | (NetCodec.H_EXPLOSIVE if z.explosive_hit else 0)
	var kid: int = killer.net_id if killer != null and is_instance_valid(killer) else NetCodec.NO_PLAYER
	_broadcast(NetCodec.kill(z.nid, fl, kid, dmg, force), true)

func on_game_over() -> void:
	_broadcast(NetCodec.end(NetCodec.End.GAME_OVER), true)
	if peer and peer.host: peer.host.flush()

## The sim is over (bot runs): tell the joining phone so it can report and quit.
func end_sim() -> void:
	_broadcast(NetCodec.end(NetCodec.End.SIM_DONE), true)
	if peer and peer.host: peer.host.flush()

func _send_snaps() -> void:
	_tick += 1
	var wd: Dictionary = game.net_world()
	var ws := str(wd)
	if ws != _world_sig:
		_world_sig = ws; stats.worlds += 1
		_broadcast(NetCodec.world(wd), true)
	var planks: Array = []
	var wids: Array = game.map.windows.keys(); wids.sort()
	for wid in wids: planks.append((game.map.windows[wid] as WindowBarricade).bar.planks())
	var ps: Array = []
	for q in game.players:
		if not is_instance_valid(q): continue
		ps.append({"id": q.net_id, "pos": q.global_position, "yaw": q.yaw, "pitch": q.pitch, "flags": _pflags(q), "hp01": q.health / maxf(q.max_health, 1.0)})
	for pid in _peer_ids:
		var me = game.net_player(_peer_ids[pid])
		if me == null: continue
		var zs: Array = []
		for z in game.zombies:
			if not is_instance_valid(z) or z.nid == 0 or z.state == Zombie.State.DEAD: continue
			zs.append(z)
		if zs.size() > NetCodec.MAX_ZOMBIES:
			var at: Vector3 = me.global_position
			zs.sort_custom(func(a, b): return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
			zs.resize(NetCodec.MAX_ZOMBIES)
		var zl: Array = []
		for z in zs:
			var zf := (NetCodec.Z_CRAWLER if z.crawler else 0) | (NetCodec.Z_ATTACK if (z.windup_t > 0.0 or z.lunge_t > 0.0 or z.slam_t > 0.0) else 0)
			zl.append({"nid": z.nid, "pos": z.global_position, "yaw": z.rotation.y, "state": z.state, "flags": zf, "hp01": float(z.hp) / maxf(z.max_hp, 1.0)})
		var flags := (NetCodec.S_INTERMISSION if game.intermission > 0.0 else 0) | (NetCodec.S_OVER if game.over else 0)
		var bleed: float = me.last_stand.left if me.is_downed else 0.0
		var data := NetCodec.snap({"tick": _tick, "t": game_time, "round": game.round, "flags": flags,
			"you": {"points": me.economy.points, "health": me.health, "max_health": me.max_health, "bleed": bleed,
				"spend_ack": int(_spend_ack.get(me.net_id, 0)), "armor": me.armor.value},
			"players": ps, "zombies": zl, "planks": planks})
		stats.max_snap = maxi(stats.max_snap, data.size())
		stats.snaps += 1
		_send(pid, data, false)

func send_gear_drop(gid: int, kind: String, id: String, at: Vector3) -> void:
	_broadcast(NetCodec.gear_drop(gid, kind, id, at), true)

func send_gear_pickup(gid: int, taker: int) -> void:
	_broadcast(NetCodec.gear_pickup(gid, taker), true)

## Joining phone: a gadget or ability that the host has to run (Pulse, Fortify, Aegis).
func send_effect(kind: int, at: Vector3) -> void:
	if not started: return
	stats.effects_sent = int(stats.get("effects_sent", 0)) + 1
	_send(1, NetCodec.effect(kind, at), true)

## v10.46 host: tell every joining phone about an effect it should show (a Haven Dome).
func send_effect_to_all(kind: int, at: Vector3) -> void:
	if not started or not is_host(): return
	_broadcast(NetCodec.effect(kind, at), true)

func send_drop(did: int, power_id: String, at: Vector3) -> void:
	_broadcast(NetCodec.drop(did, power_id, at), true)

func send_pickup(did: int, power_id: String) -> void:
	_broadcast(NetCodec.pickup(did, power_id), true)

## Host: a weapon for the player on another phone (the crate).
func send_give(id: int, weapon_id: String) -> void:
	for pid in _peer_ids:
		if _peer_ids[pid] == id: _send(pid, NetCodec.give(weapon_id), true); stats.gives += 1

static func _pflags(q) -> int:
	return (NetCodec.P_DOWNED if q.is_downed else 0) | (NetCodec.P_SPECTATING if q.spectating else 0) | (NetCodec.P_CROUCHED if q.crouched else 0) | (NetCodec.P_USE if q.use_held else 0)

# -------------------------------------------------------------------------------------- client side
func _client_handle(_from: int, d: Dictionary) -> void:
	match d.type:
		NetCodec.T.WELCOME:
			if reconnecting:
				if d.your_id != my_id: close("The host took this phone back as someone else"); return
				_welcomed = true; _rejoined(); return
			_welcomed = true; my_id = d.your_id; token = d.token
			status = "Connected. Waiting for the host to press Start."
			lobby_changed.emit()
		NetCodec.T.REJECT:
			reconnecting = false
			close(d.reason if d.reason != "" else "The host turned the join down")
		NetCodec.T.START:
			if started: return
			match_seed = d.seed; my_id = d.your_id
			lobby = []
			for e in d.players: lobby.append({"id": e.id, "char": e.char if Characters.ALL.has(e.char) else Characters.DEFAULT, "peer": 1 if e.id == 0 else 0})
			started = true
			start_match.emit()
		NetCodec.T.SNAP:
			if not started or game == null or d.tick <= _last_tick: return
			_last_tick = d.tick; stats.snaps += 1
			_apply_snap(d)
		NetCodec.T.SPAWN:
			if not started or game == null or zmap.has(d.nid): return
			var z = game.spawn_zombie(d.window, d.ztype, {"nid": d.nid, "archetype": d.archetype, "round": d.round, "look_seed": d.look_seed, "pos": d.pos})
			z.net_seen = game_time
			zmap[d.nid] = z; stats.spawns += 1
			if _look_log: print("[look] ", d.nid, " ", look_signature(z))
		NetCodec.T.KILL:
			if game == null: return
			var z = zmap.get(d.nid)
			zmap.erase(d.nid)
			if z == null or not is_instance_valid(z) or z.state == Zombie.State.DEAD: return
			stats.kills += 1
			z.explosive_hit = (d.flags & NetCodec.H_EXPLOSIVE) != 0
			z.knifed = (d.flags & NetCodec.H_KNIFE) != 0
			z.die(game.net_player(d.killer), (d.flags & NetCodec.H_HEAD) != 0, d.force, d.dmg)
		NetCodec.T.WORLD:
			if game: stats.worlds += 1; game.net_apply_world(d)
		NetCodec.T.GIVE:
			if game: stats.gives += 1; game.net_give(d.weapon)
		NetCodec.T.DROP:
			if game: stats.drops = int(stats.get("drops", 0)) + 1; game.net_drop(d.did, d.power, d.pos)
		NetCodec.T.PICKUP:
			if game: game.net_pickup(d.did, d.power)
		NetCodec.T.GEAR_DROP:
			if game: stats.gear_drops = int(stats.get("gear_drops", 0)) + 1; game.net_gear_drop(d.gid, d.kind, d.id, d.pos)
		NetCodec.T.GEAR_PICKUP:
			if game: game.net_gear_pickup(d.gid, d.taker)
		NetCodec.T.EFFECT:   # v10.46: a Haven Dome the host put down (its own, or one it runs for a joining phone)
			if game and d.kind == NetCodec.Fx.AEGIS:
				stats.domes_seen = int(stats.get("domes_seen", 0)) + 1; game.raise_dome(d.pos, false)
		NetCodec.T.LEFT:
			if game: game.net_player_left(d.id)
		NetCodec.T.END:
			end_reason = d.reason
			if game and d.reason == NetCodec.End.HOST_LEFT: game.net_host_left()
			elif game: game.net_end(d.reason)

func _apply_snap(d: Dictionary) -> void:
	clock.on_sample(d.t)
	game.net_round(d.round, (d.flags & NetCodec.S_INTERMISSION) != 0)
	for p in d.players:
		if p.id == my_id:
			game.net_local(d.you, p)
			continue
		var q = game.net_player(p.id)
		if q == null: continue
		q.net_interp.push(d.t, p.pos, p.yaw); q.net_pitch = p.pitch; q.net_flags = p.flags
		q.health = p.hp01 * q.max_health
	for e in d.zombies:
		var z = zmap.get(e.nid)
		if z == null or not is_instance_valid(z) or z.state == Zombie.State.DEAD: continue
		z.interp.push(d.t, e.pos, e.yaw); z.net_state = e.state; z.net_flags = e.flags
		z.hp = maxi(1, int(round(z.max_hp * e.hp01))); z.net_seen = game_time
	game.net_planks(d.planks)

func _send_move() -> void:
	var p = game.player
	if p == null or p.spectating: return
	_move_seq += 1
	var fl := _pflags(p) & ~(NetCodec.P_DOWNED | NetCodec.P_SPECTATING)
	_send(1, NetCodec.move(_move_seq, game_time, p.global_position, p.yaw, p.pitch, fl), false)
	stats.moves += 1

func send_hit(nid: int, dmg: int, part: String, flags: int, force: Vector3) -> void:
	if nid == 0 or not started: return
	stats.hits_sent += 1
	_send(1, NetCodec.hit(nid, dmg, part, flags, force), true)

## Joining phone: use a shared machine; the host runs it for this player.
func send_use(idx: int) -> void:
	if not started: return
	stats.uses_sent += 1
	_send(1, NetCodec.use(idx), true)

## Joining phone: points spent here on this player's own gear. The host takes them off its copy; until it
## says so (spend_ack in the snapshot) this phone keeps them off the points it shows.
func send_spend(amount: int) -> void:
	if not started or amount <= 0: return
	_spend_seq += 1
	_pending_spend.append([_spend_seq, amount])
	stats.spends += 1; stats.spent += amount
	_send(1, NetCodec.spend(_spend_seq, amount), true)

func unacked_spend(ack: int) -> int:
	var total := 0
	for e in _pending_spend.duplicate():
		if int(e[0]) <= ack: _pending_spend.erase(e)
		else: total += int(e[1])
	return total

## Joining phone: tell the host this player's perks and armour when they changed.
func send_inv(p) -> void:
	if not started: return
	var pk: Array = []
	for k in p.perks:
		if Perks.ALL.has(k) and p.perks[k] == true: pk.append(k)
	pk.sort()
	var sig := "%s|%d|%d|%d" % [str(pk), int(p.perks.get("_lazarus_buys", 0)), p.armor.tier, int(p.armor.value)]
	if sig == _inv_sig: return
	_inv_sig = sig
	_send(1, NetCodec.inv(pk, int(p.perks.get("_lazarus_buys", 0)), p.armor.tier, p.armor.value), true)

## A puppet the host stopped mentioning (it left the map some other way): take it away.
func _drop_stale() -> void:
	for nid in zmap.keys():
		var z = zmap[nid]
		if not is_instance_valid(z):
			zmap.erase(nid); continue
		if z.state != Zombie.State.DEAD and game_time - z.net_seen > STALE_ZOMBIE:
			zmap.erase(nid); game.zombies.erase(z); z.queue_free()

## Per-second averages of what went over the air (payload is our bytes; wire adds ENet's own headers).
func bandwidth() -> Dictionary:
	var secs := maxf(game_time, 0.001)
	return {"down_kbps": float(stats.payload_out if is_host() else stats.payload_in) / secs / 1024.0,
		"up_kbps": float(stats.payload_in if is_host() else stats.payload_out) / secs / 1024.0,
		"wire_out_kbps": float(stats.wire_out) / secs / 1024.0, "wire_in_kbps": float(stats.wire_in) / secs / 1024.0}
