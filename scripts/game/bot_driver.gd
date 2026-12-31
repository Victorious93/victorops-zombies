class_name BotDriver
extends Node
## Headless playtest bot (sim only, `-- --sim=10`). Stays in the start room like a round-1 player:
## aims at the nearest zombie's head, fires, knifes anything in reach, backs off when crowded,
## reloads, and between rounds spends points on wall guns / ammo / perks. Prints a per-round report.

var game: Game
var max_rounds := 10
var started_ms := 0
var log_lines: Array[String] = []
var last_round := 0
var hits_taken := 0
var prev_health := 100.0
var t := 0.0
var gadget_cd := 0.0
const ROUND_STALL := 600.0   ## v10.9: a round longer than this in GAME time is a stall (exit 3), independent of box load
const HEARTBEAT := 30.0      ## v10.9: progress line every 30 s of game time, for the progress-based watchdog
var round_t := 0.0
var hb_t := 0.0
var stalled := false
## v11.0 co-op M1 (`--sim=10 --players=2`): one driver per bot. The lead drives the local player and owns the
## report; a teammate driver drives its own Player, shops with its own points and revives downed teammates.
var pl: Player = null
var lead := true
func me() -> Player: return pl if pl != null else game.player

## v10.9: the sim runs on the fixed physics step (--fixed-fps 60), so rounds cost game time, not wall time.
static func stalled_round(game_secs: float) -> bool:
	return game_secs > ROUND_STALL
## v10.6.1 per-round instrumentation (prints "[inst]" lines; no effect on play)
var inst := {}
var was_downed := false
var inst_round_hits := 0
var prev_states := {}      ## zombie instance id -> last seen state (to spot VAULT -> CHASE landings)
var landings: Array = []   ## [time, window id] this round
## v7.14 gear rules (pure, tested in test_v7_14): which gadget to use right now, "" for none.
const AEGIS_HEALTH := 60.0
const SENTRY_CROWD := 2       ## chasers within SENTRY_NEAR
const SENTRY_NEAR := 10.0
const PULSE_CROWD := 2        ## zombies within PULSE_NEAR
const PULSE_NEAR := 6.5      ## = Backpack.PULSE_RADIUS
const PICKUP_RANGE := 14.0    ## walks to a floor drop this close...
const PICKUP_SAFE := 4.0      ## ...only while no zombie is within this
const LOCKER_SPARE := 600     ## keeps this many points after a Tech Locker buy
static func pick_gadget(bag: Dictionary, health: float, near_25: int, within_5: int, chasing_10: int, aegis_up: bool, sentries: int) -> String:
	if bag.get("aegis", 0) > 0 and not aegis_up and ((health < AEGIS_HEALTH and near_25 >= 1) or near_25 >= 2): return "aegis"
	if bag.get("pulse", 0) > 0 and within_5 >= PULSE_CROWD: return "pulse"
	if bag.get("sentry", 0) > 0 and sentries == 0 and chasing_10 >= SENTRY_CROWD: return "sentry"
	return ""
static func want_pickup(drop_dist: float, nearest_zombie: float) -> bool:
	return drop_dist <= PICKUP_RANGE and nearest_zombie > PICKUP_SAFE
## v10.42: which armour pack the bot buys between rounds ("" for none): from round 3, when it has under
## half a light plate left and can keep ARMOR_SPARE points afterwards; the bigger vest once it can afford it.
const ARMOR_SPARE := 700
const BLOATER_FIRST := 8.0   ## v10.42: a visible bloater this close is shot before anything else
const BLOATER_KEEP := 4.5    ## and the bot backs away from one inside this, out of its burst
static func want_armor(armor: float, points: int, round_n: int) -> String:
	if round_n < 3 or armor >= 25.0: return ""
	if points >= int(ArmorState.PACKS.medium.cost) + ARMOR_SPARE: return "medium"
	if points >= int(ArmorState.PACKS.light.cost) + ARMOR_SPARE: return "light"
	return ""

static func want_locker(points: int, round_n: int, bag_full: bool) -> bool:
	return round_n >= 3 and not bag_full and points >= Backpack.LOCKER_PRICE + LOCKER_SPARE

func _ready() -> void:
	started_ms = Time.get_ticks_msec()
	me().bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	# VOZ_SIM_GEAR=1 starts the bot with one of each gadget (evidence clips / quick gear checks)
	if OS.has_environment("VOZ_SIM_GEAR"):
		for g in ["sentry", "aegis", "pulse"]: me().backpack.add(g)

func _physics_process(dt: float) -> void:
	var p := me()
	if not lead:
		_teammate_tick(p, dt); return
	t += dt
	round_t += dt; hb_t += dt
	if hb_t >= HEARTBEAT:
		hb_t = 0.0
		print("[hb] r%d game %.0fs wall %.0fs" % [game.round, t, (Time.get_ticks_msec() - started_ms) / 1000.0])
	if p.health < prev_health - 1.0: hits_taken += 1; inst_round_hits += 1
	prev_health = p.health
	_instrument(p, dt)
	if game.round != last_round and game.net_host(): _net_scripted_down(game.round)
	if game.round != last_round:
		if last_round > 0: _inst_flush(last_round)
		if last_round > 0: print("[sim] round %d done in %.1fs · downs %d · kills %d" % [last_round, game.round_times.get(last_round, -1.0), game.downs, game.kills])
		_shop(); last_round = game.round; round_t = 0.0
	if stalled_round(round_t):
		stalled = true; print("[sim] STALL: round %d passed %.0f s of game time" % [game.round, ROUND_STALL])
		_dump_stall()
		_finish(); return
	if game.over or game.round > max_rounds or t > 60.0 * 40:
		_finish(); return
	var bi: Dictionary = p.bot_input
	bi.use = false
	if _revive_mate(p): return
	if OS.has_environment("VOZ_SIM_DEBUG") and Engine.get_physics_frames() % 300 == 0 and game.to_spawn == 0:
		var zs := []
		for z in game.zombies: zs.append("%s@%s hp%d" % [Zombie.State.keys()[z.state], str(z.global_position.snapped(Vector3.ONE * 0.1)), z.hp])
		print("[dbg] ammo %d/%d " % [p.ammo().rounds, p.ammo().reserve] + "r%d t%.0f hp%.0f downed=%s player@%s zombies=%s" % [game.round, t, p.health, p.is_downed, str(p.global_position.snapped(Vector3.ONE * 0.1)), zs])
	bi.fire = false; bi.mv = Vector2.ZERO; bi.ads = false; bi.sprint = false
	# v7.13: prefer the nearest zombie a bullet can actually reach (same mask as hitscan); the old bot
	# emptied its sidearm into walls and the gas-tank cage at zombies still outside the windows.
	var target: Zombie = null; var bd := 1e9; var clear := false
	var eye0 := p.cam.global_position
	for z in game.zombies:
		if not is_instance_valid(z) or z.state == Zombie.State.DEAD: continue
		var d: float = z.global_position.distance_to(p.global_position)
		var c := OS.has_environment("VOZ_SIM_NOLOS") or game.shot_clear(p, eye0, z.global_position + Vector3(0, z.head_y() if not z.crawler else 0.35, 0), z)
		if (c and not clear) or (c == clear and d < bd): bd = d; target = z; clear = c
	# v10.42: with slow healing (v10.41) a bloater bursting at arm's length costs too much: shoot a visible
	# bloater first while it is still a few metres off
	for z in game.zombies:
		if not is_instance_valid(z) or z.state == Zombie.State.DEAD or z.ztype != "bloater" or z == target: continue
		var dz: float = z.global_position.distance_to(p.global_position)
		if dz < BLOATER_FIRST and game.shot_clear(p, eye0, z.global_position + Vector3(0, z.head_y(), 0), z):
			target = z; bd = dz; clear = true; break
	gadget_cd -= dt
	_gear(p, bd)
	if target == null:
		if game.intermission > 0.0 and game.intermission < 8.0: _shop()
		_go_pickup(p, 1e9)
		return
	var aim := target.global_position + Vector3(0, target.head_y() if not target.crawler else 0.35, 0)
	var eye := p.cam.global_position
	var v := aim - eye
	p.yaw = atan2(-v.x, -v.z)
	p.pitch = atan2(v.y, Vector2(v.x, v.z).length())
	var tearing := target.state != Zombie.State.CHASE
	if bd < 2.2 and p.knife_cd <= 0.0 and not tearing:
		p.melee()
	elif p.ammo().rounds > 0 and clear:
		bi.fire = Engine.get_physics_frames() % 2 == 0 or p.weapon().automatic
		bi.ads = bd > 6.0
	elif p.ammo().rounds > 0:
		pass   # no clear shot: hold fire
	elif not p.ammo().is_empty():
		p.reload()
	else:
		_shop()
	# crowded: back away from the nearest one toward the room centre
	var crowd := 0
	for z in game.zombies:
		if is_instance_valid(z) and z.state == Zombie.State.CHASE and z.global_position.distance_to(p.global_position) < 3.0: crowd += 1
	if game.dome_left(p.global_position) > 0.0:
		bi.mv = Vector2.ZERO   # v10.46: under a Haven Dome nothing can hurt it, so it holds still and shoots
	elif crowd >= 2 or (target.ztype == "bloater" and bd < BLOATER_KEEP and not tearing) or (bd < 3.2 and not tearing and p.health < 70.0) or (bd < 1.6 and p.knife_cd > 0.0) or (tearing and bd < 3.0):
		var away := (p.global_position - target.global_position); away.y = 0
		var home := (Vector3(0, 0, 3) - p.global_position); home.y = 0
		var go := (away.normalized() + home.normalized() * 0.6).normalized()
		var local := go.rotated(Vector3.UP, -p.yaw)
		bi.mv = Vector2(local.x, local.z)
		bi.sprint = crowd >= 3
	elif bi.mv == Vector2.ZERO:
		_go_pickup(p, bd)

## A teammate bot: the same fight logic as the lead, without the report, stall check or quit.
var _mate_round := 0
var _mate_shop_t := 0.0
const MATE_SHOP_EVERY := 5.0
func _teammate_tick(p: Player, dt: float) -> void:
	if game.over or p.spectating: return
	if game.net_client() and _client_door(p, dt): return
	if game.net_client(): _client_gear(p); _client_blackout()
	if game.round != _mate_round: _mate_round = game.round; _shop()
	# v10.42: the one shop at the round change came while this bot was scripted down (rounds 2 and 4 in the
	# two-phone test) or walking to the door (round 3), so the joining bot fought every round with the pistol.
	# It looks at the shop every few seconds instead (_shop buys nothing it already has).
	_mate_shop_t -= dt
	if _mate_shop_t <= 0.0 and not p.is_downed:
		_mate_shop_t = MATE_SHOP_EVERY; _shop()
	var bi: Dictionary = p.bot_input
	bi.fire = false; bi.mv = Vector2.ZERO; bi.ads = false; bi.sprint = false; bi.use = false
	if _revive_mate(p): return
	var target: Zombie = null; var bd := 1e9
	var eye0 := p.cam.global_position
	for z in game.zombies:
		if not is_instance_valid(z) or z.state == Zombie.State.DEAD: continue
		var d: float = z.global_position.distance_to(p.global_position)
		if d < bd and game.shot_clear(p, eye0, z.global_position + Vector3(0, z.head_y() if not z.crawler else 0.35, 0), z): bd = d; target = z
	if target == null:
		if game.intermission > 0.0 and game.intermission < 8.0: _shop()
		return
	var v := target.global_position + Vector3(0, target.head_y() if not target.crawler else 0.35, 0) - eye0
	p.yaw = atan2(-v.x, -v.z); p.pitch = atan2(v.y, Vector2(v.x, v.z).length())
	if bd < 2.2 and p.knife_cd <= 0.0: p.melee()
	elif p.ammo().rounds > 0: bi.fire = Engine.get_physics_frames() % 2 == 0 or p.weapon().automatic; bi.ads = bd > 6.0
	elif not p.ammo().is_empty(): p.reload()
	else: _shop()
	if bd < 2.6 and game.dome_left(p.global_position) <= 0.0:
		var away := p.global_position - target.global_position; away.y = 0
		var local := away.normalized().rotated(Vector3.UP, -p.yaw)
		bi.mv = Vector2(local.x, local.z)

## Walk to a downed teammate and hold USE on them when no zombie is right on top of us.
## Returns true while it is busy reviving.
func _revive_mate(p: Player) -> bool:
	if not game.coop() or p.is_downed or p.spectating: return false
	if game.round < _no_revive_until: return false
	var mate: Player = null; var md := 1e9
	for q in game.players:
		if q == p or not is_instance_valid(q) or not q.is_downed or q.spectating: continue
		var d: float = q.global_position.distance_to(p.global_position)
		if d < md: md = d; mate = q
	if mate == null: return false
	# v10.47: under its own Haven Dome it waits for the dome to end before going out to a mate (bleed-out is
	# longer than a dome); walking out mid-dome took it into the crowd ringing the dome
	if game.dome_left(p.global_position) > 0.0 and not game.in_dome(mate.global_position): return false
	for z in game.zombies:
		if is_instance_valid(z) and z.state == Zombie.State.CHASE and z.global_position.distance_to(p.global_position) < 2.0: return false
	var bi: Dictionary = p.bot_input
	var go := mate.global_position - p.global_position; go.y = 0
	if go.length() > Coop.REVIVE_RANGE * 0.7:
		var local := go.normalized().rotated(Vector3.UP, -p.yaw)
		bi.mv = Vector2(local.x, local.z); bi.use = false
	else:
		bi.mv = Vector2.ZERO; bi.use = true
	bi.fire = false
	return true

## v10.36 CI (VOZ_NET_CLIENT_DOOR=<round>): in that round the joining bot walks up to a closed door it can
## afford and asks the host to open it (a shared machine), then goes back to the start room.
var _door_state := 0      ## 0 waiting, 1 standing at the door, 2 done
var _door_t := 0.0
var _door_id := ""
func _client_door(p: Player, dt: float) -> bool:
	if _door_state == 2 or not OS.has_environment("VOZ_NET_CLIENT_DOOR"): return false
	if game.round < int(OS.get_environment("VOZ_NET_CLIENT_DOOR")) or p.is_downed: return false
	if _door_state == 0:
		for id in game.door_its:
			if id != "east" and not game.facility.open_doors.get(id, false) and p.economy.points >= int(Facility.DOORS[id].cost):
				_door_id = id; break
		if _door_id == "": return false   # nothing affordable yet: try again next frame
		var it: Dictionary = game.door_its[_door_id]
		p.global_position = Vector3(it.pos.x, 0.1, it.pos.z) + Vector3(0.6, 0, 0.6); p.velocity = Vector3.ZERO
		_door_state = 1; _door_t = 0.0
		print("[net] r%d joining bot walks to the %s door" % [game.round, _door_id])
	_door_t += dt
	var bi: Dictionary = p.bot_input
	bi.mv = Vector2.ZERO; bi.fire = false; bi.use = false
	if _door_t > 1.0 and _door_t - dt <= 1.0: game.net.send_use(game.door_its[_door_id].idx)
	if _door_t > 2.5:
		print("[net] door %s open on this phone: %s" % [_door_id, str(game.facility.open_doors.get(_door_id, false))])
		p.global_position = Vector3(1.2, 0.1, 3.0); _door_state = 2
	return true

## v10.39 CI (VOZ_NET_BLACKOUT=<round>:<seconds>): in that round the joining phone goes silent, as if its
## Wi-Fi dropped; both sides must notice, and it must come back into the same match.
var _blackout_done := false
func _client_blackout() -> void:
	if _blackout_done or not OS.has_environment("VOZ_NET_BLACKOUT"): return
	var parts := OS.get_environment("VOZ_NET_BLACKOUT").split(":")
	if parts.size() != 2 or game.round < int(parts[0]): return
	_blackout_done = true
	game.net.blackout(float(parts[1]))
	print("[net] r%d joining phone goes silent for %s s" % [game.round, parts[1]])

## v10.38 CI (VOZ_NET_CLIENT_GEAR=<round>): in that round the joining bot raises an Aegis and fires a Pulse,
## which the host has to run for it (shield on its copy, stun on the host's zombies). The host turns an effect
## down when its copy of the player is more than 8 m away, so the test keeps it out of the door round.
var _gear_done := false
func _client_gear(p: Player) -> void:
	if _gear_done or not OS.has_environment("VOZ_NET_CLIENT_GEAR") or p.is_downed or _door_state == 1: return
	if game.round < int(OS.get_environment("VOZ_NET_CLIENT_GEAR")): return
	_gear_done = true
	for g in ["aegis", "pulse"]:
		var slot := p.backpack.add(g)
		if slot >= 0: game.use_gadget(p, slot)
	print("[net] r%d joining bot used an Aegis and a Pulse" % game.round)

## v10.35 CI (VOZ_NET_DOWNS="2:revive,4:bleed"): at the start of those rounds the host knocks the other phone's
## player down; "revive" lets this bot revive them, "bleed" keeps it away so they bleed out, spectate and
## come back next round; "wipe" (v10.36) knocks both players down with no help, so the match ends for both.
var _no_revive_until := 0
func _net_scripted_down(r: int) -> void:
	for item in OS.get_environment("VOZ_NET_DOWNS").split(",", false):
		var kv := item.split(":")
		if kv.size() != 2 or int(kv[0]) != r: continue
		for q in game.players:
			if (q.net_driven or kv[1] == "wipe") and not q.spectating and not q.is_downed:
				q.since_hit = 99.0; q.take_damage(1e6); print("[net] r%d knocked %s down (%s)" % [r, "the other phone's player" if q.net_driven else "this bot", kv[1]])
		if kv[1] == "bleed": _no_revive_until = r + 1
		if kv[1] == "wipe": _no_revive_until = 9999   # everyone down, nobody helps: the team is out

func _instrument(p: Player, dt: float) -> void:
	if game.intermission > 0.0: return
	for z in game.zombies:
		if not is_instance_valid(z): continue
		var id: int = z.get_instance_id()
		if prev_states.get(id, -1) == Zombie.State.VAULT and z.state == Zombie.State.CHASE:
			landings.append([float(inst.get("t", 0.0)), z.window.id if z.window else ""])
		prev_states[id] = z.state
	var alive := 0; var vault := 0; var chase4 := 0; var chase8 := 0; var tear := 0; var cour := 0
	for z in game.zombies:
		if not is_instance_valid(z) or z.state == Zombie.State.DEAD: continue
		alive += 1
		var d: float = z.global_position.distance_to(p.global_position)
		match z.state:
			Zombie.State.VAULT: vault += 1
			Zombie.State.TEAR, Zombie.State.TO_WINDOW, Zombie.State.RISE: tear += 1
			Zombie.State.CHASE:
				if d < 4.0: chase4 += 1
				if d < 8.0: chase8 += 1
		if ZombieTypes.is_beast(z.ztype) and z.state == Zombie.State.CHASE and d < 8.0: cour += 1
	inst.alive_peak = maxi(int(inst.get("alive_peak", 0)), alive)
	inst.vault_peak = maxi(int(inst.get("vault_peak", 0)), vault)
	inst.vault_s = float(inst.get("vault_s", 0.0)) + vault * dt
	inst.entry_s = float(inst.get("entry_s", 0.0)) + tear * dt
	inst.chase4_peak = maxi(int(inst.get("chase4_peak", 0)), chase4)
	inst.chase8_peak = maxi(int(inst.get("chase8_peak", 0)), chase8)
	inst.cour8_peak = maxi(int(inst.get("cour8_peak", 0)), cour)
	inst.chase4_s = float(inst.get("chase4_s", 0.0)) + chase4 * dt
	inst.alive_s = float(inst.get("alive_s", 0.0)) + alive * dt
	inst.t = float(inst.get("t", 0.0)) + dt
	if p.is_downed and not was_downed:
		var desc: Array = []
		for z in game.zombies:
			if is_instance_valid(z) and z.state != Zombie.State.DEAD and z.global_position.distance_to(p.global_position) < 9.0:
				desc.append("%s/%s@%.1f" % [z.ztype, Zombie.State.keys()[z.state], z.global_position.distance_to(p.global_position)])
		print("[inst] r%d DOWN #%d at t=%.0fs round_t=%.0fs to_spawn=%d alive=%d near9=%s" % [game.round, game.downs, t, float(inst.t), game.to_spawn, alive, str(desc)])
	was_downed = p.is_downed

func _inst_flush(r: int) -> void:
	# landing clumps: most zombies that dropped inside within any 3 s, and most through one window within 6 s
	var best3 := 0; var best6w := 0
	for a in landings:
		var n3 := 0; var nw := 0
		for b in landings:
			var dt: float = float(b[0]) - float(a[0])
			if dt >= 0.0 and dt <= 3.0: n3 += 1
			if dt >= 0.0 and dt <= 6.0 and b[1] == a[1]: nw += 1
		best3 = maxi(best3, n3); best6w = maxi(best6w, nw)
	print("[inst] r%d landings %d clump3s %d same_window_6s %d" % [r, landings.size(), best3, best6w])
	landings = []
	print("[inst] r%d alive_peak %d vault_peak %d vault_s %.1f entry_s %.1f chase4_peak %d chase4_s %.1f chase8_peak %d cour8_peak %d avg_alive %.1f hits %d round_s %.0f" % [
		r, int(inst.get("alive_peak", 0)), int(inst.get("vault_peak", 0)), float(inst.get("vault_s", 0.0)), float(inst.get("entry_s", 0.0)),
		int(inst.get("chase4_peak", 0)), float(inst.get("chase4_s", 0.0)), int(inst.get("chase8_peak", 0)), int(inst.get("cour8_peak", 0)),
		float(inst.get("alive_s", 0.0)) / maxf(0.1, float(inst.get("t", 0.1))), inst_round_hits, float(inst.get("t", 0.0))])
	inst = {}; inst_round_hits = 0

## v7.14: use a gadget when the rules say so.
func _gear(p: Player, nearest: float) -> void:
	if gadget_cd > 0.0 or p.is_downed: return
	var near_25 := 0; var within_5 := 0; var chasing_10 := 0
	for z in game.zombies:
		if not is_instance_valid(z) or z.state == Zombie.State.DEAD: continue
		var d: float = z.global_position.distance_to(p.global_position)
		if d < 2.5: near_25 += 1
		if d < PULSE_NEAR: within_5 += 1
		if d < SENTRY_NEAR and z.state == Zombie.State.CHASE: chasing_10 += 1
	var bag := {}
	for g in Backpack.GADGETS: bag[g] = p.backpack.count(g)
	var g := pick_gadget(bag, p.health, near_25, within_5, chasing_10, game.in_dome(p.global_position), game.sentries.size())
	if g == "": return
	game.use_gadget(p, p.backpack.slot_of(g)); gadget_cd = 1.5
	print("[sim] r%d used %s (hp %.0f, near %d/%d/%d)" % [game.round, g, p.health, near_25, within_5, chasing_10])

## v7.14: walk over to a pak/gadget drop when it's safe (pickup is automatic within 1.2 m).
func _go_pickup(p: Player, nearest: float) -> void:
	var best: Dictionary = {}; var bd := 1e9
	for d in game.gear_drops:
		if not is_instance_valid(d.node): continue
		if d.kind == "gadget" and p.backpack.is_full_for(d.id): continue
		var off: Vector3 = d.node.global_position - p.global_position; off.y = 0
		if off.length() < bd: bd = off.length(); best = d
	if best.is_empty() or not want_pickup(bd, nearest): return
	var go: Vector3 = best.node.global_position - p.global_position; go.y = 0
	var local := go.normalized().rotated(Vector3.UP, -p.yaw)
	p.bot_input.mv = Vector2(local.x, local.z)

func _shop() -> void:
	var p := me()
	if p.is_downed or p.spectating: return
	# a typical first game: open the lab around round 4 and throw the power for perks
	if lead and game.round >= 4 and not game.facility.power_on and p.economy.points >= 1300:
		if not game.facility.open_doors.has("east"):
			game.buy_door(p, "east")
		game.throw_power(Node3D.new()); print("[sim] r%d power on" % game.round)
	# v7.13 balance probe: VOZ_SIM_REAPER=<round> hands the bot the Hive Reaper from that round on
	var rr := int(OS.get_environment("VOZ_SIM_REAPER")) if OS.has_environment("VOZ_SIM_REAPER") else 0
	if rr > 0 and game.round >= rr and p.loadout.has(Weapons.ALIEN) < 0:
		p.loadout.give(Weapons.make(Weapons.ALIEN)); print("[sim] r%d given reaper" % game.round)
	for id in ["rifle"]:
		var i := p.loadout.has(id)
		if i < 0 and p.economy.points >= Weapons.WALL_PRICES[id] + 200 and (game.round >= 2):
			game.personal_use(p, func(): game.buy_wall(p, id)); print("[sim] r%d bought %s" % [game.round, id]); return
		if i >= 0 and p.loadout.slots[i].reserve < p.loadout.slots[i].max_reserve() / 3 and p.economy.points >= Weapons.ammo_price(id):
			game.personal_use(p, func(): game.buy_wall(p, id))
	for i in p.loadout.slots.size():
		if p.loadout.slots[i].weapon.id != "sidearm" and p.loadout.current != i:
			p.swap()
	if want_locker(p.economy.points, game.round, _bag_full(p)):
		var g: String = Backpack.GADGETS.keys()[game.rng.randi_range(0, Backpack.GADGETS.size() - 1)]
		game.terminal_buy(p, "gadget:" + g); print("[sim] r%d terminal %s -> bag %s" % [game.round, g, str(p.backpack.slots)])
	# v10.42: health now comes back slowly (v10.41), so a bot that only stands and shoots wears down; it buys
	# armour between rounds like a player who has learned that, keeping enough back for ammo
	var pack := want_armor(p.armor.value, p.economy.points, game.round)
	if pack != "":
		game.personal_use(p, func(): game.buy_armor(p, pack)); print("[sim] r%d bought %s -> armour %d" % [game.round, pack, int(p.armor.value)])
	for perk in ["ironhide", "lazarus"]:
		if game.facility.power_on and not p.perks.has(perk) and p.economy.points >= Perks.ALL[perk].cost + 300:
			game.personal_use(p, func(): game.buy_perk(p, perk)); print("[sim] r%d bought %s -> perks %s" % [game.round, perk, str(p.perks.keys())])

func _bag_full(p: Player) -> bool:
	for sl in p.backpack.slots:
		if sl.is_empty(): return false
	return true

func _finish() -> void:
	set_physics_process(false)
	_inst_flush(game.round)
	var lines: Array[String] = ["VICTOR ZOMBIES bot sim · %d rounds requested" % max_rounds]
	lines.append("round | seconds | zombies | zombie HP")
	var total := 0.0
	for r in game.round_times:
		total += game.round_times[r]
		lines.append("%5d | %7.1f | %7d | %d" % [r, game.round_times[r], Rounds.zombie_count(r), Rounds.zombie_health(r)])
	lines.append("reached round %d · kills %d · downs %d · stuck respawns %d · hits taken %d · game over %s · points %d · sim time %.0f s (+%d s breaks) · wall clock %.1f s" % [
		game.round, game.kills, game.downs, game.stuck_respawns, hits_taken, str(game.over), game.player.economy.points, total, int(Rounds.INTERMISSION) * game.round_times.size(), (Time.get_ticks_msec() - started_ms) / 1000.0])
	lines.append("zombie types spawned: %s" % str(game.type_counts))
	if game.coop(): lines.append("co-op: %d players · revives %d · bled out %d" % [game.players.size(), game.coop_revives, game.coop_bleedouts])
	if game.net_host():
		var bw: Dictionary = game.net.bandwidth(); var st: Dictionary = game.net.stats
		for q in game.players:
			if q.net_driven: lines.append("other phone's player: downs %d · revived %d · bled out %d" % [q.times.down, q.times.revived, q.times.bled_out])
		lines.append("other phone's link: dropped %d · came back %d · gave up %d" % [int(st.get("aways", 0)), int(st.get("rejoins", 0)), int(st.get("gave_up", 0))])
		lines.append("other phone's purchases: shared uses %d (dropped %d) · spends %d totaling %d · crate gives %d · world updates %d · effects %d" % [st.uses_applied, st.uses_dropped, st.spends, st.spent, st.gives, st.worlds, int(st.get("effects", 0))])
		lines.append("co-op net: remote hits applied %d (dropped %d) · moves %d · snapshots %d · largest snapshot %d B · bad packets %d · down %.2f KB/s · up %.2f KB/s (payload per game second) · ENet out %.2f KB/s · in %.2f KB/s" % [
			st.hits_applied, st.hits_dropped, st.moves, st.snaps, st.max_snap, st.bad, bw.down_kbps, bw.up_kbps, bw.wire_out_kbps, bw.wire_in_kbps])
	lines.append("gear used: %s" % str(game.gear_stats))
	for l in lines: print(l)
	var f := FileAccess.open("user://sim_report.txt", FileAccess.WRITE)
	if f: f.store_string("\n".join(lines))
	if game.net_host(): game.net.end_sim()
	get_tree().quit(3 if stalled else (0 if game.round_times.size() >= max_rounds else 2))

## v10.42: what a stalled round looks like, so a stall in CI can be explained from its log.
func _dump_stall() -> void:
	print("[stall] to_spawn %d · zombies %d · inside %d" % [game.to_spawn, game.zombies.size(), game.inside_count()])
	for q in game.players:
		print("[stall] player %s @%s hp %.0f downed %s spectating %s" % [q.name, str(q.global_position.snapped(Vector3.ONE * 0.1)), q.health, q.is_downed, q.spectating])
	for z in game.zombies:
		if not is_instance_valid(z): continue
		print("[stall] zombie %s %s @%s hp %d window %s stagger %.1f slow %.1f watch %.1f" % [z.ztype, Zombie.State.keys()[z.state],
			str(z.global_position.snapped(Vector3.ONE * 0.1)), z.hp, z.window.name if z.window else "-", z.stagger_t, z.slow_t, z.watch.since])
