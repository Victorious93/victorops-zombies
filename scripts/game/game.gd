class_name Game
extends Node3D
## One solo match: map, player, round director, machines, HUD. Rules come from scripts/rules.

signal exit_to_menu
signal restart_requested

var character_id := Characters.DEFAULT
var force_touch := false
var map: FacilityMap
var player: Player            ## the local player (camera, HUD, input)
var players: Array = []       ## v11.0 co-op M1: every player in this game, the local one first
var hud: Hud
var touch: TouchControls
var sfx: Sfx
var facility := Facility.new()
var crate := MysteryCrate.new()
var forge := OverchargeForge.new()
var annex := HiddenRoom.new()   ## v7.12 Sealed Annex
var paks := UpgradePaks.new()   ## v7.13 kill-fed boosts
var aegis := Backpack.Aegis.new()   ## v7.13 personal shield gadget
var sentries: Array = []        ## v7.13 [{node, s: Backpack.Sentry, head}]
var gear_drops: Array = []      ## v7.13 floor pickups: {node, kind ("pak"/"gadget"), id, life}
var _pak_warn_s := -1
var crate_node: CrateNode
var rng := RandomNumberGenerator.new()
var round := 0
var to_spawn := 0
var spawn_cd := 0.0
var intermission := 4.0
var brutes_pending := 0         ## v10: Brutes still to spawn this round
var elite: Zombie = null        ## the Brute currently alive (HUD bar)
var elite_hint_shown := false
var slam_hint_shown := false
var cur_area := "intake"        ## room the player is standing in (Facility.area_at)
var gas_clouds: Array = []   ## {node, pos, life}
var slowmo_t := 0.0
var type_counts := {}        ## sim/test stats: spawned per zombie type
var zombies: Array = []
var pickups: Array = []
var over := false
var kills := 0
var interactables: Array = []
var current_prompt := ""
var current_target = null
var env: Environment
var force_fps_label := false   ## captures/debug: show the perf readout regardless of the setting
const DRAW_CALL_BUDGET := 300   ## mobile target per frame (main + viewmodel overlay)
var auto_rounds := true
var fx: Fx
var settings := GameSettings.new()
var music: AudioStreamPlayer
var resonance := Resonance.new()
var crate_mover: CrateMover
var crate_it: Dictionary
var grenades: Array = []
var tint := 0.0
var paused := false
var power := PowerUps.new()
var drops: Array = []        ## power-up pickups on the floor
var tutorial: Tutorial
var allow_tutorial := true     ## scripted clips/shots turn this off
var _tut_frames := 0
var _tut_last := Vector3.INF
var god_mode := false        ## screenshots only
var forge_busy := 0.0
var groan_t := 6.0
var round_times := {}        ## round -> seconds (sim report)
var round_clock := 0.0
var downs := 0
## v7 side content
var quest := WonderQuest.new()
var pact := PactStone.new()
var stats := RunStats.new()
var high := HighScore.new()
var quest_nodes: QuestNodes
var alt_last := {}            ## weapon id -> time of the last alt-ammo proc
var boss_pending := false
var boss: Zombie = null
var stuck_respawns := 0

func on_zombie_stuck(_z) -> void: stuck_respawns += 1

# ---------------------------------------------------------------- v11.0 co-op (M1: one process, no network)
func coop() -> bool: return players.size() > 1
## v10.34 co-op M2: the Wi-Fi session (null in a solo or one-device game). On the host the game runs as before
## and sends snapshots; on a joining phone zombies are puppets and hits go to the host (docs/coop_scope.md).
var net: NetSession = null
var door_its := {}   ## door id -> its interactable (v10.36: the co-op test walks the joining bot to one)
func net_host() -> bool: return net != null and net.is_host()
func net_client() -> bool: return net != null and net.is_client()
var coop_revives := 0      ## sim/test stats
var coop_bleedouts := 0

## Add a teammate (not local: no camera, HUD or device input). In M1 teammates are bots (bot_input).
func add_teammate(at := Vector3(1.2, 0.1, 3.0), char_id := "") -> Player:
	if players.size() >= Coop.MAX_PLAYERS: return null
	var p := Player.new(); p.game = self; p.local = false
	p.char_id = char_id if char_id != "" else character_id
	p.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	p.position = at; add_child(p); p.process_mode = Node.PROCESS_MODE_ALWAYS
	players.append(p)
	return p

func _alive(p) -> bool: return is_instance_valid(p) and not p.spectating

## Standing players other than p (not downed, not out).
func standing_teammates(p: Player) -> int:
	var n := 0
	for q in players:
		if q != p and _alive(q) and not q.is_downed: n += 1
	return n

## Whom a zombie at `from` should chase (Coop.pick_target); the local player when it is solo.
func target_player(from: Vector3) -> Player:
	if players.size() <= 1: return player
	var pos := []; var dn := []; var sp := []
	for q in players: pos.append(q.global_position); dn.append(q.is_downed); sp.append(q.spectating)
	var i := Coop.pick_target(from, pos, dn, sp)
	return players[i] if i >= 0 else player

## A standing teammate for a spectator to watch.
func spectate_target(p: Player) -> Player:
	for q in players:
		if q != p and _alive(q) and not q.is_downed: return q
	for q in players:
		if q != p and _alive(q): return q
	return null

## Teammate revive: a standing player within Coop.REVIVE_RANGE holding USE for Coop.REVIVE_TIME.
## Taking a hit while reviving restarts it.
func _update_revives(dt: float) -> void:
	if not coop(): return
	for p in players:
		if not _alive(p) or not p.is_downed: continue
		var helper: Player = null
		for q in players:
			if q == p or not _alive(q) or q.is_downed or not q.use_held: continue
			var off: Vector3 = q.global_position - p.global_position; off.y = 0
			if off.length() <= Coop.REVIVE_RANGE and q.since_hit > 0.3: helper = q; break
		if helper == null:
			p.revive_t = 0.0; continue
		p.revive_t += dt
		if p.revive_t >= Coop.REVIVE_TIME: coop_revives += 1; p.revive_by_teammate()

## Is everyone down for good (nobody standing, no self-revive coming)?
func _team_out() -> bool:
	var dn := []; var sp := []; var sr := []
	for q in players:
		dn.append(q.is_downed); sp.append(q.spectating); sr.append(q.is_downed and q.last_stand.will_revive)
	return Coop.all_out(dn, sp, sr)

## Round start: players who bled out come back next to a standing teammate (or at the start spot).
func _respawn_spectators() -> void:
	for p in players:
		if not is_instance_valid(p) or not p.spectating: continue
		var mate := spectate_target(p)
		p.respawn(respawn_spot(mate.global_position) if mate else Vector3(0, 0.1, 3))
## v10.46: where a spectator comes back next to its teammate. It used to be the teammate's spot plus 0.8 m
## along x, which could be inside the staircase (a bot game found a player stuck in the stairs, with a zombie
## pacing on the steps above). Now the first of a ring of spots that lies on open, walkable floor on the
## same level; the teammate's own spot if none does.
const RESPAWN_RING := [Vector3(0.8, 0, 0), Vector3(-0.8, 0, 0), Vector3(0, 0, 0.8), Vector3(0, 0, -0.8),
	Vector3(1.2, 0, 1.2), Vector3(-1.2, 0, 1.2), Vector3(1.2, 0, -1.2), Vector3(-1.2, 0, -1.2)]
func respawn_spot(near: Vector3) -> Vector3:
	var nav := map.get_navigation_map() if map else RID()
	for off in RESPAWN_RING:
		var want: Vector3 = near + off
		if not nav.is_valid(): return want
		var c := NavigationServer3D.map_get_closest_point(nav, want)
		if Vector2(c.x - want.x, c.z - want.z).length() < 0.25 and absf(c.y - near.y) < 0.9:
			return Vector3(want.x, near.y + 0.1, want.z)
	return near + Vector3(0, 0.1, 0)

# ------------------------------------------------------------------ v10.34 co-op M2 (Wi-Fi), called by NetSession
## Someone on another phone: no camera, HUD or device input here; their moves (host) or the host's
## snapshots (joining phone) place them.
func add_net_player(id: int, p_char: String, at: Vector3) -> Player:
	var p := Player.new(); p.game = self; p.local = false; p.net_driven = true; p.net_id = id
	p.char_id = p_char
	p.position = at; add_child(p); p.process_mode = Node.PROCESS_MODE_ALWAYS
	players.append(p)
	return p

func net_player(id: int) -> Player:
	for q in players:
		if is_instance_valid(q) and q.net_id == id: return q
	return null

## Host: the joining phone moved.
func net_move(id: int, d: Dictionary) -> void:
	var q := net_player(id)
	if q == null or not q.net_driven: return
	q.net_clock.on_sample(d.t); q.net_interp.push(d.t, d.pos, d.yaw)
	q.net_pitch = d.pitch; q.net_flags = d.flags

## Host: the joining phone hit a zombie. The host checks it (a live zombie in sensible range of a player who is
## in play) and applies it as that player's hit, so their points and kills count the usual way.
func net_hit(id: int, d: Dictionary) -> bool:
	var p := net_player(id)
	if p == null or p.spectating or over: return false
	var z = net.zmap.get(d.nid)
	if z == null or not is_instance_valid(z) or z.state == Zombie.State.DEAD: return false
	if z.global_position.distance_to(p.global_position) > 90.0: return false
	var before := p.economy.points
	p.economy.on_hit()
	z.explosive_hit = (d.flags & NetCodec.H_EXPLOSIVE) != 0
	z.take_damage(d.dmg, (d.flags & NetCodec.H_HEAD) != 0, p, d.part, d.force, (d.flags & NetCodec.H_KNIFE) != 0)
	if is_instance_valid(z) and z.state != Zombie.State.DEAD: z.explosive_hit = false
	_pay(p, z.global_position, before)
	return true

func net_player_left(id: int) -> void:
	var q := net_player(id)
	if q == null and away_players.has(id):
		q = away_players[id]; away_players.erase(id)
	if q == null or q == player: return
	players.erase(q); q.queue_free()
	hud.info("Your teammate left the game", 5.0)
	if net_host() and not over and _team_out(): _game_over()

## v10.39 host: the other phone dropped off the Wi-Fi. Its player steps out of the match (zombies stop
## chasing it, it can't be revived or hit) until it comes back or NetSession gives up on it. A player who was
## down when the link went counts as bled out: they are back next round, as if they had bled out.
var away_players := {}   ## player id -> Player
func net_player_away(id: int) -> void:
	var q := net_player(id)
	if q == null or q == player: return
	if q.is_downed and not q.spectating: q.start_spectating(); _stat("coop:bled_out")
	players.erase(q); away_players[id] = q
	q.visible = false; q.collision_layer = 0; q.process_mode = Node.PROCESS_MODE_DISABLED
	for z in zombies:
		if is_instance_valid(z) and z._chase_tgt == q: z._chase_tgt = null; z._chase_t = 0.0
	hud.info("Your teammate lost the connection. Waiting for them to come back.", 6.0)
	if not over and _team_out(): _game_over()

func net_player_back(id: int) -> void:
	var q: Player = away_players.get(id)
	if q == null: return
	away_players.erase(id); players.append(q)
	q.process_mode = Node.PROCESS_MODE_ALWAYS
	if not q.spectating: q.visible = true; q.collision_layer = 4
	q.net_interp = NetInterp.new()
	hud.info("Your teammate is back", 4.0)

## v10.39 joining phone: the link to the host dropped, or came back.
func net_reconnecting(on: bool) -> void:
	if on: hud.banner("Lost the host: reconnecting", 3.0, BannerLook.Kind.DANGER)
	else: hud.banner("Back with the host", 2.0, BannerLook.Kind.GOOD)

## Joining phone: the host's round number and whether it is between rounds.
func net_round(r: int, between: bool) -> void:
	if r != round and r > 0:
		round = r; round_clock = 0.0; intermission = 0.0
		_round_start_fx()
	elif between and intermission <= 0.0 and round > 0:
		round_times[round] = round_clock
		intermission = Rounds.INTERMISSION
		_round_end_banner(); _round_end_mood()

## Joining phone: this player's points, health and state as the host has them.
var net_counts := {"downs": 0, "revived": 0, "bled_out": 0, "back": 0}   ## sim report
func net_local(you: Dictionary, p: Dictionary) -> void:
	var me := player
	me.economy.points = maxi(0, int(you.points) - net.unacked_spend(int(you.spend_ack)))
	me.armor.value = minf(float(you.armor), float(me.armor.max_value))
	me.max_health = maxf(float(you.max_health), 1.0)
	var hp := float(you.health)
	if hp < me.health - 0.5 and not me.is_downed and not me.spectating:
		me.add_trauma(0.35); hud.damage_flash(); sfx.play("hurt", -3)
	me.health = hp
	var f: int = p.flags
	if (f & NetCodec.P_SPECTATING) != 0:
		if not me.spectating:
			me.start_spectating(); net_counts.bled_out += 1
			hud.banner("Bled out: back next round", 2.5, BannerLook.Kind.DANGER)
		return
	if me.spectating: me.respawn(p.pos); net_counts.back += 1
	if (f & NetCodec.P_DOWNED) != 0 and not me.is_downed: me.go_down(); net_counts.downs += 1
	elif (f & NetCodec.P_DOWNED) == 0 and me.is_downed:
		if me.last_stand.will_revive: me.revive()   # Lazarus: the host's copy got up on its own (perks spent)
		else: me.revive_by_teammate()
		net_counts.revived += 1
	if me.is_downed: me.last_stand.left = float(you.bleed)

## Joining phone: board counts per window (sorted ids), as the host has them.
func net_planks(counts: Array) -> void:
	var wids: Array = map.windows.keys(); wids.sort()
	for i in mini(counts.size(), wids.size()):
		var w: WindowBarricade = map.windows[wids[i]]
		var want: int = counts[i]; var have := w.bar.planks()
		if want < have:
			for k in have - want:
				w.rip_plank(); w.bar.damage(w.bar.plank_hp)
			w.refresh()
		elif want > have:
			w.bar.hp = mini(want, w.bar.max_planks) * w.bar.plank_hp; w.refresh()

## v10.36 co-op M3, host: the joining phone used a shared machine. It must be standing, in play and within
## reach of it (a little slack for lag), and the machine must have something to offer that player.
func net_use(id: int, idx: int) -> bool:
	var p := net_player(id)
	if p == null or not p.net_driven or p.is_downed or p.spectating or over: return false
	if idx < 0 or idx >= interactables.size(): return false
	var it: Dictionary = interactables[idx]
	if it.net != "shared": return false
	var off: Vector3 = it.pos - p.global_position; off.y = 0
	if off.length() > float(it.r) + 1.5: return false
	if str(it.prompt.call(p)) == "": return false
	it.use.call(p)
	return true

## Host: the joining phone paid for its own gear.
func net_spend(id: int, amount: int) -> void:
	var p := net_player(id)
	if p: p.economy.points = maxi(0, p.economy.points - amount)

## Host: the joining phone's perks and armour (they change the host's rules for that player: health cap,
## self-revive, damage soak).
func net_inv(id: int, d: Dictionary) -> void:
	var p := net_player(id)
	if p == null or p.spectating: return
	var keep_buys: int = d.lazarus_buys
	var pk := {"_lazarus_buys": keep_buys}
	for k in d.perks: pk[k] = true
	p.perks = pk
	p.apply_reload_perk()   # v10.47: Holster Brew's third slot
	p.max_health = p.cdef.max_health * (Perks.HEALTH_MULT if pk.get("ironhide", false) else 1.0)
	p.health = minf(p.health, p.max_health)
	p.armor.tier = d.armor_tier
	p.armor.max_value = int(ArmorState.TIERS[d.armor_tier - 1].cap) if d.armor_tier > 0 else 200
	p.armor.value = clampf(d.armor_value, 0.0, p.armor.max_value)

## Host: what the shared world looks like now (WORLD is sent whenever this changes).
func net_world() -> Dictionary:
	var doors: Array = []
	for k in facility.open_doors:
		if facility.open_doors[k]: doors.append(k)
	doors.sort()
	return {"doors": doors, "power": facility.power_on, "cranks": facility.cranks, "annex": annex.revealed,
		"crate_state": int(crate_node.state) if crate_node else 0, "crate_result": crate_node.result if crate_node and crate_node.state != CrateNode.State.IDLE else "",
		"crate_move": crate_node.move_after if crate_node else false, "crate_spot": crate_mover.current if crate_mover else 0,
		"quest_found": _sorted_keys(quest.found), "quest_built": quest.built, "quest_taken": quest.taken, "pact_step": pact.step, "pact_done": pact.done}

static func _sorted_keys(d: Dictionary) -> Array:
	var k: Array = d.keys(); k.sort(); return k

## Joining phone: bring the shared world in line with the host's (doors, power, the vault, the crate).
var net_doors_opened := 0   ## sim report
func net_apply_world(d: Dictionary) -> void:
	for id in d.doors:
		if facility.open_doors.get(id, false): continue
		facility.open_doors[id] = true
		var dd: Dictionary = Facility.DOORS[id]
		facility.open_areas[dd.opens] = true
		if dd.has("also"): facility.open_areas[dd.also] = true
		map.open_door(id); sfx.play("door_open_v6", -4)
		hud.info("%s opened" % dd.label)
		net_doors_opened += 1
	facility.cranks = maxi(facility.cranks, int(d.cranks))
	if d.power and not facility.power_on:
		facility.power_on = true; facility.cranks = Facility.POWER_CRANKS
		var lever := map.find_child("Lever", true, false) as Node3D
		_power_restored(lever if lever else Node3D.new())
	if d.annex and not annex.revealed: reveal_annex()
	for part in d.get("quest_found", []):   # v10.38: the Workbench quest and the Pact Stone
		if quest.found.has(part): continue
		quest.collect(part); quest_nodes.part_taken(part)
		hud.banner("%s found  ·  %d / 3" % [WonderQuest.PART_NAMES[part], quest.count()], 2.5, BannerLook.Kind.GOOD)
	if d.get("quest_built", false) and not quest.built:
		quest.built = true; quest_nodes.bench_built(); hud.banner("The Gloam Harp is assembled", 3.0, BannerLook.Kind.GOOD)
	if d.get("quest_taken", false) and not quest.taken:
		quest.taken = true; quest_nodes.bench_taken()
	if int(d.get("pact_step", 0)) != pact.step or bool(d.get("pact_done", false)) != pact.done:
		pact.step = int(d.get("pact_step", 0)); pact.done = bool(d.get("pact_done", false))
		quest_nodes.stone_step(pact.step, pact.done)
		if pact.done: hud.banner("PACT SEALED", 4.0, BannerLook.Kind.GOOD)
	if crate_node == null: return
	if int(d.crate_spot) != crate_mover.current and int(d.crate_spot) < map.crate_spots.size() and crate_node.state == CrateNode.State.IDLE:
		_move_crate_to(int(d.crate_spot))
		hud.info("The Mystery Crate moved: %s" % map.crate_spots[int(d.crate_spot)][2])
	var hs: int = d.crate_state
	if hs == CrateNode.State.ROLLING and crate_node.state == CrateNode.State.IDLE and d.crate_result != "":
		crate_node.move_after = d.crate_move
		crate_node.start(d.crate_result)
		sfx.play_at("crate", crate_node.global_position + Vector3.UP)
	elif hs == CrateNode.State.IDLE and crate_node.state == CrateNode.State.READY:
		crate_node.close()   # someone took it, or it timed out on the host

## Host: the joining phone's Pulse, Fortify or Aegis, done here where the zombies, boards and health live.
func net_effect(id: int, kind: int, at: Vector3) -> bool:
	var p := net_player(id)
	if p == null or not p.net_driven or p.spectating or over: return false
	if at.distance_to(p.global_position) > 8.0: return false
	match kind:
		NetCodec.Fx.PULSE: emp_blast(at)
		NetCodec.Fx.FORTIFY: _fortify(p)
		NetCodec.Fx.AEGIS: raise_dome(at)
	return true

## Joining phone: an Upgrade Pak or gadget case the host dropped, and who took it.
func net_gear_drop(gid: int, kind: String, id: String, at: Vector3) -> void:
	spawn_gear_drop(kind, id, at, gid)

func net_gear_pickup(gid: int, taker: int) -> void:
	for d in gear_drops.duplicate():
		if int(d.get("gid", 0)) != gid: continue
		(d.node as Node3D).queue_free(); gear_drops.erase(d)
		if taker == NetCodec.NO_PLAYER: return
		if d.kind == "pak": activate_pak(d.id)   # a pak boosts everyone, as on the host
		elif taker == player.net_id: give_gadget(player, d.id)
		return

## Joining phone: a power-up the host dropped, and what became of it.
func net_drop(did: int, power_id: String, at: Vector3) -> void:
	_spawn_drop(power_id, at, did)

func net_pickup(did: int, power_id: String) -> void:
	for d in drops.duplicate():
		if d.did != did: continue
		if fx and power_id != "": fx.pickup_burst((d.node as Node3D).global_position, DropLook.pillar_color(d.id, PowerUps.ALL[d.id].color))
		(d.node as Node3D).queue_free(); drops.erase(d)
	if power_id != "": collect_power(power_id)   # timers, ammo and the call-out here; points and kills come from the host

## Joining phone: the host handed this player a weapon (the crate, the Workbench) or a Pact Stone reward.
func net_give(weapon_id: String) -> void:
	if weapon_id == "*refill":
		for s in player.loadout.slots: s.refill()
		return
	if weapon_id.begins_with("*perk:"):
		var pk := weapon_id.trim_prefix("*perk:")
		if Perks.ALL.has(pk):
			player.perks[pk] = true; player.set_max_health_from_perks(); player.apply_reload_perk()
			hud.info("The stone grants %s" % Perks.ALL[pk].name)
			net.send_inv(player)
		return
	var w := Weapons.make(weapon_id)
	if w == null: return
	player.loadout.give(w); player.apply_reload_perk()
	hud.info("Got %s!" % w.name); sfx.play("buy", -6)

func net_end(reason: int) -> void:
	if reason == NetCodec.End.GAME_OVER: _game_over()

func net_host_left(reason := "The host left the game") -> void:
	if over: return
	hud.banner(reason, 3.5, BannerLook.Kind.DANGER)
	_game_over()

const SETTINGS_PATH := "user://settings.cfg"
const BASE_FOG := DuskLook.FOG_COLOR   ## v10.1 dusk pass (v10: 0.24, 0.28, 0.36)
const AMBIENT_OFF := 0.5    ## before the generator runs
const AMBIENT_ON := 0.62

func _ready() -> void:
	if net:   # both phones build the same map, quest spots and crate spots from the host's seed
		rng.seed = net.match_seed; seed(net.match_seed)
	else:
		rng.randomize()
	load_settings(settings)
	sfx = Sfx.new(); add_child(sfx)
	fx = Fx.new(); fx.game = self; add_child(fx)
	_build_env()
	map = FacilityMap.new(); add_child(map); map.build(self); map.build_sky()
	quest.pick_spots(rng)
	quest_nodes = QuestNodes.new(); map.add_child(quest_nodes); quest_nodes.build(self, map)
	map.bake_navigation_mesh(false)
	player = Player.new(); player.game = self; player.char_id = character_id
	player.position = Vector3(0, 0.1, 3); add_child(player)
	players = [player]
	hud = Hud.new(); hud.game = self; hud.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(hud)
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	touch = TouchControls.new()
	touch.visible = force_touch or DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	hud.add_child(touch)
	player.touch = touch
	sfx.start_ambient()
	_start_music()
	crate.use_extra(settings.extra_guns)
	apply_settings()
	hud.banner("Hold the line", 3.0, BannerLook.Kind.ROUND)
	crate_mover = CrateMover.new(map.crate_spots, rng)
	if not touch.visible and not OS.has_feature("headless"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if net:
		randomize()
		net.attach(self)

const SATURATION := 0.82
func _build_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.23, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = DuskLook.AMBIENT_COLOR
	env.ambient_light_energy = AMBIENT_OFF * DuskLook.AMBIENT_SCALE   # blue-gray dusk: dim but every silhouette, door and route reads
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# v9: atmosphere comes from composition and light, not murk. Fog is a thin aerial haze that only
	# separates distant layers; a little hangs low over the paving.
	env.fog_enabled = true
	env.fog_light_color = BASE_FOG
	env.fog_density = DuskLook.FOG_DENSITY
	env.fog_height = DuskLook.FOG_HEIGHT; env.fog_height_density = DuskLook.FOG_HEIGHT_DENSITY
	env.fog_aerial_perspective = 0.4
	env.fog_sun_scatter = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.0
	env.set_glow_level(1, 0.5)
	env.adjustment_enabled = true
	env.adjustment_contrast = DuskLook.CONTRAST
	# v10.1: glossy surfaces (puddles, wet asphalt, chrome) pick up the dusk sky instead of flat ambient
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.adjustment_saturation = SATURATION
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

static func load_settings(s: GameSettings) -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		s.from_dict(cf.get_value("voz", "settings", {}))
	else:
		s.set_preset(GameSettings.default_preset(OS.has_feature("mobile")))

static func save_settings(s: GameSettings) -> void:
	var cf := ConfigFile.new(); cf.set_value("voz", "settings", s.to_dict()); cf.save(SETTINGS_PATH)

func settings_shadows() -> bool: return settings.data().shadows
## The gun flashlight casts shadows only once the room lights are on, and never in GL Compatibility.
## Root cause of the v7 blown-out white/black frames: the viewmodel overlay is a second SubViewport that
## shares the world; in GL Compatibility a *shadowed spot light* seen by two viewports gets its shadow
## data re-rendered for the overlay camera, so the main view samples a mismatched/unset shadow map and
## floods surfaces with inf/NaN (glow then spreads it to white). Omni/directional shadows are unaffected.
## Compatibility is also the fallback on phones without Vulkan, so the guard protects those too.
func flashlight_shadows() -> bool:
	return flashlight_casts_shadows(settings_shadows(), facility != null and facility.power_on,
		RenderingServer.get_current_rendering_method() == "gl_compatibility")
## v7.3: off on every renderer. The same shared-world overlay runs on Mobile/Vulkan, which could not be
## verified on the box, and a shadowed spot is the single most expensive light on a phone anyway. The
## overhead lights and per-area moods keep their own shadow settings, so the scene still has depth.
const FLASHLIGHT_SHADOWS := false
static func flashlight_casts_shadows(shadows_setting: bool, power_on: bool, compat := false) -> bool:
	return FLASHLIGHT_SHADOWS and shadows_setting and power_on and not compat

func apply_settings() -> void:
	var d := settings.data()
	settings.apply_engine(get_viewport())
	get_viewport().msaa_3d = Viewport.MSAA_2X if d.msaa >= 2 else Viewport.MSAA_DISABLED
	env.glow_enabled = d.glow
	env.fog_enabled = d.fog
	fx.particle_scale = d.particles
	if map: map.apply_quality(d)
	if map and map.atmos: map.atmos.apply(settings.preset)
	crate.use_extra(settings.extra_guns)
	if music:
		if (music_id != "music") != settings.beats: _set_music(_music_for(maxi(round, 1)))
		music.volume_db = music_base()
	AudioServer.set_bus_volume_db(0, GameSettings.linear_to_db_safe(settings.sfx))
	if player:
		player.sens = settings.sensitivity; player.aim_assist = settings.aim_assist; player.shake_scale = settings.shake
		player.invert_y = settings.invert_y
		player.auto_fire = settings.auto_fire; player.gyro_mode = settings.gyro; player.look_curve = settings.look_curve
		if player.flashlight: player.flashlight.shadow_enabled = flashlight_shadows()
	if touch:
		touch.floating = settings.joystick != "fixed"; touch.fire_scale = settings.fire_size
		touch.button_scale = settings.button_scale; touch.opacity = settings.button_opacity
		touch.left_fire = settings.left_fire; touch.custom = settings.layout.duplicate(); touch._layout()

## Pull the background loop down while a round sting plays, then bring it back.
func duck_music(sec: float) -> void:
	if music == null: return
	var base := music_base()
	var tw := create_tween()
	tw.tween_property(music, "volume_db", base - 14.0, 0.4)
	tw.tween_interval(sec)
	tw.tween_property(music, "volume_db", base, 1.5)

## v7.12: the in-round music is one of three original rap beats (Beats.for_round), or the old ambient
## loop when Settings > Rap beats is off. Changing track crossfades.
var music_id := ""
func music_base() -> float:
	return GameSettings.linear_to_db_safe(settings.music) - 10.0 + (Beats.VOLUME_DB if music_id != "music" else 0.0)

func _music_for(r: int) -> String:
	return Beats.for_round(r) if settings.beats else "music"

func _music_stream(id: String) -> AudioStream:
	if id != "music": return Beats.load_loop(id)
	var s := sfx.stream("music") as AudioStreamWAV
	if s == null: return null
	s = s.duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s

func _set_music(id: String) -> void:
	if id == music_id and music: return
	var st := _music_stream(id)
	if st == null: return
	music_id = id
	var old := music
	music = AudioStreamPlayer.new(); music.stream = st; add_child(music)
	if old:
		music.volume_db = -40.0; music.play()
		var tw := create_tween().set_parallel(true)
		tw.tween_property(old, "volume_db", -60.0, Beats.FADE)
		tw.tween_property(music, "volume_db", music_base(), Beats.FADE)
		tw.chain().tween_callback(old.queue_free)
	else:
		music.volume_db = music_base(); music.play()

func _start_music() -> void:
	_set_music(_music_for(1))

func toggle_pause() -> void:
	if over: return
	paused = not paused
	if touch: touch.reset()
	hud.show_pause(paused)
	if not touch.visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	get_tree().paused = paused and net == null   # v10.34: a Wi-Fi game keeps running behind the menu

## v8: the match pauses itself when the app loses focus or is backgrounded (Android home / task switch /
## incoming call), and the Android back gesture opens the pause menu instead of quitting.
var auto_pause := true   ## scripted captures and the bot sim turn this off
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if wants_auto_pause(auto_pause, paused, over, player != null and player.bot_input != null) and hud and not headless_sim():
				toggle_pause()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if hud and not over: toggle_pause()
static func wants_auto_pause(enabled: bool, is_paused: bool, is_over: bool, scripted: bool) -> bool:
	return enabled and not is_paused and not is_over and not scripted

## "Open General Store — 1000 points", or the same with what is missing when the player cannot pay.
static func price_text(points: int, action: String, cost: int) -> String:
	if points >= cost: return "%s — %d points" % [action, cost]
	return "%s — %d points (need %d more)" % [action, cost, cost - points]

func _deny_cost(p: Player, cost: int) -> void:
	_deny("Not enough points — need %d more" % maxi(cost - p.economy.points, 0))

## net (v10.36 co-op M3): "personal" runs on the phone that uses it (guns, ammo, perks, armour: that phone
## pays the host for it); "shared" runs on the host (doors, the generator, windows, the crate); "host" is only
## offered on the host phone for now (the Workbench and the Pact Stone).
func add_interactable(pos: Vector3, radius: float, prompt: Callable, use: Callable, hold := false, net_kind := "personal") -> Dictionary:
	var it := {pos = pos, r = radius, prompt = prompt, use = use, hold = hold, net = net_kind, idx = interactables.size()}
	interactables.append(it)
	return it

# ---------------------------------------------------------------- loop
func _process(dt: float) -> void:
	if sfx and is_instance_valid(player): sfx.update_beds(player.global_position, dt)
	if net_client():
		_client_process(dt); return
	if over or player == null or (paused and net == null): return
	_update_prompt()
	_update_rounds(dt)
	_update_pickups(dt)
	_update_grenades(dt)
	_update_drops(dt)
	_update_gas(dt)
	_update_slowmo(dt)
	_update_tutorial(dt)
	for id in power.update(dt):
		hud.info("%s wore off" % PowerUps.ALL[id].name); sfx.play("pu_end", -6)
	_update_gear(dt)
	_update_revives(dt)
	for q in players: q.economy.mult = 2 if power.active("doublepay") else 1
	hud.set_objective(facility.objective() if tutorial == null else "")
	round_clock += dt
	stats.time += dt
	if boss and (not is_instance_valid(boss) or boss.state == Zombie.State.DEAD): boss = null
	if elite and (not is_instance_valid(elite) or elite.state == Zombie.State.DEAD):
		elite = null
		for z in zombies:   # a second Brute takes over the bar
			if is_instance_valid(z) and z.ztype == "brute" and z.state != Zombie.State.DEAD: elite = z; break
	hud.boss_bar(boss if boss else elite)
	_ambience(dt)

## Distant groans and the round's colour grade (host, solo and joining phone alike).
func _ambience(dt: float) -> void:
	# distant groans from outside the walls
	groan_t -= dt
	if groan_t <= 0.0:
		groan_t = rng.randf_range(7.0, 16.0)
		var a := rng.randf() * TAU
		sfx.play_at(UndeadEntry.groan_sound(rng.randi() % UndeadEntry.VOICES + 1), player.global_position + Vector3(cos(a), 0.5, sin(a)) * 22.0, -10, rng.randf_range(0.7, 0.85))
	tint = move_toward(tint, 0.0, dt * 0.35)
	env.adjustment_saturation = SATURATION - tint * 0.3
	env.fog_light_color = fog_base().lerp(Color(0.35, 0.03, 0.02), tint) if not Rounds.is_special(round) else Color(0.2, 0.03, 0.02)

## v10.34 co-op M2, joining phone: the host runs rounds, spawns, damage and points; this phone draws them,
## moves its own player and sends its hits. Shops, doors and the crate are host-only until stage M3.
func _client_process(dt: float) -> void:
	if over or player == null: return
	_update_prompt()
	_update_grenades(dt)
	_update_gas(dt)
	_update_drops(dt)
	_update_gear(dt)
	for id in power.update(dt):
		hud.info("%s wore off" % PowerUps.ALL[id].name); sfx.play("pu_end", -6)
	round_clock += dt
	stats.time += dt
	if elite == null or not is_instance_valid(elite) or elite.state == Zombie.State.DEAD:
		elite = null
		for z in zombies:
			if is_instance_valid(z) and (z.ztype == "brute" or z.ztype == "warden") and z.state != Zombie.State.DEAD: elite = z; break
	hud.boss_bar(elite)
	_ambience(dt)

## How far above or below your feet something can be and still be used.
const USE_REACH_Y := 2.6

func _update_prompt() -> void:
	current_prompt = ""; current_target = null
	var best := 1e9
	var pp := player.global_position
	_track_area(pp)
	if player.is_downed or is_instance_valid(terminal_menu):   # v10.43: the open terminal hides the use prompt
		if touch: touch.set_use_available(false)
		return
	var fwd := -player.global_basis.z
	var on_client := net_client()
	for it in interactables:
		if on_client and it.net == "host": continue
		var off: Vector3 = it.pos - pp
		if absf(off.y) > USE_REACH_Y: continue   # v10.47: nothing upstairs is used from the floor below it
		off.y = 0
		var d := off.length()
		if d > it.r: continue
		var score := d - fwd.dot(off.normalized()) * 0.8
		if score < best:
			var text: String = it.prompt.call(player)
			if text == "": continue
			best = score; current_prompt = text; current_target = it
	if touch: touch.set_use_available(current_prompt != "")

func player_use(p: Player, just_pressed: bool, repeat_tick: bool) -> void:
	if current_target == null or over or p.is_downed: return   # no shopping from the floor
	if p == player and is_instance_valid(terminal_menu): return   # the terminal's own buttons buy
	var go: bool = repeat_tick if current_target.hold else just_pressed
	if not go: return
	if net_client() and current_target.net == "shared":
		net.send_use(current_target.idx); return   # the host runs it and sends the result back
	var it: Dictionary = current_target
	personal_use(p, func(): it.use.call(p))

## v10.36 co-op M3: run a purchase for this phone's player. On a joining phone the points it spent and what
## it now owns go to the host (the host keeps everyone's points and needs perks and armour for its rules).
func personal_use(p: Player, f: Callable) -> void:
	var before := p.economy.points
	f.call()
	if not net_client() or p != player: return
	var spent := before - p.economy.points
	if spent > 0: net.send_spend(spent)
	net.send_inv(p)

func _update_rounds(dt: float) -> void:
	if not auto_rounds: return
	if intermission > 0.0:
		intermission -= dt
		if intermission <= 0.0:
			round += 1
			round_clock = 0.0
			for q in players: q.economy.on_round_start()
			power.on_round_start()
			_respawn_spectators()
			to_spawn = Coop.zombie_count(Rounds.zombie_count(round), players.size())
			spawn_cd = 1.0
			pact.on_round_start(round)
			boss_pending = Rounds.is_boss(round)
			if boss_pending:
				to_spawn = Rounds.boss_escort(round)
			_round_start_fx()
			brutes_pending = ZombieTypes.brute_count(round)
			if round > 1:
				for q in players: q.equipment.on_round_start()
	elif to_spawn > 0:
		spawn_cd -= dt
		if spawn_cd <= 0.0 and zombies.size() < WaveSequence.max_alive(round):
			var ty := "brute" if brutes_pending > 0 and to_spawn <= Rounds.zombie_count(round) / 2 else WaveSequence.spawn_type(round, ZombieTypes.pick(round, rng.randf()))
			if ty == "brute": brutes_pending -= 1
			if boss_pending and to_spawn <= Rounds.boss_escort(round) - 2: ty = "warden"; boss_pending = false
			var nz := spawn_zombie("", ty)
			if ty == "warden": boss = nz
			if ty == "brute" and elite == null: elite = nz
			to_spawn -= 1
			spawn_cd = WaveSequence.spawn_interval(round)
	elif zombies.size() == 1 and zombies[0].state != Zombie.State.DEAD and not zombies[0].crawler and zombies[0].ztype != WaveSequence.PACK_TYPE:
		zombies[0].make_crawler()   ## the last one of the round drags itself along: time to train/rebuy
	if wants_last_cue(to_spawn, zombies.size(), last_cue_round, round) and intermission <= 0.0 \
			and is_instance_valid(zombies[0]) and zombies[0].state != Zombie.State.DEAD:
		_last_zombie_cue(zombies[0])
	if to_spawn == 0 and zombies.is_empty() and intermission <= 0.0:
		round_times[round] = round_clock
		intermission = Rounds.INTERMISSION
		_round_end_banner()
		if pact.on_round_end(round): _seal_pact()
		_round_end_mood()
		for q in players:
			if _alive(q) and not q.is_downed: q.health = q.max_health

## The look and sound of a round starting (the host's rules decided it; a joining phone plays it too).
func _round_start_fx() -> void:
	var is_boss := Rounds.is_boss(round)
	if is_boss:
		announce("ann_boss_v7"); sfx.play("boss_roar_v7", 0)
	hud.banner(WaveSequence.banner(round), 4.0 if is_boss else (3.5 if Rounds.is_special(round) or ZombieTypes.brute_count(round) > 0 else 3.0), WaveSequence.banner_kind(round))
	if Rounds.is_special(round):
		hud.info(WaveSequence.PACK_HINT, 7.0)
		sfx.play("pack_sting_v104", -2)
	_set_music(_music_for(round))
	cue("round_sting_v10", ROUND_MIX.round_sting_v10, CueQueue.Prio.ROUND)
	sfx.play("round_start_v6", ROUND_MIX.round_start_v6)
	sfx.play("round_start_v104", -4)
	if not is_boss: cue("ann_round_v7", 0, CueQueue.Prio.VOICE, true, ROUND_MIX.ann_round_delay)
	duck_music(5.0)
	sfx.play("rumble", -3); player.add_trauma(0.45)
	if ZombieTypes.brute_count(round) > 0:
		hud.banner("Round %d · BRUTE" % round, 3.5, BannerLook.Kind.DANGER)
		if not elite_hint_shown: elite_hint_shown = true; hud.info(ZombieTypes.BRUTE_HINT, 9.0)
	_apply_atmosphere()
	tint = 1.0
	hud.round_flash(); hud.tally_flip(round); hud.round_slam(round); hud.round_transition(true)

func _round_end_banner() -> void:
	hud.banner("Round %d survived" % round, 3.0, BannerLook.Kind.GOOD)
	hud.info("Round %d complete — restock and rebuild" % round)
	sfx.play("round_end", -7)
	sfx.play("round_end_v6", -1)
	sfx.play("round_end_v104", -3)

func _round_end_mood() -> void:
	duck_music(4.0)
	hud.round_transition(false)
	tint = 0.6

## Window a stuck zombie should re-enter from: the one nearest the player.
func respawn_window_for(z: Zombie) -> WindowBarricade:
	var best: WindowBarricade = z.window; var bd := 1e9
	var ids: Array = facility.active_windows()
	if z.stuck_in_row >= 2 and ids.size() > 1:   # v10.42: stuck again: try another way in
		var others := ids.filter(func(id): return map.windows.get(id) != z.window)
		return map.windows[others[rng.randi() % others.size()]]
	for id in ids:
		var w: WindowBarricade = map.windows[id]
		var d := w.inside_point.distance_to(player.global_position)
		if d < bd: bd = d; best = w
	return best

## v10.6.1: undead already inside the building (chasing, or mid-climb) for the entry gate.
func inside_count() -> int:
	var n := 0
	for z in zombies:
		if is_instance_valid(z) and (z.state == Zombie.State.CHASE or z.state == Zombie.State.VAULT): n += 1
	return n

var _last_archetype := ""
## spec (v10.34 co-op M2, joining phone only): {nid, archetype, round, look_seed, pos} from the host's SPAWN,
## so this phone builds the same zombie. In a Wi-Fi game both phones seed the look rolls with look_seed.
func spawn_zombie(win_id := "", ztype := "walker", spec := {}) -> Zombie:
	var ids := facility.active_windows()
	if win_id == "": win_id = ids[rng.randi() % ids.size()]
	if not map.windows.has(win_id): win_id = map.windows.keys()[0]
	var w: WindowBarricade = map.windows[win_id]
	var look_seed := 0
	if net:
		look_seed = int(spec.get("look_seed", rng.randi()))
		seed(look_seed)
	var z := Zombie.new()
	if spec.has("archetype"):
		z.archetype = spec.archetype
	elif HordeLook.uses_archetype(ztype):
		z.archetype = HordeLook.pick_archetype(_last_archetype, rng.randi())
		_last_archetype = z.archetype
	z.setup(self, w, maxi(int(spec.get("round", round)), 1), ztype)
	type_counts[ztype] = type_counts.get(ztype, 0) + 1
	z.position = spec.pos if spec.has("pos") else w.spawn_point + Vector3(rng.randf_range(-1.5, 1.5), 0, rng.randf_range(-1.5, 1.5))
	if net_client():
		z.puppet = true; z.nid = int(spec.get("nid", 0))
	add_child(z)
	if net: randomize()
	if ztype == "warden": sfx.play_at("boss_roar_v7", w.spawn_point + Vector3.UP * 2, 6)
	if ztype == "brute": sfx.play_at("brute_roar", w.spawn_point + Vector3.UP * 2, 4)
	zombies.append(z)
	if net_host(): net.on_spawned(z, win_id, look_seed)
	return z

# ---------------------------------------------------------------- combat
func _part_of(z: Zombie, y: float) -> String:
	var rel := y - z.global_position.y
	if z.crawler: return "head" if rel > 0.55 else "body"
	return ZombieTypes.hit_part(z.ztype, rel, z.head_y(), Zombie.LEG_Y)   # v10.8: coursers have a low head

func _pay(p: Player, at: Vector3, before: int) -> void:
	var gain := p.economy.points - before
	if gain <= 0: return
	stats.points_earned += gain
	if p == player: fx.points_popup(at, gain); hud.points_pop(gain)   # a teammate's points pop on their own screen

## Can a zombie at `from` reach a player at `to` with a swing? Walls and closed doors (world layer)
## stop melee; furniture boxes do not (a zombie leans over a table).
func melee_clear(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.0, to + Vector3.UP * 1.0, 1, prop_box_rids())
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

var _prop_box_rids: Array[RID] = []
func prop_box_rids() -> Array[RID]:
	if _prop_box_rids.is_empty():
		for b in get_tree().get_nodes_in_group(FacilityMap.PROP_BOX_GROUP): _prop_box_rids.append((b as CollisionObject3D).get_rid())
	return _prop_box_rids

## v7.13: would a bullet from `from` reach zombie z? Uses exactly the hitscan mask and excludes, so
## the sim bot (and anything else that asks) agrees with what bullets actually hit.
func shot_clear(p: Player, from: Vector3, to: Vector3, z: Zombie) -> bool:
	var exclude: Array[RID] = [p.get_rid()]
	exclude.append_array(prop_box_rids())
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | 2 | FacilityMap.SHOT_LAYER, exclude)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	return r.is_empty() or r.collider == z

func hitscan(p: Player, origin: Vector3, dir: Vector3, w: WeaponDef, heard := {}) -> void:
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [p.get_rid()]
	exclude.append_array(prop_box_rids())   # movement-only boxes; bullets use the mesh-accurate twins
	var pierce := w.pierce
	var from := origin
	var end_point := origin + dir * 80.0
	for i in 8:
		var q := PhysicsRayQueryParameters3D.create(from, origin + dir * 80.0, 1 | 2 | FacilityMap.SHOT_LAYER, exclude)
		var r := space.intersect_ray(q)
		if r.is_empty(): break
		end_point = r.position
		if r.collider is Zombie:
			var z: Zombie = r.collider
			var part := _part_of(z, r.position.y)
			var head := part == "head"
			var dmg := int(w.damage * (Perks.head_mult(p.perks) if head else 1.0) * paks.damage_mult())
			var before := p.economy.points
			p.economy.on_hit()
			var was_alive := z.state != Zombie.State.DEAD
			_damage(z, dmg, head, p, part, dir * (3.0 + w.damage * 0.02) * w.kick_mult())
			var killed := was_alive and z.state == Zombie.State.DEAD
			_pay(p, r.position + Vector3.UP * 0.3, before)
			var armored := ZombieTypes.is_heavy(z.ztype) and not head and not z.exposed
			hud.hitmarker(killed, head, armored)
			var wisp := z.ztype == "wisp"
			if Sfx.first_layer(heard, "impact"):
				sfx.play("hit_tick_v6", -13, 1.2 if head else 1.0)
				if armored or wisp:
					sfx.play_at("impact_metal", r.position, -7)
				else:
					sfx.play_at("thwack", r.position, -5)
			if head and not wisp and Sfx.first_layer(heard, "head"):
				sfx.play("headshot_pop", -6 if killed else -9)
			if killed and Sfx.first_layer(heard, "kill"):
				sfx.play("kill_confirm", -12)
			if killed and not wisp and not armored and Sfx.first_layer(heard, "gore"):
				sfx.play("gore", -10)
			# v7.12 fix: throttle mist for very fast guns so it can't stack into dark blobs
			var now_ms := Time.get_ticks_msec()
			if w.fire_interval >= 0.09 or now_ms - _blood_ms >= 120:
				_blood_ms = now_ms
				if wisp: fx.sparks(r.position, -dir, WispModel.GLOW, 8, 0.18, 4.0)
				else: fx.blood_hit(r.position, dir)
			if w.splash > 0.0: _splash(p, r.position, w, z)
			if not net_client(): _alt_ammo(p, z, w, dmg, killed)
			if pierce > 0:
				pierce -= 1; exclude.append(z.get_rid()); from = r.position; continue
			break
		else:
			var col: Object = r.collider
			if col and col.has_meta("fuse"):
				_shoot_fuse(p, col)
			if col and col.has_meta("crack"):
				crack_hit(p, float(w.damage), r.position)
			var n: Vector3 = r.normal
			if OS.get_environment("VOZ_BLOB_LOG") != "" and r.position.distance_to(from) < 1.5:
				print("BLOBHIT ", (col as Node).get_path() if col is Node else col, " d=", r.position.distance_to(from), " from=", from)
			fx.bullet_hole(r.position, n, w.weight >= 1.2)
			if randf() < 0.6: sfx.play_at(GunFeel.impact_sound(false, false, col is StaticBody3D and n.y < 0.5), r.position, -8, randf_range(0.85, 1.15))
			if w.splash > 0.0: _splash(p, r.position, w, null)
			break
	var m: Node3D = p.vm.muzzle if p.vm and p.vm.muzzle else null
	_tracer(m.global_position if m else origin, end_point, w)

## Damage to a zombie. v10.34: on a joining phone the hit goes to the host, which owns zombie health; this
## phone only flashes the body (the kill, if it is one, comes back from the host).
func _damage(z: Zombie, dmg: int, head: bool, p: Player, part: String, force: Vector3, knife := false) -> void:
	if net_client():
		var fl := (NetCodec.H_HEAD if head else 0) | (NetCodec.H_KNIFE if knife else 0) | (NetCodec.H_EXPLOSIVE if z.explosive_hit else 0)
		if p == player: net.send_hit(z.nid, dmg, part, fl, force)
		z.flash_t = CombatLook.HIT_FLASH_TIME
		if fx: fx.flesh_flash(z.global_position + Vector3.UP * (1.55 if head else 1.1), force)
		return
	z.take_damage(dmg, head, p, part, force, knife)

func _shoot_fuse(p: Player, col: Object) -> void:
	var id: String = col.get_meta("fuse")
	var res := resonance.shoot(id, facility.power_on)
	if res == "":
		if not facility.power_on: hud.info("Something hums... it needs power")
		return
	map.fuse_lit(id)
	sfx.play("egg_fuse", -2)
	hud.info("Resonance fuse %d / %d" % [resonance.found(), Resonance.FUSES.size()])
	if res == "complete":
		sfx.play("egg_complete")
		hud.banner("THE BLACKWATER SIGNAL", 4.0, BannerLook.Kind.DANGER)
		p.economy.points += Resonance.REWARD_POINTS
		fx.popup(p.global_position + Vector3.UP * 2.0 - p.global_basis.z * 2.0, "+%d" % Resonance.REWARD_POINTS, Color(0.6, 0.9, 1.0))
		if not p.weapon().is_maxed():
			var up := p.weapon().upgraded_version()
			if up: p.loadout.replace_current(up); p.apply_reload_perk(); hud.info("Free overcharge: %s" % up.display_name())

func knife_target(p: Player, reach: float) -> Zombie:
	var best: Zombie = null; var bd := reach
	var fwd := -p.cam.global_basis.z; fwd.y = 0; fwd = fwd.normalized()
	for z in zombies:
		if not is_instance_valid(z) or z.state == Zombie.State.DEAD: continue
		var off: Vector3 = z.global_position - p.global_position; off.y = 0
		var d := off.length()
		if d < bd and (d < 0.6 or fwd.dot(off / d) > 0.5):
			bd = d; best = z
	return best

func melee(p: Player) -> void:
	var fwd := -p.cam.global_basis.z; fwd.y = 0; fwd = fwd.normalized()
	if not annex.revealed:   # v7.12: knifing the cracked panel
		var off := HiddenRoom.CRACK_POS - p.global_position; off.y = 0
		if off.length() < Equipment.KNIFE_RANGE_M + 1.0 and fwd.dot(off.normalized()) > 0.4:
			crack_hit(p, HiddenRoom.MELEE_DAMAGE, HiddenRoom.CRACK_POS + Vector3(0, 0, 0.3)); sfx.play("knife_hit", -4, 0.7)
	var best := knife_target(p, Equipment.KNIFE_RANGE_M + 0.4)
	if best == null: return
	var before := p.economy.points
	p.economy.on_hit()
	var was_alive := best.state != Zombie.State.DEAD
	_damage(best, Equipment.KNIFE_DAMAGE, false, p, "body", fwd * 3.0, true)
	_pay(p, best.global_position + Vector3.UP * 1.6, before)
	hud.hitmarker(was_alive and best.state == Zombie.State.DEAD)
	sfx.play("knife_hit", -2, randf_range(0.9, 1.1))
	fx.blood_hit(best.global_position + Vector3.UP * 1.2, fwd)
	p.add_trauma(0.12)

func throw_grenade(p: Player, from: Vector3, vel: Vector3) -> void:
	var b := RigidBody3D.new()
	b.collision_layer = 0; b.collision_mask = 1
	b.mass = 0.4; b.continuous_cd = true
	var pm := PhysicsMaterial.new(); pm.bounce = 0.35; pm.friction = 0.8; b.physics_material_override = pm
	var cs := CollisionShape3D.new(); var sh := SphereShape3D.new(); sh.radius = 0.07; cs.shape = sh; b.add_child(cs)
	b.add_child(ModelLib.prop("grenade", 0.13, false, false))
	b.contact_monitor = true; b.max_contacts_reported = 1
	b.body_entered.connect(func(_n): if b.linear_velocity.length() > 2.0: sfx.play_at("grenade_bounce", b.global_position, -6))
	add_child(b); b.global_position = from; b.linear_velocity = vel
	b.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
	grenades.append({body = b, t = Equipment.GRENADE_FUSE, owner = p})

func _update_grenades(dt: float) -> void:
	for g in grenades.duplicate():
		g.t -= dt
		if g.t > 0.0: continue
		grenades.erase(g)
		var b: RigidBody3D = g.body
		var at := b.global_position
		b.queue_free()
		explode(g.owner, at, Equipment.GRENADE_RADIUS_M, Equipment.grenade_damage(maxi(round, 1)))

func explode(p: Player, at: Vector3, radius: float, dmg: int) -> void:
	fx.explosion(at, radius)
	if not annex.revealed and at.distance_to(HiddenRoom.CRACK_POS) < radius + 1.0: crack_hit(p, float(dmg) * 2.0, at)
	sfx.play_at("explosion", at, 2)
	for z in zombies.duplicate():
		if not is_instance_valid(z) or z.state == Zombie.State.DEAD: continue
		var d: float = (z.global_position + Vector3.UP * 0.9).distance_to(at)
		if d > radius: continue
		var before := p.economy.points
		var dirv: Vector3 = (z.global_position - at); dirv.y = 0
		z.explosive_hit = true
		_damage(z, int(dmg * Equipment.grenade_falloff(d / radius * Equipment.GRENADE_RADIUS_M)), false, p, "legs" if d < radius * 0.5 else "body", dirv.normalized() * 8.0 + Vector3.UP * 4.0)
		if is_instance_valid(z) and z.state != Zombie.State.DEAD: z.explosive_hit = false
		_pay(p, z.global_position + Vector3.UP * 1.8, before)
	var pd := player.global_position.distance_to(at)
	player.add_trauma(clampf(1.2 - pd / (radius * 3.0), 0.0, 0.9))

func _splash(p: Player, at: Vector3, w: WeaponDef, skip) -> void:
	var r := w.splash_m()
	for z in zombies.duplicate():
		if z == skip or not is_instance_valid(z) or z.state == Zombie.State.DEAD: continue
		if (z.global_position + Vector3.UP).distance_to(at) < r + 0.5:
			_damage(z, w.damage / 2, false, p, "body", Vector3.ZERO)
	var sp := _fx_sphere(at, r, Color(0.3, 1.0, 0.8, 0.5)); sp.scale = Vector3.ONE * 0.2

func _fx_sphere(at: Vector3, radius: float, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = radius; sm.height = radius * 2
	sm.radial_segments = 8; sm.rings = 4
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.mesh = sm; mi.material_override = m; add_child(mi); mi.global_position = at
	var tw := create_tween(); tw.tween_property(mi, "scale", Vector3.ONE, 0.15); tw.tween_property(m, "albedo_color:a", 0.0, 0.2)
	tw.tween_callback(mi.queue_free)
	return mi

var _blood_ms := 0

func _impact(at: Vector3, c: Color) -> void:
	_fx_sphere(at, 0.06, c)

func _tracer(a: Vector3, b: Vector3, w: WeaponDef) -> void:
	var mi := MeshInstance3D.new(); var im := ImmediateMesh.new(); mi.mesh = im
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.35, 1.0, 0.6, 0.95) if w.id == Weapons.ALIEN else (Color(1, 0.85, 0.5, 0.6) if w.tier == 0 else Color(0.8, 0.5, 1, 0.8))
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	im.surface_begin(Mesh.PRIMITIVE_LINES, m); im.surface_add_vertex(a); im.surface_add_vertex(b); im.surface_end()
	add_child(mi)
	get_tree().create_timer(0.04).timeout.connect(mi.queue_free)

func on_zombie_killed(z: Zombie, p: Player, headshot: bool, knife := false) -> void:
	if net_client():   # v10.34: the host counted, paid and rolled drops; this phone shows it
		zombies.erase(z); kills += 1; stats.kills = kills
		if headshot: stats.headshots += 1
		paks.on_kill(headshot)   # v10.38: kills keep a running Upgrade Pak going here as on the host
		if z.ztype == "brute": stats.elites += 1
		if p == player:
			hud.kill_feed(headshot); hud.hitmarker(true, headshot, false); sfx.play("kill_confirm", -10)
		return
	zombies.erase(z)
	kills += 1
	stats.kills = kills
	if headshot: stats.headshots += 1
	if z.ztype == "warden":
		stats.bosses += 1; hud.banner("THE WARDEN FALLS", 3.5, BannerLook.Kind.GOOD); announce("ann_sealed_v7")
	if z.ztype == "brute":
		stats.elites += 1
		hud.banner("BRUTE DOWN  ·  +%d" % (ZombieTypes.ALL.brute.points * (p.economy.mult if p else 1)), 2.5, BannerLook.Kind.GOOD)
	if pact.on_kill(z.global_position.distance_to(WonderQuest.STONE)):
		hud.banner("The Pact Stone is sated", 2.5, BannerLook.Kind.GOOD); sfx.play_at("pact_step_v7", WonderQuest.STONE, 0); announce("ann_pact_v7")
		quest_nodes.stone_step(pact.step, false)
	# v7.13 Upgrade Paks: kills feed the running pak; rare pak / gadget drops
	var pak_add := paks.on_kill(headshot)
	if pak_add > 0.0:
		hud.gear.extended(pak_add); sfx.play("pak_extend_v13", -8, randf_range(0.97, 1.05))
	if not _outside_map(z) and z.window:
		var pk := paks.roll(rng)
		if pk != "": spawn_gear_drop("pak", pk, z.global_position)
		elif rng.randf() < Backpack.DROP_CHANCE: spawn_gear_drop("gadget", Backpack.GADGETS.keys()[rng.randi_range(0, 2)], z.global_position)
	var pu := power.roll(rng)
	var pack_end := to_spawn == 0 and zombies.is_empty() and WaveSequence.is_special(round)
	var forced := WaveSequence.PACK_DROP if pack_end else ZombieTypes.guaranteed_drop(z.ztype)
	if forced != "": _spawn_drop(forced, z.global_position)
	elif pu != "" and z.window and not _outside_map(z): _spawn_drop(pu, z.global_position)
	if ZombieTypes.ALL[z.ztype].points > 0 and p:
		p.economy.points += ZombieTypes.ALL[z.ztype].points * p.economy.mult
		stats.points_earned += ZombieTypes.ALL[z.ztype].points * p.economy.mult
	# last kill of the round: brief slow-motion
	if to_spawn == 0 and zombies.is_empty() and round >= 1 and not headless_sim() and net == null:
		slowmo_t = 1.1; Engine.time_scale = 0.3; sfx.play("slowmo", -2)
	if p:
		var before := p.economy.points
		p.economy.on_kill(headshot, knife)
		_pay(p, z.global_position + Vector3.UP * 2.0, before)
		hud.kill_feed(headshot)
	if rng.randf() < ArmorState.DROP_CHANCE:
		_drop_armor(z.global_position)

## v10 elite hooks (called by Zombie): the first slam explains itself.
func on_elite_slam_start(_z: Zombie) -> void:
	if not slam_hint_shown:
		slam_hint_shown = true; hud.info("SLAM incoming  ·  get out of the red ring", 5.0)

func on_elite_slam_land(_z: Zombie, hit_player: bool) -> void:
	if not hit_player: hud.info("Brute is winded  ·  its armour is down, hit it anywhere", 4.0)

## Which room the player is in; announces a room the first time it is entered.
var seen_areas := {"intake": true}
func _track_area(pp: Vector3) -> void:
	var a := Facility.area_at(pp.x, pp.z)
	if a == "" or a == cur_area: return
	cur_area = a
	if not seen_areas.has(a):
		seen_areas[a] = true
		hud.area_callout(Facility.AREA_NAMES[a], Facility.DISTRICTS[Facility.district_of(a)].name)

## v10 escalating atmosphere: the haze thickens and warms toward a dull red as the rounds climb.
## Purely cosmetic and capped, so late rounds stay readable.
static func atmosphere01(r: int) -> float: return clampf((r - 1) / 14.0, 0.0, 1.0)
func _apply_atmosphere() -> void:
	if env == null: return
	var k := atmosphere01(round)
	env.fog_density = DuskLook.fog_density(k)
	env.ambient_light_energy = (AMBIENT_ON if facility.power_on else AMBIENT_OFF) * DuskLook.AMBIENT_SCALE * lerpf(1.0, 0.86, k)

func fog_base() -> Color:
	return BASE_FOG.lerp(Color(0.39, 0.205, 0.145), atmosphere01(round) * 0.82)

func headless_sim() -> bool:
	return DisplayServer.get_name() == "headless"

func _update_slowmo(dt: float) -> void:
	if slowmo_t <= 0.0: return
	slowmo_t -= dt / maxf(Engine.time_scale, 0.05)   # real seconds
	Engine.time_scale = 1.0 if slowmo_t <= 0.0 else lerpf(1.0, 0.3, clampf(slowmo_t / 0.6, 0.0, 1.0))

## Bloater gas: a lingering green cloud that hurts while the player stands in it.
func gas_cloud(at: Vector3) -> void:
	var root := Node3D.new(); add_child(root); root.global_position = Vector3(at.x, maxf(at.y, 0.0) + 0.7, at.z)
	var p := CPUParticles3D.new(); p.amount = maxi(6, int(30 * fx.particle_scale)); p.lifetime = 2.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = ZombieTypes.BLOATER_RADIUS * 0.6
	p.gravity = Vector3(0, 0.15, 0); p.initial_velocity_max = 0.3; p.scale_amount_min = 2.0; p.scale_amount_max = 3.4
	var qm := QuadMesh.new(); qm.size = Vector2.ONE
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = fx._soft_tex; m.albedo_color = Color(0.45, 0.8, 0.15, 0.34); m.vertex_color_use_as_albedo = true
	qm.material = m; p.mesh = qm
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.add_point(0.3, Color(1, 1, 1, 1)); g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = g
	root.add_child(p)
	var l := OmniLight3D.new(); l.light_color = Color(0.5, 1.0, 0.2); l.light_energy = 1.1; l.omni_range = 5.0; l.position.y = 0.4
	root.add_child(l)
	gas_clouds.append({node = root, pos = root.global_position, life = ZombieTypes.GAS_TIME, tick = 0.0})

func _update_gas(dt: float) -> void:
	for g in gas_clouds.duplicate():
		g.life -= dt
		if g.life <= 0.0:
			(g.node as Node3D).queue_free(); gas_clouds.erase(g); continue
		if g.life < 1.0: ((g.node as Node3D).get_child(0) as CPUParticles3D).emitting = false
		var inside := []
		for q in players:
			if not _alive(q): continue
			var off: Vector3 = q.global_position - g.pos; off.y = 0
			if off.length() < ZombieTypes.BLOATER_RADIUS * 0.85: inside.append(q)
		if inside.is_empty(): continue
		g.tick -= dt
		if g.tick <= 0.0:
			g.tick = 0.5
			for q in inside:
				q.take_damage(int(ZombieTypes.GAS_DPS * 0.5), g.pos)
				if q == player: hud.gas_flash()

func _drop_armor(at: Vector3) -> void:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.4, 0.5, 0.15)
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.2, 1.0, 0.4)
	m.emission_enabled = true; m.emission = Color(0.2, 1.0, 0.4); m.emission_energy_multiplier = 2.0
	mi.mesh = bm; mi.material_override = m; add_child(mi); mi.global_position = at + Vector3.UP * 0.6
	pickups.append({node = mi, life = 20.0})

func _update_pickups(dt: float) -> void:
	for pk in pickups.duplicate():
		pk.life -= dt
		var n: MeshInstance3D = pk.node
		n.rotation.y += dt * 2.0
		if pk.life <= 0.0:
			n.queue_free(); pickups.erase(pk); continue
		for q in players:
			if not _alive(q): continue
			var off: Vector3 = n.global_position - q.global_position; off.y = 0
			if off.length() < 1.0 and not q.armor.is_full():
				q.armor.add(ArmorState.PACKS.light.armor)
				if q == player: hud.info("+%d armor" % ArmorState.PACKS.light.armor); sfx.play("buy", -6)
				n.queue_free(); pickups.erase(pk)
				break

func _outside_map(z: Zombie) -> bool:
	return z.state == Zombie.State.RISE or z.state == Zombie.State.TO_WINDOW or z.state == Zombie.State.TEAR

# ---------------------------------------------------------------- power-ups
var _next_did := 1
func _spawn_drop(id: String, at: Vector3, did := 0) -> void:
	if did == 0:
		did = _next_did; _next_did = _next_did % 65535 + 1
		if net_host(): net.send_drop(did, id, at)   # v10.36: the joining phone sees it too
	var d: Dictionary = PowerUps.ALL[id]
	var root := Node3D.new(); add_child(root); root.global_position = at + Vector3.UP * 0.9
	var mi := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.22; tm.outer_radius = 0.32
	var m := StandardMaterial3D.new(); m.albedo_color = d.color; m.emission_enabled = true; m.emission = d.color
	m.emission_energy_multiplier = 3.0; mi.mesh = tm; mi.material_override = m; mi.rotation.x = PI / 2; root.add_child(mi)
	var icon := Label3D.new(); icon.text = PowerUps.ICONS[id]; icon.font_size = 96; icon.pixel_size = 0.004
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED; icon.modulate = d.color; icon.outline_size = 18; root.add_child(icon)
	var gl := OmniLight3D.new(); gl.light_color = d.color; gl.light_energy = 1.5; gl.omni_range = 3.0; root.add_child(gl)
	var pc := DropLook.pillar_color(id, d.color)
	gl.light_color = pc; m.albedo_color = pc; m.emission = pc
	if DropLook.enabled:   # v10.11 coloured core + soft glow + floor ring, unshaded additive, no HDR boost
		for part in [["DropBeam", DropLook.BEAM_RADIUS], ["DropGlow", DropLook.GLOW_RADIUS]]:
			var bm := MeshInstance3D.new(); bm.name = part[0]; var cm := CylinderMesh.new()
			cm.top_radius = part[1] * 0.5; cm.bottom_radius = part[1]; cm.height = DropLook.BEAM_HEIGHT
			bm.mesh = cm; bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bmat := StandardMaterial3D.new(); bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			bmat.cull_mode = BaseMaterial3D.CULL_DISABLED; bmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			bmat.albedo_color = Color(pc.r, pc.g, pc.b, 0.0); bm.material_override = bmat
			root.add_child(bm); bm.scale = Vector3(1, 0.01, 1); bm.position.y = -0.9
		var rg := MeshInstance3D.new(); rg.name = "DropRing"; var tr := TorusMesh.new()
		tr.inner_radius = DropLook.RING_RADIUS - 0.04; tr.outer_radius = DropLook.RING_RADIUS; rg.mesh = tr; rg.position.y = -0.86
		rg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rm.albedo_color = Color(pc.r, pc.g, pc.b, DropLook.RING_ALPHA); rg.material_override = rm; root.add_child(rg)
	drops.append({node = root, id = id, life = PowerUps.PICKUP_LIFE, did = did})
	sfx.play_at("pu_spawn", root.global_position, -2)

func _update_drops(dt: float) -> void:
	for d in drops.duplicate():
		d.life -= dt
		var n: Node3D = d.node
		n.rotation.y += dt * 2.5
		var age: float = PowerUps.PICKUP_LIFE - d.life
		for nm in ["DropBeam", "DropGlow"]:   # v10.11: pillar rises out of the floor and brightens (core strong, glow soft)
			var bm = n.get_node_or_null(nm)
			if bm == null: continue
			var bh := DropLook.beam_height(age)
			(bm as MeshInstance3D).scale.y = maxf(bh / DropLook.BEAM_HEIGHT, 0.01)
			(bm as MeshInstance3D).position.y = -0.9 + bh * 0.5
			var bmat := (bm as MeshInstance3D).material_override as StandardMaterial3D
			bmat.albedo_color.a = DropLook.beam_alpha(age, DropLook.BEAM_ALPHA if nm == "DropBeam" else DropLook.GLOW_ALPHA)
		var ring = n.get_node_or_null("DropRing")
		if ring != null: (ring as MeshInstance3D).scale = Vector3.ONE * DropLook.ring_scale(age)
		n.position.y += sin(Time.get_ticks_msec() * 0.004) * dt * 0.15
		n.visible = d.life > 6.0 or fmod(d.life, 0.4) > 0.15   # blink before it vanishes
		if d.life <= 0.0:
			n.queue_free(); drops.erase(d)
			if net_host(): net.send_pickup(d.did, "")
			continue
		if net_client(): continue   # v10.36: the host decides who picks it up
		for q in players:
			if not _alive(q) or q.is_downed: continue
			var off: Vector3 = n.global_position - q.global_position; off.y = 0
			if off.length() < 1.2:
				if fx: fx.pickup_burst(n.global_position, DropLook.pillar_color(d.id, PowerUps.ALL[d.id].color))
				n.queue_free(); drops.erase(d); collect_power(d.id)
				if net_host(): net.send_pickup(d.did, d.id)
				break

## v7.11 announcer call-out for each drop (original formant-synth voice, tools/gen_audio_v11.py).
const PICKUP_CALLOUTS := {"restock": "ann_pu_restock_v11", "onetouch": "ann_pu_onetouch_v11",
	"doublepay": "ann_pu_doublepay_v11", "blackout": "ann_pu_blackout_v11", "handyman": "ann_pu_handyman_v11"}
## v7.11 round-start mix (dB): the v7.10 sting leads, the old drone/bell bed sits well under it,
## and the announcer waits until the sting's hit has passed.
const ROUND_MIX := {"round_sting_v10": -1.0, "round_start_v6": -13.0, "ann_round_delay": 2.2}
var last_cue_round := -1
## v7.11 last zombie of the round: music drops out, a heartbeat cue plays and the straggler gets a red glow.
func _last_zombie_cue(z: Zombie) -> void:
	last_cue_round = round
	sfx.play("last_zombie_v11", -2)
	if music:
		var tw := create_tween(); tw.tween_property(music, "volume_db", -60.0, 1.2)
	z.mark_last()
	hud.info("Last one...")
static func wants_last_cue(to_spawn_left: int, alive: int, cue_round: int, cur_round: int) -> bool:
	return to_spawn_left == 0 and alive == 1 and cue_round != cur_round and cur_round >= 1
func collect_power(id: String) -> void:
	var d: Dictionary = PowerUps.ALL[id]
	power.activate(id)
	hud.banner(d.name, 2.5, BannerLook.Kind.GOOD); hud.info(d.desc)
	sfx.play("pu_" + id, 2)
	cue("pu_grab_v11", -4, CueQueue.Prio.STINGER)
	cue(PICKUP_CALLOUTS[id], 0, CueQueue.Prio.VOICE, true, 0.35)   # v7.11 call-out, v7.12 queued
	hud.pickup_flash(d.color)
	tint = maxf(tint, 0.3)
	match id:
		"restock":   # v11.0: power-ups reach every player
			for q in players:
				if not _alive(q): continue
				for s in q.loadout.slots: s.refill()
				q.equipment.grenades = Equipment.GRENADE_MAX
		"blackout":
			for z in zombies.duplicate():
				if is_instance_valid(z) and z.state != Zombie.State.DEAD:
					z.take_damage(z.hp + 1, false, null, "body", Vector3.UP * 3.0)
			for q in players: q.economy.earn(PowerUps.BLACKOUT_POINTS)
			player.add_trauma(0.6); fx.explosion(player.global_position + Vector3.UP * 3.0, 2.0)
		"handyman":
			for w in map.windows.values(): w.bar.repair_all(); w.refresh()
			for q in players: q.economy.earn(PowerUps.HANDYMAN_POINTS)
			sfx.play("plank_place")

# ---------------------------------------------------------------- last stand
func on_player_downed(p: Player) -> void:
	if net_client():   # v10.34: the host decided it; this phone shows it (game over comes from the host)
		if p != player: return
		downs += 1; stats.downs = downs
		sfx.play("downed", 0); tint = 1.0
		hud.banner("DOWN", 1.8, BannerLook.Kind.STAND)
		hud.info("Hold on: a teammate can revive you")
		return
	if coop() and p != player:   # a teammate went down: no banner on your screen, a call-out instead
		downs += 1; stats.downs = downs
		hud.info("Teammate down: hold USE next to them to revive")
		sfx.play_at("downed", p.global_position + Vector3.UP, -2)
		if _team_out(): _game_over()
		return
	downs += 1
	stats.downs = downs
	pact.on_down()
	announce("ann_laststand_v7", 0.6)
	sfx.play("downed", 0)
	tint = 1.0
	if p.last_stand.will_revive:
		hud.banner("DOWN", 1.8, BannerLook.Kind.STAND)
	else:
		hud.banner("LAST STAND", 1.8, BannerLook.Kind.STAND)
	if coop():
		if standing_teammates(p) > 0 and not p.last_stand.will_revive: hud.info("Hold on: a teammate can revive you")
		if _team_out(): _game_over()

func on_player_revived(p: Player) -> void:
	if p == player: hud.banner("Back on your feet", 2.0, BannerLook.Kind.GOOD); sfx.play("perk", -4)
	else: hud.info("Teammate back up")
	# clear space so you're not swarmed the instant you rise
	for z in zombies:
		if is_instance_valid(z) and z.global_position.distance_to(p.global_position) < 3.0:
			z.push((z.global_position - p.global_position).normalized() * 12.0)

func on_player_bled_out(p: Player) -> void:
	if over or net_client(): return
	if coop():
		p.start_spectating(); coop_bleedouts += 1
		if p == player: hud.banner("Bled out: back next round", 2.5, BannerLook.Kind.DANGER)
		else: hud.info("Teammate bled out: back next round")
		if not _team_out(): return
	_game_over()

func _game_over() -> void:
	if over: return
	over = true
	if net_host(): net.on_game_over()
	Engine.time_scale = 1.0; slowmo_t = 0.0
	stats.power = facility.power_on; stats.districts = facility.districts_open()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.banner("", 0)
	stats.parts = quest.count(); stats.pact = pact.done
	var run := {"round": round, "kills": kills, "points": stats.points_earned, "headshots": stats.headshots, "elites": stats.elites}
	var prev := high.load_best().duplicate()
	var is_best := high.submit(run)
	hud.show_game_over(round, kills, stats, prev, is_best, high.records, high.new_round, high.new_score, high.totals)
	announce("ann_gameover_v7", 0.4)
	if is_best: announce("ann_highscore_v7", 2.6)
	sfx.play("round_end", 0, 0.7)

## Voice-like announcer sting (synthesised) with the music ducked under it.
## v7.12 prioritised 2D cue: see CueQueue (voices wait their turn, lesser cues duck under bigger ones).
var cues := CueQueue.new()
func cue(id: String, db: float, prio: int, voice := false, delay := 0.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0 + delay
	var st := sfx.stream(id)
	var dur := st.get_length() if st else 1.0
	var r := cues.request(prio, now, dur, voice)
	var total: float = delay + r.delay
	var vol: float = db + r.db_offset
	if total <= 0.0:
		sfx.play(id, vol); if voice: duck_music(2.5)
		return
	get_tree().create_timer(total, true, false, true).timeout.connect(func():
		sfx.play(id, vol); if voice: duck_music(2.5))
func announce(id: String, delay := 0.0) -> void:
	if delay <= 0.0:
		sfx.play(id, 0); duck_music(2.5); return
	get_tree().create_timer(delay, true, false, true).timeout.connect(func(): sfx.play(id, 0); duck_music(2.5))

## Forge alternate ammo: chance per hit to burn, arc or freeze.
func _alt_ammo(p: Player, z: Zombie, w: WeaponDef, dmg: int, killed: bool) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if not AltAmmo.procs(w.alt_ammo, rng.randf(), now - float(alt_last.get(w.id, -99.0))): return
	alt_last[w.id] = now
	var at := z.global_position + Vector3.UP * 1.2
	match w.alt_ammo:
		AltAmmo.FIRE:
			sfx.play_at("alt_fire_v7", at, -2)
			if not killed: z.apply_status(AltAmmo.FIRE, dmg, p)
			fx.sparks(at, Vector3.UP, AltAmmo.COLORS[AltAmmo.FIRE], 16, 0.5, 3.0)
		AltAmmo.FREEZE:
			sfx.play_at("alt_freeze_v7", at, -2)
			if not killed: z.apply_status(AltAmmo.FREEZE, dmg, p)
			fx.sparks(at, Vector3.UP, AltAmmo.COLORS[AltAmmo.FREEZE], 14, 0.5, 2.0)
		AltAmmo.SHOCK:
			sfx.play_at("alt_shock_v7", at, -1)
			var n := 0
			for o in zombies.duplicate():
				if n >= AltAmmo.CHAIN_TARGETS: break
				if o == z or not is_instance_valid(o) or o.state == Zombie.State.DEAD: continue
				if o.global_position.distance_to(z.global_position) > AltAmmo.CHAIN_RANGE: continue
				var to: Vector3 = o.global_position + Vector3.UP * 1.2
				_arc(at, to)
				o.apply_status(AltAmmo.SHOCK, dmg, p)
				o.take_damage(AltAmmo.chain_damage(dmg), false, p)
				n += 1
			if not killed: z.apply_status(AltAmmo.SHOCK, dmg, p)
			fx.sparks(at, Vector3.UP, AltAmmo.COLORS[AltAmmo.SHOCK], 12, 0.3, 4.0)

func _arc(a: Vector3, b: Vector3) -> void:
	var mi := MeshInstance3D.new(); var im := ImmediateMesh.new(); mi.mesh = im
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = AltAmmo.COLORS[AltAmmo.SHOCK]
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, m)
	for i in 9:
		var f := i / 8.0
		var j := Vector3(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25)) if i > 0 and i < 8 else Vector3.ZERO
		im.surface_add_vertex(a.lerp(b, f) + j)
	im.surface_end(); add_child(mi)
	get_tree().create_timer(0.12).timeout.connect(mi.queue_free)

# ---------------------------------------------------------------- wonder weapon quest + Pact Stone
func collect_part(p: Player, part: String) -> void:
	if not quest.collect(part): return
	quest_nodes.part_taken(part)
	sfx.play("part_pickup_v7", -2); announce("ann_part_v7", 0.3)
	hud.banner("%s found  ·  %d / 3" % [WonderQuest.PART_NAMES[part], quest.count()], 2.5, BannerLook.Kind.GOOD)

func use_bench(p: Player) -> void:
	if quest.build():
		quest_nodes.bench_built(); sfx.play_at("wonder_build_v7", WonderQuest.BENCH + Vector3.UP, 0)
		announce("ann_built_v7", 1.2); hud.banner("The Gloam Harp is assembled", 3.0, BannerLook.Kind.GOOD); p.add_trauma(0.3)
	elif quest.built and not quest.taken and _gun_busy(p):
		return
	elif quest.take():
		quest_nodes.bench_taken()
		var w := Weapons.make(Weapons.QUEST_WONDER)
		p.loadout.give(w); p.apply_reload_perk()
		if p.net_driven and net_host(): net.send_give(p.net_id, w.id)   # v10.38: the Harp goes to that phone
		else: sfx.play("buy", -4); hud.info("Got the Gloam Harp!")
	elif not quest.has_all():
		_deny("Find the missing parts")

func use_pact(p: Player) -> void:
	var step := pact.current()
	if step == "awaken" or step == "tithe":
		if not pact.pay(p.economy): _deny("Not enough points"); return
		sfx.play_at("pact_step_v7", WonderQuest.STONE, 0); announce("ann_pact_v7", 0.5)
		hud.banner("Pact Stone: %s" % PactStone.STEP_TEXT[pact.current()], 2.5, BannerLook.Kind.INFO)
		quest_nodes.stone_step(pact.step, false); p.add_trauma(0.25)
	elif step != "":
		hud.info(pact.prompt())

func _seal_pact() -> void:
	quest_nodes.stone_step(pact.step, true)
	hud.banner("PACT SEALED", 4.0, BannerLook.Kind.GOOD); announce("ann_sealed_v7", 0.8)
	for q in players:   # v10.38: every player in the match is rewarded (it was the local player only)
		if not is_instance_valid(q) or q.spectating: continue
		q.economy.points += PactStone.REWARD_POINTS
		for s in q.loadout.slots: s.refill()
		if q.net_driven and net_host(): net.send_give(q.net_id, "*refill")
		for id in ["ironhide", "quickhand", "marksman", "lazarus"]:
			if not q.perks.has(id) and Perks.ALL.has(id):
				q.perks[id] = true; q.set_max_health_from_perks(); q.apply_reload_perk()
				if q.net_driven and net_host(): net.send_give(q.net_id, "*perk:" + id)
				elif q == player: hud.info("The stone grants %s" % Perks.ALL[id].name)
				break

func bark(text: String) -> void:
	hud.bark(text)
	if text == Barks.RELOAD: character_line("reload")
	elif text == Barks.DANGER: character_line("danger")

func character_line(event: String) -> void:
	var duration := sfx.speak(player.char_id, event)
	if duration > 0.0: duck_music(duration)

# ---------------------------------------------------------------- abilities
func use_ability(p: Player) -> void:
	if p.local: character_line("ability")
	match p.cdef.ability:
		"bass_drop":
			var dmg := Characters.bass_damage(maxi(round, 1))
			for z in zombies.duplicate():
				var off: Vector3 = z.global_position - p.global_position; off.y = 0
				if off.length() > Characters.BASS_RADIUS_M: continue
				if z.state == Zombie.State.CHASE and off.length() > 0.01:
					z.push(off.normalized() * Characters.BASS_KNOCKBACK_M * 6.0)
				_damage(z, dmg, false, p, "body", off.normalized() * 6.0)
			_fx_sphere(p.global_position + Vector3.UP, Characters.BASS_RADIUS_M, Color(0.5, 0.3, 1.0, 0.35))
			sfx.play("bass_drop")
			hud.info("%s!" % p.cdef.ability_name)
		"fortify":
			if net_client():   # v10.38: the host owns the boards (and pays for them)
				net.send_effect(NetCodec.Fx.FORTIFY, p.global_position)
				sfx.play("plank_place"); hud.info("%s!" % p.cdef.ability_name)
			else:
				var total := _fortify(p)
				if total == 0:
					hud.info("Nothing to repair"); return
				sfx.play("plank_place")
				hud.info("%s: +%d planks" % [p.cdef.ability_name, total])
	p.ability_cd = p.cdef.ability_cooldown
	p.add_trauma(0.4)

## Fortify: every window fully boarded, paid as repairs to the player who used it. Returns boards added.
func _fortify(p: Player) -> int:
	var total := 0
	for w in map.windows.values(): total += w.bar.repair_all(); w.refresh()
	if total > 0: p.economy.on_repair(total)
	return total

# ---------------------------------------------------------------- interactions
func _deny(msg: String) -> void:
	hud.info(msg); sfx.play("deny", -6)

func _update_tutorial(dt: float) -> void:
	_tut_frames += 1
	if _tut_frames == 3 and allow_tutorial and not settings.tutorial_done and DisplayServer.get_name() != "headless":
		tutorial = Tutorial.new(); hud.show_tutorial(true)
	if tutorial == null: return
	var pos := player.global_position
	if _tut_last != Vector3.INF: tutorial.event("move", Vector2(pos.x - _tut_last.x, pos.z - _tut_last.z).length())
	_tut_last = pos
	tutorial.update(dt)
	hud.set_tutorial(tutorial.prompt())
	if tutorial.done(): end_tutorial()

func end_tutorial() -> void:
	if tutorial: tutorial.skip()
	tutorial = null
	hud.show_tutorial(false)
	if not settings.tutorial_done:
		settings.tutorial_done = true; save_settings(settings)

func repair_window(p: Player, w: WindowBarricade) -> void:
	var before := w.bar.planks()
	var n := w.bar.repair_planks(p.cdef.repair_planks_per_use)
	if n > 0 and tutorial: tutorial.event("rebuild")
	if n > 0:
		if p.economy.on_repair(n, p.cdef.repair_points_mult) == 0 and p.economy.repair_earned >= Economy.REPAIR_CAP_PER_ROUND:
			hud.info("Repair points maxed this round")
		sfx.play_at("plank_place", w.center(), -2)
		# v7.7 repair feel: each new plank slams in, kicks dust + splinters, and jolts the camera a touch
		for i in range(before, before + n):
			var hit := w.slam_plank(i)
			get_tree().create_timer(WindowBarricade.SLAM_TIME).timeout.connect(func():
				if is_instance_valid(w):
					fx.splinters(hit); fx.dirt_burst(hit); sfx.play_at("plank_place", hit, -8, randf_range(0.8, 0.95))
					for np: Vector3 in w.nail_points(i): fx.nail_glint(np, w.inside_normal())
					fx.rebuild_burst(hit, w.inside_normal())   # v10.7 cyan spark line along the new board
					sfx.play_at("hammer_v105", hit, -6, randf_range(0.92, 1.08)))
		w.refresh()   # v10.6: after the slams, so boards fly back from the debris pile first
		if p and is_instance_valid(p): p.add_trauma(0.07)

func buy_door(p: Player, id: String) -> void:
	if facility.open_doors.get(id, false): return
	if not p.economy.can_afford(Facility.DOORS[id].cost): _deny_cost(p, Facility.DOORS[id].cost); return
	var err := facility.buy_door(id, p.economy)
	if err != "": _deny(err); return
	sfx.play("door"); sfx.play("buy", -6)
	sfx.play("door_open_v6", -2)
	player.add_trauma(0.25)
	map.open_door(id)
	hud.info("%s opened" % Facility.DOORS[id].label)

## v10 power objective: each hold tick is one pull on the generator's starter; the last one starts it.
func crank_prompt(_p: Player) -> String:
	if facility.power_on: return ""
	return "Hold to pull the main breaker  %d/%d" % [facility.cranks, Facility.POWER_CRANKS]

func crank_power(lever: Node3D) -> void:
	if facility.power_on: return
	var done := facility.crank_power()
	sfx.play("lever_pull", -2, 0.9 + 0.05 * facility.cranks); sfx.play("rumble", -12, 1.4 + 0.2 * facility.cranks)   # v10.45: a real lever
	player.add_trauma(0.1)
	if is_instance_valid(lever): lever.rotation.x = 0.6 - 1.2 * float(facility.cranks) / Facility.POWER_CRANKS
	if done: _power_restored(lever)
	else: hud.info("The breaker is giving...  %d/%d" % [facility.cranks, Facility.POWER_CRANKS])

func throw_power(lever: Node3D) -> void:
	if not facility.throw_power(): return
	facility.cranks = Facility.POWER_CRANKS
	_power_restored(lever)

func _power_restored(lever: Node3D) -> void:
	stats.power = true
	hud.info("Overcharge Forge and tonic machines are online", 6.0)
	map.power_beacon(true)
	map.power_payoff()
	lever.rotation.x = -0.6
	var wave: float = map.power_cascade(lever.global_position if lever.is_inside_tree() else player.global_position)
	sfx.play("power_on")
	hud.banner("Power restored", 3.0, BannerLook.Kind.GOOD)
	hud.power_flash()
	var g := create_tween(); g.tween_interval(wave * 0.5); g.tween_callback(func(): player.add_trauma(0.35))
	_apply_atmosphere()
	if player.flashlight: player.flashlight.shadow_enabled = flashlight_shadows()
	player.add_trauma(0.3)

func perk_prompt(p: Player, id: String) -> String:
	var d: Dictionary = Perks.ALL[id]
	if not facility.power_on: return "%s — no power (pull the main breaker in Hollis Auto Repair)" % d.name
	if p.perks.get(id, false) == true: return ""
	if id == "lazarus" and int(p.perks.get("_lazarus_buys", 0)) >= Perks.LAZARUS_MAX: return "%s — sold out" % d.name
	return price_text(p.economy.points, "%s (%s)" % [d.name, d.desc], d.cost)

func buy_perk(p: Player, id: String) -> void:
	if facility.power_on and not p.perks.get(id, false) and not p.economy.can_afford(Perks.ALL[id].cost): _deny_cost(p, Perks.ALL[id].cost); return
	var err := Perks.buy(id, p.perks, p.economy, facility.power_on)
	if err != "": _deny(err); return
	sfx.play("perk")
	p.vm.drink(Perks.ALL[id].color)
	if id == "ironhide": p.set_max_health_from_perks()
	if id == "quickhand" or id == "holster": p.apply_reload_perk()
	if id == "fleetfoot": p.stamina = p.stamina_max()
	hud.info("%s active — %s" % [Perks.ALL[id].name, Perks.ALL[id].desc], 4.0)

func forge_prompt(p: Player) -> String:
	if forge_busy > 0.0: return ""
	if not facility.power_on: return "%s — no power (pull the main breaker in Hollis Auto Repair)" % OverchargeForge.NAME
	var c := forge.cost_for(p.weapon())
	if c < 0: return "%s — %s is fully upgraded" % [OverchargeForge.NAME, p.weapon().display_name()]
	return price_text(p.economy.points, "Upgrade %s to Mk.%d" % [p.weapon().name, p.weapon().tier + 2], c)

func use_forge(p: Player) -> void:
	if not facility.power_on: _deny("Power required — pull the main breaker in Hollis Auto Repair"); return
	if forge_busy > 0.0: return
	var up := forge.upgrade(p.weapon(), p.economy)
	if up == null:
		if p.weapon().is_maxed(): _deny("Already fully upgraded")
		else: _deny_cost(p, forge.cost_for(p.weapon()))
		return
	# the forge swallows the gun for ~5 s, then hands back the overcharged version
	forge_busy = OverchargeForge.FORGE_TIME
	var held: Ammo = p.loadout.ammo()
	held.reload_left = 0.0; held.locked = true   # can't fire, reload or swap-cancel it while it's in the machine
	sfx.play("forge"); sfx.play("forge_jingle", -5); announce("ann_forge_v7", 0.4); hud.info("%s working..." % OverchargeForge.NAME)
	map.forge_working(OverchargeForge.FORGE_TIME)
	var tw := create_tween(); tw.tween_property(self, "forge_busy", 0.0, OverchargeForge.FORGE_TIME)
	tw.tween_callback(func():
		# the gun comes back into the slot it left, even if the player went down in the meantime
		# (last stand swaps in a temporary loadout; the real one is parked in saved_loadout)
		var home: Loadout = p.saved_loadout if p.is_downed and p.saved_loadout else p.loadout
		if held in home.slots: held.swap(up)
		else: home.give(up)
		p.apply_reload_perk()
		sfx.play("forge_done", 0)
		hud.banner(up.display_name() + ("  ·  " + AltAmmo.NAMES[up.alt_ammo] if up.alt_ammo != "" else ""), 2.5, BannerLook.Kind.INFO))

## True (and says why) while the gun in hand is inside the Forge: it cannot be traded away.
func _gun_busy(p: Player) -> bool:
	if not p.ammo().locked: return false
	_deny("Your weapon is still in the %s" % OverchargeForge.NAME)
	return true

func _owned_ids(p: Player) -> Array:
	var ids := []
	for s in p.loadout.slots: ids.append(s.weapon.id)
	return ids

func crate_prompt(p: Player) -> String:
	match crate_node.state:
		CrateNode.State.ROLLING: return ""
		CrateNode.State.READY: return "Take %s (%ds)" % [Weapons.make(crate_node.result).name, ceili(crate_node.t)]
	return price_text(p.economy.points, "Mystery Crate (random weapon, replaces the gun in hand)" if p.loadout.slots.size() >= p.loadout.max_slots else "Mystery Crate (random weapon)", crate.cost)

func use_crate(p: Player) -> void:
	match crate_node.state:
		CrateNode.State.IDLE:
			var id := crate.buy(p.economy, rng, _owned_ids(p))
			if id == "": _deny_cost(p, crate.cost); return
			crate_node.roller = p
			crate_node.start(id); sfx.play_at("crate", crate_node.global_position + Vector3.UP)
			sfx.play_at("crate_jingle", crate_node.global_position + Vector3.UP, -4)
			if crate_mover.on_roll(rng): crate_node.move_after = true
		CrateNode.State.READY:
			if _gun_busy(p): return
			if Weapons.make(crate_node.result) == null: crate_node.take(); return   # never grant an unknown weapon
			var w := Weapons.make(crate_node.take())
			p.loadout.give(w); p.apply_reload_perk()
			if p.net_driven and net_host(): net.send_give(p.net_id, w.id)   # v10.36: it goes to that phone
			else: hud.info("Got %s!" % w.name); sfx.play("buy", -6)

func wall_prompt(p: Player, id: String) -> String:
	var i := p.loadout.has(id)
	if i >= 0:
		if p.loadout.slots[i].is_full(): return ""
		return price_text(p.economy.points, "Refill %s ammo" % p.loadout.slots[i].weapon.display_name(), Weapons.ammo_price(id) * (5 if p.loadout.slots[i].weapon.tier > 0 else 1))
	return price_text(p.economy.points, "Buy %s" % Weapons.make(id).name, Weapons.WALL_PRICES[id])

func buy_wall(p: Player, id: String) -> void:
	var i := p.loadout.has(id)
	if i >= 0:
		var a: Ammo = p.loadout.slots[i]
		if a.is_full(): return
		var ac: int = Weapons.ammo_price(id) * (5 if a.weapon.tier > 0 else 1)
		if not p.economy.spend(ac): _deny_cost(p, ac); return
		a.refill(); sfx.play("buy", -4); hud.info("Ammo refilled"); return
	if _gun_busy(p): return
	if not p.economy.spend(Weapons.WALL_PRICES[id]): _deny_cost(p, Weapons.WALL_PRICES[id]); return
	p.loadout.give(Weapons.make(id)); p.apply_reload_perk()
	if tutorial: tutorial.event("buy")
	sfx.play("buy", -4); hud.info("Bought %s" % Weapons.make(id).name)

## ---- v7.12 Sealed Annex ----
var crack_hinted := false
func crack_hit(p: Player, dmg: float, at: Vector3) -> void:
	if annex.hit(dmg):
		reveal_annex(); return
	if annex.revealed: return
	fx.dirt_burst(at)
	if not crack_hinted and annex.damage01() > 0.15:
		crack_hinted = true; hud.info("The wall is giving way...")

func reveal_annex() -> void:
	annex.revealed = true
	map.reveal_annex()
	var cp := HiddenRoom.CRACK_POS
	for i in 7: fx.dirt_burst(cp + Vector3(randf_range(-1.0, 1.0), randf_range(-1.2, 1.4), randf_range(-0.2, 0.6)))
	fx.splinters(cp)
	sfx.play_at("rumble", cp, 2)
	cue("hidden_reveal_v12", 0.0, CueQueue.Prio.STINGER)
	duck_music(3.0)
	if player: player.add_trauma(0.7)
	hud.banner(HiddenRoom.NAME.to_upper(), 3.0, BannerLook.Kind.INFO)
	hud.info("A hidden vault! Armor, a Rift Bench and something alive...")

func vault_prompt(p: Player) -> String:
	if not annex.revealed: return ""
	var c := p.armor.next_tier_cost()
	if c < 0: return "Vault Plating: maxed"
	return "%s (cap %d, -%d%% dmg): %d" % [ArmorState.TIERS[p.armor.tier].name, ArmorState.TIERS[p.armor.tier].cap, int(ArmorState.TIERS[p.armor.tier].resist * 100), c]

func use_vault(p: Player) -> void:
	if not annex.revealed: return
	if p.armor.next_tier_cost() < 0: _deny("Plating maxed"); return
	if not p.armor.buy_tier(p.economy): _deny("Not enough points"); return
	sfx.play("buy", -4); sfx.play("armor_hit_v12", -2, 0.7); hud.banner(ArmorState.TIERS[p.armor.tier - 1].name, 2.0, BannerLook.Kind.INFO)

func rift_prompt(p: Player) -> String:
	if not annex.revealed: return ""
	var c := RiftBench.cost_for(p.weapon())
	return "%s: %s" % [RiftBench.NAME, "only first overcharge - use the Forge" if c < 0 else "-> Mk.2  %d" % c]

func use_rift(p: Player) -> void:
	if not annex.revealed or _gun_busy(p): return
	var up := RiftBench.upgrade(p.weapon(), p.economy)
	if up == null: _deny("Already overcharged" if p.weapon().tier >= 1 else "Not enough points"); return
	var held: Ammo = p.loadout.slots[p.loadout.current]
	held.swap(up); p.apply_reload_perk()
	sfx.play("forge_done", 0); hud.banner(up.display_name(), 2.5, BannerLook.Kind.INFO)

func reaper_prompt(p: Player) -> String:
	if not annex.revealed: return ""
	if p.loadout.has(Weapons.ALIEN) >= 0: return "Hive Reaper ammo: %d" % Weapons.ALIEN_AMMO
	return "Hive Reaper (500 drum): %d" % Weapons.ALIEN_PRICE

func buy_reaper(p: Player) -> void:
	if not annex.revealed: return
	var i := p.loadout.has(Weapons.ALIEN)
	if i >= 0:
		var a: Ammo = p.loadout.slots[i]
		if a.is_full(): return
		if not p.economy.spend(Weapons.ALIEN_AMMO): _deny("Not enough points"); return
		a.refill(); sfx.play("buy", -4); hud.info("Drum regrown"); return
	if _gun_busy(p): return
	if not p.economy.spend(Weapons.ALIEN_PRICE): _deny_cost(p, Weapons.ALIEN_PRICE); return
	p.loadout.give(Weapons.make(Weapons.ALIEN)); p.apply_reload_perk()
	sfx.play("buy", -4); sfx.play("reload_reaper_v12", -2); hud.banner("HIVE REAPER", 2.5, BannerLook.Kind.INFO)

func buy_armor(p: Player, pack_id: String) -> void:
	if p.armor.is_full(): _deny("Armor full"); return
	if not p.armor.buy(pack_id, p.economy): _deny("Not enough points"); return
	sfx.play("buy", -4); hud.info("%s equipped" % ArmorState.PACKS[pack_id].name)

## Called by the crate once its "overloaded" animation finishes.
func relocate_crate() -> void:
	if net_client(): return   # v10.36: the host picks the new spot; it arrives with the world state
	_move_crate_to(crate_mover.relocate(rng))

func _move_crate_to(i: int) -> void:
	crate_mover.current = i
	var spot: Array = map.crate_spots[i]
	map.move_crate(spot[0], spot[1])
	crate_it.pos = spot[0] + Vector3(0, 1.0, 0) + Vector3(sin(spot[1]), 0, cos(spot[1])) * 1.0
	sfx.play_at("crate_move", spot[0] + Vector3.UP, 0)
	hud.info("The Mystery Crate moved: %s" % spot[2])

func restart() -> void: get_tree().paused = false; Engine.time_scale = 1.0; restart_requested.emit()
func to_menu() -> void: get_tree().paused = false; Engine.time_scale = 1.0; exit_to_menu.emit()
func _exit_tree() -> void: Engine.time_scale = 1.0   # a match can never leave slow motion behind

## v10 pause screen: what the player currently has and what it does, in plain lines.
func status_lines() -> Array:
	var out := []
	var obj := facility.objective()
	out.append("OBJECTIVE  ·  %s" % (obj if obj != "" else "Survive — every district is open and the power is on"))
	out.append("Round %d  ·  %d kills  ·  %d headshots  ·  %d points" % [round, kills, stats.headshots, player.economy.points])
	for s in player.loadout.slots:
		var w: WeaponDef = s.weapon
		out.append("%s  ·  %d damage%s  ·  %d-round magazine%s" % [w.display_name(), w.damage, (" x %d pellets" % w.pellets) if w.pellets > 1 else "", w.mag_size,
			("  ·  Forge Mk.%d" % (w.tier + 1)) if w.tier > 0 else ""])
	var tonics := Perks.effect_lines(player.perks)
	if tonics.is_empty(): out.append("No tonics yet — the machines need power (currently %s)" % ("on" if facility.power_on else "off"))
	else: out.append_array(tonics)
	for id in power.timers: out.append("%s — %s  (%ds left)" % [PowerUps.ALL[id].name, PowerUps.ALL[id].desc, ceili(power.timers[id])])
	if paks.active(): out.append("%s — %s  (%ds left, kills add time)" % [UpgradePaks.ALL[paks.id].name, UpgradePaks.ALL[paks.id].desc, ceili(paks.time_left)])
	if player.armor.value > 0: out.append("Armor %d" % int(player.armor.value))
	return out

# ---------------------------------------------------------------- v7.13 upgrade paks + backpack gadgets
var _next_gid := 1
func spawn_gear_drop(kind: String, id: String, at: Vector3, gid := 0) -> void:
	if gid == 0:
		gid = _next_gid; _next_gid = _next_gid % 65535 + 1
		if net_host(): net.send_gear_drop(gid, kind, id, at)   # v10.38: the joining phone sees it too
	var d: Dictionary = UpgradePaks.ALL[id] if kind == "pak" else Backpack.GADGETS[id]
	var root := Node3D.new(); add_child(root); root.global_position = at + Vector3.UP * 0.9
	var mi := MeshInstance3D.new()
	var m := StandardMaterial3D.new(); m.albedo_color = d.color; m.emission_enabled = true; m.emission = d.color; m.emission_energy_multiplier = 2.5
	if kind == "pak":
		var cm := CylinderMesh.new(); cm.top_radius = 0.12; cm.bottom_radius = 0.12; cm.height = 0.42; mi.mesh = cm   # canister
	else:
		var bm := BoxMesh.new(); bm.size = Vector3(0.36, 0.26, 0.36); mi.mesh = bm   # gadget case
	mi.material_override = m; root.add_child(mi)
	var icon := Label3D.new(); icon.text = d.icon; icon.font_size = 80; icon.pixel_size = 0.004; icon.position.y = 0.45
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED; icon.modulate = d.color; icon.outline_size = 14; root.add_child(icon)
	var gl := OmniLight3D.new(); gl.light_color = d.color; gl.light_energy = 1.2; gl.omni_range = 2.5; root.add_child(gl)
	gear_drops.append({node = root, kind = kind, id = id, life = PowerUps.PICKUP_LIFE, gid = gid}); _stat("drop:" + kind)
	sfx.play_at("pu_spawn", root.global_position, -6, 1.3)

func activate_pak(id: String) -> void:
	var d: Dictionary = UpgradePaks.ALL[id]
	paks.activate(id); _pak_warn_s = -1; _stat("pak:" + id)
	hud.banner(d.name, 2.0, BannerLook.Kind.GOOD); hud.info("%s · kills add time" % d.desc); hud.pickup_flash(d.color)
	sfx.play("pak_on_v13", 0)

## Puts a gadget in the player's backpack; false (and "Bag full") when there is no room.
func give_gadget(p: Player, id: String) -> bool:
	if p.backpack.add(id) < 0:
		hud.info("Bag full"); sfx.play("bag_full_v13", -4); return false
	hud.info("+ %s" % Backpack.GADGETS[id].name); sfx.play("gadget_pickup_v13", -2)
	return true

var gear_stats := {}   ## v7.14: {"sentry": n, "aegis": n, "pulse": n, "pak:<id>": n, "locker": n} for sim reports
func _stat(k: String) -> void: gear_stats[k] = int(gear_stats.get(k, 0)) + 1

func use_gadget(p: Player, slot := -1) -> void:
	if p.is_downed: return
	var i := slot if slot >= 0 else (p.backpack.selected if not p.backpack.slots[p.backpack.selected].is_empty() else p.backpack.first_filled())
	var id := p.backpack.use(i)
	if id == "": hud.info("Backpack empty"); sfx.play("deny", -12); return
	_stat(id)
	var fwd := -p.cam.global_basis.z; fwd.y = 0; fwd = fwd.normalized()
	match id:
		"sentry": deploy_sentry(p.global_position + fwd * 2.6)
		"aegis":
			raise_dome(p.global_position)
			if net_client(): net.send_effect(NetCodec.Fx.AEGIS, p.global_position)   # v10.46: the host runs the real dome
		"pulse":
			emp_blast(p.global_position + fwd * 3.0)
			if net_client(): net.send_effect(NetCodec.Fx.PULSE, p.global_position + fwd * 3.0)   # v10.38: stuns the host's zombies

func deploy_sentry(at: Vector3) -> Dictionary:
	# v7.14: bigger, readable pod (SentryModel): tripod, armoured twin-barrel head, status bar, beacon, ring
	var parts := SentryModel.build()
	var root: Node3D = parts.root
	add_child(root); root.global_position = Vector3(at.x, 0.0, at.z)
	var e := {node = root, s = Backpack.Sentry.new(), head = parts.head, parts = parts, t = 0.0}
	sentries.append(e)
	sfx.play_at("turret_deploy_v13", root.global_position, 0)
	return e

## v10.46 Haven Dome (replaces the Aegis Bubble; gadget id "aegis"). raise_dome puts one down where the player
## stands. On the host (and solo) it keeps zombies out, stops all damage to anyone inside and heals them; a
## joining phone shows its own dome and the host runs the real one from its EFFECT. The host also sends its
## domes to the joining phones so everyone sees every dome.
var domes: Array = []   ## each {d: HavenDome, node: Node3D, mat: ShaderMaterial}

func raise_dome(at: Vector3, tell := true) -> Dictionary:
	for e in domes:   # the same dome arriving twice (a joining phone's own, then the host's copy of it)
		if HavenDome.flat(e.d.at, at) < 0.6 and e.d.time_left > HavenDome.TIME - 1.0: return e
	var d := HavenDome.new(Vector3(at.x, at.y, at.z))
	var root := Node3D.new(); root.name = "HavenDome"; add_child(root); root.global_position = Vector3(at.x, at.y, at.z)
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = HavenDome.RADIUS; sm.height = HavenDome.RADIUS * 2.0
	sm.radial_segments = 32; sm.rings = 16; mi.mesh = sm
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/haven_dome.gdshader"); mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi)
	var ring := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = HavenDome.RADIUS - 0.06; tm.outer_radius = HavenDome.RADIUS
	ring.mesh = tm; ring.scale = Vector3(1, 0.3, 1); ring.position.y = 0.03
	var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rm.albedo_color = Color(0.45, 1.0, 0.7)
	ring.material_override = rm; root.add_child(ring)
	var l := OmniLight3D.new(); l.light_color = Color(0.4, 1.0, 0.65); l.light_energy = 1.4; l.omni_range = HavenDome.RADIUS + 1.5
	l.position.y = 1.6; l.shadow_enabled = false; root.add_child(l)
	var e := {d = d, node = root, mat = mat, light = l, zap = 0.0}
	domes.append(e)
	if sfx: sfx.play_at("shield_up_v13", at + Vector3.UP, 2)
	if hud: hud.pickup_flash(Color(0.35, 1.0, 0.65))
	if tell and net_host(): net.send_effect_to_all(NetCodec.Fx.AEGIS, at)
	return e

## True while p stands under a dome (nothing hurts them there).
func in_dome(pos: Vector3) -> bool:
	for e in domes:
		if e.d.covers(pos): return true
	return false

## Seconds left on the dome over pos (0 when none).
func dome_left(pos: Vector3) -> float:
	var best := 0.0
	for e in domes:
		if e.d.covers(pos): best = maxf(best, e.d.time_left)
	return best

func _update_domes(dt: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for e in domes.duplicate():
		var d: HavenDome = e.d
		var ended := d.update(dt)
		var a := d.alpha(t)
		(e.mat as ShaderMaterial).set_shader_parameter("strength", a)
		e.light.light_energy = 1.4 * a
		if ended:
			if sfx: sfx.play_at("shield_down_v13", d.at + Vector3.UP, -2)
			# it gives way with a shove: undead waiting at its edge stagger back, so whoever sheltered in it
			# gets a moment to break out instead of stepping straight into the crowd
			if not net_client():
				for z in zombies:
					if is_instance_valid(z) and z.state == Zombie.State.CHASE and HavenDome.flat(z.global_position, d.at) < HavenDome.RADIUS + HavenDome.SHOVE:
						z.emp_stun(HavenDome.SHOVE_STUN, HavenDome.SHOVE_SLOW)
						# v10.47: and thrown outward, so the ring that built up round it opens a path out
						var out := Vector3(z.global_position.x - d.at.x, 0.0, z.global_position.z - d.at.z)
						z.knock += (out.normalized() if out.length() > 0.05 else Vector3.RIGHT) * HavenDome.SHOVE_PUSH
			e.node.queue_free(); domes.erase(e); continue
		if net_client(): continue   # the host keeps zombies out and heals; this phone only shows the dome
		for q in players:
			if is_instance_valid(q) and not q.is_downed and not q.spectating and d.covers(q.global_position):
				q.health = minf(q.max_health, q.health + HavenDome.HEAL * dt)
		e.zap += dt
		var zap: bool = e.zap >= HavenDome.ZAP_EVERY
		if zap: e.zap = 0.0
		var zapped := 0
		for z in zombies.duplicate():
			if not is_instance_valid(z) or z.state == Zombie.State.DEAD: continue
			if z.state != Zombie.State.CHASE: continue
			var to := d.push_out(z.global_position)
			if to != z.global_position: z.global_position = to
			if zap and HavenDome.flat(z.global_position, d.at) < HavenDome.RADIUS + HavenDome.BODY + HavenDome.ZAP_REACH and absf(z.global_position.y - d.at.y) < 2.6:
				var out := Vector3(z.global_position.x - d.at.x, 0.0, z.global_position.z - d.at.z).normalized()
				z.knock += out * HavenDome.ZAP_PUSH
				if fx: fx.sparks(z.global_position + Vector3.UP * 1.1, -out, Color(0.45, 1.0, 0.7), 6, 0.2, 3.0)
				z.take_damage(maxi(1, int(Rounds.zombie_health(round) * HavenDome.ZAP_FRAC)), false, null, "body", out * 2.0)
				zapped += 1
		if zapped > 0 and sfx: sfx.play_at("alt_shock_v7", d.at + Vector3.UP * 1.5, -8, 1.3)

## Damage after the Haven Dome: nothing reaches a player who stands under one.
func aegis_filter(d: float, p = null) -> float:
	var who = p if p != null else player
	if d > 0.0 and who != null and in_dome(who.global_position):
		return 0.0
	return d

## EMP: zombies within PULSE_RADIUS are stunned, then slowed. Returns how many were hit.
func emp_blast(at: Vector3) -> int:
	var n := 0
	for z in zombies:
		if not is_instance_valid(z) or z.state == Zombie.State.DEAD: continue
		if Backpack.in_pulse(at, z.global_position):
			z.emp_stun(Backpack.PULSE_STUN, Backpack.PULSE_SLOW); n += 1
	if sfx: sfx.play_at("emp_burst_v13", at + Vector3.UP, 2)
	if fx:
		for i in 24:
			var a := TAU * i / 24.0
			fx.sparks(at + Vector3(cos(a), 0.2, sin(a)) * randf_range(0.5, Backpack.PULSE_RADIUS), Vector3.UP, Color(0.35, 0.6, 1.0), 6, 0.35, 3.0)
	_emp_ring(at)
	return n

func _emp_ring(at: Vector3) -> void:
	var mi := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.9; tm.outer_radius = 1.0; mi.mesh = tm
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.45, 0.7, 1.0, 0.85); mi.material_override = m; add_child(mi); mi.global_position = at + Vector3.UP * 0.3
	var l := OmniLight3D.new(); l.light_color = Color(0.4, 0.65, 1.0); l.light_energy = 4.0; l.omni_range = Backpack.PULSE_RADIUS; mi.add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * Backpack.PULSE_RADIUS, 0.45)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.6)
	tw.tween_property(l, "light_energy", 0.0, 0.6)
	tw.chain().tween_callback(mi.queue_free)

func _update_gear(dt: float) -> void:
	var ended := paks.update(dt)
	if ended != "":
		hud.info("%s wore off" % UpgradePaks.ALL[ended].name); sfx.play("pak_off_v13", -2)
	elif paks.warning():
		var sec := ceili(paks.time_left)
		if sec != _pak_warn_s: _pak_warn_s = sec; sfx.play("pak_warn_v13", -6)
	_update_domes(dt)
	for e in sentries.duplicate(): _tick_sentry(e, dt)
	for d in gear_drops.duplicate():
		d.life -= dt
		var n: Node3D = d.node
		n.rotation.y += dt * 2.0
		n.visible = d.life > 6.0 or fmod(d.life, 0.4) > 0.15
		if d.life <= 0.0:
			n.queue_free(); gear_drops.erase(d)
			if net_host(): net.send_gear_pickup(int(d.get("gid", 0)), NetCodec.NO_PLAYER)
			continue
		if net_client(): continue   # v10.38: the host decides who picks it up
		var taker: Player = null
		for q in players:
			if not _alive(q) or q.is_downed: continue
			var off: Vector3 = n.global_position - q.global_position; off.y = 0
			if off.length() >= 1.2: continue
			if d.kind == "pak" or give_gadget(q, d.id): taker = q; break
		if taker == null: continue   # nobody close (or every close bag is full): leave it on the floor
		if d.kind == "pak": activate_pak(d.id)
		else: _stat("pickup:gadget")
		n.queue_free(); gear_drops.erase(d)
		if net_host(): net.send_gear_pickup(int(d.get("gid", 0)), taker.net_id)

func _tick_sentry(e: Dictionary, dt: float) -> void:
	var st: Backpack.Sentry = e.s
	var ready := st.update(dt)
	var root: Node3D = e.node
	if not st.alive():
		sfx.play_at("turret_off_v13", root.global_position, -2)
		root.queue_free(); sentries.erase(e); return
	e.t = float(e.get("t", 0.0)) + dt
	if e.has("parts"): SentryModel.update_visuals(e.parts, st, e.t)
	var best: Zombie = null; var bd := Backpack.SENTRY_RANGE
	var muzzle := root.global_position + Vector3.UP * SentryModel.HEAD_Y
	for z in zombies:
		if not is_instance_valid(z) or z.state != Zombie.State.CHASE: continue
		var d: float = z.global_position.distance_to(root.global_position)
		if d < bd: bd = d; best = z
	if best == null: return
	var aim := best.global_position + Vector3.UP * 1.2
	var head: Node3D = e.head
	head.look_at(Vector3(aim.x, head.global_position.y, aim.z), Vector3.UP)
	if not ready: return
	var q := PhysicsRayQueryParameters3D.create(muzzle, aim, 1 | 2 | FacilityMap.SHOT_LAYER, prop_box_rids())
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and r.collider != best: return
	st.fire()
	_damage(best, Backpack.SENTRY_DAMAGE, false, player, "body", (aim - muzzle).normalized() * 2.0)
	sfx.play_at("turret_shot_v13", muzzle, -6, randf_range(0.95, 1.08))
	if fx: fx.sparks(muzzle + (aim - muzzle).normalized() * 0.5, (aim - muzzle).normalized(), Color(1, 0.7, 0.3), 5, 0.12, 4.0)
	_tracer(muzzle, aim, Weapons.make("rifle"))

## v10.43: the Victor-Net terminal replaces the Tech Locker and the armour racks. USE opens a buy wheel on
## this phone; each buy runs through personal_use so a joining phone pays the host as before.
var terminal_menu: TerminalMenu = null

func terminal_prompt(p: Player) -> String:
	if is_instance_valid(terminal_menu): return ""
	return "Use the %s — gadgets, armour, upgrades" % Terminal.NAME

func open_terminal(p: Player, at: Vector3) -> void:
	if p != player or is_instance_valid(terminal_menu) or over: return
	if touch: touch.reset()
	terminal_menu = TerminalMenu.new(); terminal_menu.game = self; terminal_menu.player = p; terminal_menu.at = at
	terminal_menu.closed.connect(_terminal_closed)
	hud.add_child(terminal_menu)
	if not touch.visible: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	sfx.play("buy", -12, 1.4)

func _terminal_closed() -> void:
	terminal_menu = null
	if touch: touch.reset()
	if not touch.visible and not paused and not over: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func terminal_buy(p: Player, id: String) -> void:
	personal_use(p, func(): _terminal_buy(p, id))

func _terminal_buy(p: Player, id: String) -> void:
	if id.begins_with("gadget:"):
		var g := id.trim_prefix("gadget:")
		if p.backpack.is_full_for(g): hud.info("Bag full"); sfx.play("bag_full_v13", -4); return
		if not p.economy.spend(Terminal.GADGET_PRICE): _deny_cost(p, Terminal.GADGET_PRICE); return
		_stat("locker")
		give_gadget(p, g)
	elif id.begins_with("armor:"):
		buy_armor(p, id.trim_prefix("armor:"))
	elif id == "plating":
		if not facility.power_on: _deny("Needs power"); return
		if p.armor.next_tier_cost() < 0: _deny("Plating maxed"); return
		if not p.armor.buy_tier(p.economy): _deny_cost(p, p.armor.next_tier_cost()); return
		sfx.play("buy", -4); sfx.play("armor_hit_v12", -2, 0.7); hud.banner(ArmorState.TIERS[p.armor.tier - 1].name, 2.0, BannerLook.Kind.INFO)
