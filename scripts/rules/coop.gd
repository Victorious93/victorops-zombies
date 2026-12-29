class_name Coop
extends RefCounted
## v11.0 co-op stage M1 (docs/coop_scope.md, approved by the owner on 2026-12-29): pure rules for more than
## one player in one game. No networking here. With a single player every rule returns the solo value,
## so solo play is unchanged.

const MAX_PLAYERS := 4          ## designed for up to 4; the plan starts testing at 2
const BLEED_OUT := 30.0         ## seconds a downed player waits for a teammate (solo stays LastStand.BLEED_OUT)
const REVIVE_TIME := 4.0        ## seconds a teammate holds USE next to them
const REVIVE_RANGE := 1.5       ## metres
const RETARGET := 2.0           ## seconds between a zombie's choices of whom to chase
const EXTRA_PER_PLAYER := 0.5   ## zombies per round: +50 % for each extra player (to tune with the bot sim)

## Zombies in a round for this many players (the per-round alive cap still applies).
static func zombie_count(base: int, players: int) -> int:
	if players <= 1: return base
	return int(round(base * (1.0 + EXTRA_PER_PLAYER * float(mini(players, MAX_PLAYERS) - 1))))

## Bleed-out time: the solo timer alone, the long co-op timer when a teammate is still standing.
static func bleed_out(standing_teammates: int) -> float:
	return BLEED_OUT if standing_teammates > 0 else LastStand.BLEED_OUT

## Whom a zombie at `from` chases: the nearest standing player; if none is standing, the nearest downed one.
## Spectators are never chased. Returns -1 when nobody is left. Inputs are parallel arrays (pure, testable).
static func pick_target(from: Vector3, positions: Array, downed: Array, spectating: Array) -> int:
	var best := -1; var bd := INF; var best_down := -1; var bdd := INF
	for i in positions.size():
		if spectating[i]: continue
		var d: float = from.distance_to(positions[i])
		if downed[i]:
			if d < bdd: bdd = d; best_down = i
		elif d < bd: bd = d; best = i
	return best if best >= 0 else best_down

## Game over: nobody is standing and nobody downed can still be saved by a self-revive.
static func all_out(downed: Array, spectating: Array, self_revive: Array) -> bool:
	for i in downed.size():
		if spectating[i]: continue
		if not downed[i] or self_revive[i]: return false
	return true
