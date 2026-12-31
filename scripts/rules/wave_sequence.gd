class_name WaveSequence
## v10.4 classic round-based wave sequence (original rules, no third-party content).
## Special rounds arrive every 4-6 rounds, and never replace a Brute or Warden round.
## v10.48 (owner, 2026-12-30: something that is not a pack of dogs on those rounds): the special round is now a
## Static Storm of Static Wisps, floating knots of crackling static. The Nightcourser stays in the code (old
## tests and captures) but no longer comes.

const PACK_TYPE := "wisp"
const PACK_NAME := "Static Wisp"
const PACK_BANNER := "STATIC STORM"
const PACK_DROP := "restock"   ## max-ammo-style refill (existing original drop)
const PACK_HINT := "STATIC STORM  ·  Static Wisps drift in and shock you up close  ·  shoot the bright core  ·  clear them for a guaranteed RESTOCK"
const FIRST_SPECIAL := 5
const GAP_PREF := 5
const GAP_MIN := 4
const GAP_MAX := 6
const PACK_COUNT_SCALE := 0.75
const PACK_MAX_ALIVE := 12
const INTERMISSION := 10.0
const BRUTE_EVERY := 4
const BOSS_EVERY := 15

## Rounds that already have a Brute or the Warden keep that schedule.
static func is_reserved(round: int) -> bool:
	if round < 1: return false
	if round >= BOSS_EVERY and round % BOSS_EVERY == 0: return true
	if round >= BRUTE_EVERY and round % BRUTE_EVERY == 0: return true
	return false

## Next pack round after [last]: prefer +5, then +4, then +6, then walk forward past reserved rounds.
static func next_after(last: int) -> int:
	for d in [GAP_PREF, GAP_MIN, GAP_MAX]:
		var cand: int = last + int(d)
		if cand > last and not is_reserved(cand): return cand
	var n: int = last + GAP_PREF
	while is_reserved(n): n += 1
	return n

## Walk the deterministic schedule (5, 10, 14, 19, …).
static func is_special(round: int) -> bool:
	if round < FIRST_SPECIAL or is_reserved(round): return false
	var r := FIRST_SPECIAL
	if is_reserved(r): r = next_after(0)
	while r <= round:
		if r == round: return true
		r = next_after(r)
	return false

static func max_alive(round: int) -> int:
	return PACK_MAX_ALIVE if is_special(round) else Rounds.MAX_ALIVE

## Pack rounds trickle a little slower so the bot (and a player) is not swarmed all at once.
static func spawn_interval(round: int) -> float:
	var s := Rounds.spawn_interval(round)
	return s * 1.25 if is_special(round) else s

static func spawn_type(round: int, fallback: String) -> String:
	return PACK_TYPE if is_special(round) else fallback

static func banner(round: int) -> String:
	if Rounds.is_boss(round): return "Round %d · THE WARDEN" % round
	if is_special(round): return "Round %d · %s" % [round, PACK_BANNER]
	if ZombieTypes.brute_count(round) > 0: return "Round %d · BRUTE" % round
	return "Round %d" % round

## v10.17: banner style for a round banner - bosses and brutes warn, the rest is the plain round colour.
static func banner_kind(round: int) -> int:
	if Rounds.is_boss(round) or ZombieTypes.brute_count(round) > 0: return BannerLook.Kind.DANGER
	return BannerLook.Kind.ROUND

## Per-round table for tests, tuning and the README.
static func row(round: int) -> Dictionary:
	return {
		"round": round,
		"count": Rounds.zombie_count(round),
		"health": Rounds.zombie_health(round),
		"special": is_special(round),
		"brute": ZombieTypes.is_brute_round(round),
		"boss": Rounds.is_boss(round),
		"max_alive": max_alive(round),
		"interval": spawn_interval(round),
		"sprinter": ZombieTypes.sprinter_chance(round),
		"type": PACK_TYPE if is_special(round) else "mix",
	}

static func table(upto := 20) -> Array:
	var out: Array = []
	for r in range(1, upto + 1): out.append(row(r))
	return out
