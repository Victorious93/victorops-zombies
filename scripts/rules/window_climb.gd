class_name WindowClimb
## v10.6 classic window climb (original): once the last board is gone an undead grabs the sill, hauls
## itself up onto it, crouches there for a beat, then tips over and drops inside. Pure rules: the zombie
## maps pose(k) onto its window's outside point -> sill -> inside point.

const SILL_Y := 1.0          ## top of the sill (facility_map cuts window openings at 1.0 .. 2.3 m)
const HEAD_ROOM := 2.3       ## underside of the window head
const BODY_H := 1.75         ## standing height used for the head-room check
const WALK_TIME := 2.4       ## seconds, shamblers: grab to landing
const RUN_TIME := 1.5        ## sprinters / coursers
const GRAB_END := 0.22
const HAUL_END := 0.55
const PERCH_END := 0.74

static func duration(fast: bool) -> float:
	return RUN_TIME if fast else WALK_TIME

static func phase(k: float) -> String:
	if k < GRAB_END: return "grab"
	if k < HAUL_END: return "haul"
	if k < PERCH_END: return "perch"
	if k < 1.0: return "drop"
	return "land"

## Pose at progress k (0..1). h: path position (0 outside, 1 over the sill, 2 inside); y: lift above the
## ground in m; pitch: forward lean in rad (+ = forward); reach / lift: arm targets for ZombiePose.
static func pose(k: float) -> Dictionary:
	k = clampf(k, 0.0, 1.0)
	match phase(k):
		"grab":
			var a := k / GRAB_END
			return {h = 0.12 * a, y = 0.1 * sin(a * PI * 0.5), pitch = 0.3 * a, reach = 1.0, lift = 0.6 * a}
		"haul":
			var a := (k - GRAB_END) / (HAUL_END - GRAB_END)
			var up := smoothstep(0.0, 0.75, a); var fw := smoothstep(0.25, 1.0, a)
			return {h = lerpf(0.12, 1.0, fw), y = lerpf(0.1, SILL_Y, up), pitch = lerpf(0.3, 0.75, up), reach = lerpf(1.0, 0.7, a), lift = lerpf(0.6, 0.0, a)}
		"perch":
			var a := (k - HAUL_END) / (PERCH_END - HAUL_END)
			return {h = 1.0 + 0.08 * a, y = SILL_Y, pitch = 0.78 + 0.06 * sin(a * PI), reach = 0.9, lift = 0.0}
		"drop":
			var a := (k - PERCH_END) / (1.0 - PERCH_END)
			return {h = lerpf(1.08, 2.0, a), y = maxf(0.0, SILL_Y * (1.0 - a * a) + 0.2 * a * (1.0 - a)), pitch = lerpf(0.9, 0.1, a), reach = lerpf(0.9, 0.5, a), lift = 0.0}
	return {h = 2.0, y = 0.0, pitch = 0.0, reach = 0.5, lift = 0.0}

## Highest point of the crouched body at pose p (feet + leaned height).
static func top(p: Dictionary) -> float:
	return float(p.y) + BODY_H * cos(float(p.pitch))

## ---- v10.6.1 entry gate (fairness): undead come through a window one at a time, and on Nightcourser
## pack rounds nobody new starts climbing while the room already holds INSIDE_CAP_PACK of them. Found with
## the bot sim: both main and v10.6 died to 10-12 coursers standing on the player at once (the pack is
## fast: 6.7 m/s beats the 6.3 m/s sprint), so the pack is metered in instead of arriving as a ring.
const ENTRY_GAP := 0.8          ## s between two climbs starting at one window
const WINDOW_MAX_CLIMBERS := 2  ## at most this many on one sill/wall at a time
const INSIDE_CAP_PACK := 5      ## pack rounds: undead inside (chasing or mid-climb) before the gate holds
const MAX_WAIT := 14.0          ## a gated undead is let in after this long anyway (no stalls)...
const INSIDE_HARD_CAP_PACK := 6 ## ...v10.7: but never past this many inside on a pack round (the v10.6.1 sim deaths
                                ## were MAX_WAIT releases stacking 7+ coursers on the player late in round 10)

static func can_start(pack_round: bool, inside: int, climbers_here: int, gate_cd: float, waited: float) -> bool:
	if pack_round and inside >= INSIDE_HARD_CAP_PACK: return false
	if waited >= MAX_WAIT: return true
	if climbers_here >= WINDOW_MAX_CLIMBERS or gate_cd > 0.0: return false
	if pack_round and inside >= INSIDE_CAP_PACK: return false
	return true
