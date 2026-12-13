class_name ZombieTypes
## Special zombie archetypes (original designs). Pure data + spawn rules so they can be unit tested.
##  sprinter: lean, fast, low HP, hunched; panting chatter is its tell.
##  brute:    armoured mini-boss every BRUTE_EVERY rounds; slow, huge, chain rattle + roar; drops RESTOCK.
##  bloater:  swollen, slow; gurgles when close, bursts into a lingering gas cloud on death or when it reaches you.
##  courser:  v10.4 original Nightcourser pack runner (special rounds only); low, fast, ends in a RESTOCK drop.

const BRUTE_EVERY := 4        ## v10: the elite arrives on rounds 4, 8, 12, ... (was every 8)
const BRUTE_PAIR_FROM := 12   ## two Brutes per elite round from here on
## Ground slam (the Brute's telegraphed attack): it plants its feet, a red ring grows on the floor for
## SLAM_WINDUP seconds, then everything inside SLAM_RADIUS is hit. It is then winded for SLAM_WINDED
## seconds: it stands still and its armour does nothing, so body shots count in full.
const SLAM_TRIGGER := 4.2
const SLAM_RADIUS := 3.2
const SLAM_WINDUP := 1.1
const SLAM_DAMAGE := 70.0
const SLAM_COOLDOWN := 7.0
const SLAM_WINDED := 2.0
const HEAVY_SWING_WINDUP := 0.5   ## a Brute's ordinary swing is slower than a walker's 0.22 s
const BRUTE_HINT := "BRUTE  ·  armour shrugs off body shots  ·  shoot the glowing head, or unload while it is winded after a slam"
const SPRINTER_FROM := 3
const BLOATER_FROM := 4

const ALL := {
	"walker":   {"hp": 1.0, "speed": 1.0, "scale": 1.0, "dmg": 1.0, "armor": 0.0, "tint": Color(1, 1, 1), "points": 0},
	"sprinter": {"hp": 0.6, "speed": 1.9, "scale": 0.9, "dmg": 0.7, "armor": 0.0, "tint": Color(1.0, 1.02, 0.86), "points": 20},
	"brute":    {"hp": 6.0, "speed": 0.75, "scale": 1.45, "dmg": 1.4, "armor": 0.5, "tint": Color(0.78, 0.7, 0.66), "points": 500},
	"warden":   {"hp": 30.0, "speed": 0.9, "scale": 1.85, "dmg": 1.9, "armor": 0.6, "tint": Color(0.66, 0.54, 0.8), "points": 2500},
	"bloater":  {"hp": 1.6, "speed": 0.7, "scale": 1.15, "dmg": 1.0, "armor": 0.0, "tint": Color(0.75, 0.9, 0.45), "points": 60},
	"courser":  {"hp": 0.45, "speed": 1.85, "scale": 0.72, "dmg": 0.4, "armor": 0.0, "tint": Color(0.55, 0.7, 0.62), "points": 30},
}
const BLOATER_RADIUS := 3.2      ## burst damage radius (m)
const BLOATER_BURST := 35        ## burst damage to the player at the centre
const GAS_TIME := 6.0            ## the cloud lingers this long
const GAS_DPS := 8.0             ## player damage per second inside the cloud
const BLOATER_TRIGGER := 1.6     ## bursts on its own when this close to the player

static func is_brute_round(round: int) -> bool:
	return round >= BRUTE_EVERY and round % BRUTE_EVERY == 0

## How many Brutes an elite round sends (0 on other rounds).
static func brute_count(round: int) -> int:
	if not is_brute_round(round): return 0
	return 2 if round >= BRUTE_PAIR_FROM else 1

## Share of normal spawns that become sprinters / bloaters for a round.
static func sprinter_chance(round: int) -> float:
	return 0.0 if round < SPRINTER_FROM else clampf(0.08 + (round - SPRINTER_FROM) * 0.03, 0.0, 0.3)

static func bloater_chance(round: int) -> float:
	return 0.0 if round < BLOATER_FROM else clampf(0.05 + (round - BLOATER_FROM) * 0.02, 0.0, 0.18)

## Picks a type for one spawn. [roll] in 0..1. The brute is placed separately (one per brute round).
static func pick(round: int, roll: float) -> String:
	var b := bloater_chance(round)
	if roll < b: return "bloater"
	if roll < b + sprinter_chance(round): return "sprinter"
	return "walker"

## v10.8: the Nightcourser is a low four-legged runner. Its collision capsule is COURSER_BODY_H tall and its
## head sits low and forward, so aiming and headshots use COURSER_HEAD_Y, not the standing undead's
## 1.45 m x scale (1.04 m for a courser: above the whole capsule, so aimed shots sailed over its back).
const COURSER_BODY_H := 0.7
const COURSER_HEAD_Y := 0.32
const STANDING_HEAD_Y := 1.45

static func head_height(type: String, scale_y: float) -> float:
	return COURSER_HEAD_Y if type == "courser" else STANDING_HEAD_Y * scale_y

## Which body part a hit at height [rel] above the feet lands on (crawlers handled by the caller).
static func hit_part(type: String, rel: float, head_y: float, leg_y: float) -> String:
	if type == "courser": return "head" if rel > COURSER_HEAD_Y - 0.1 else "body"
	if rel > head_y: return "head"
	if rel < leg_y: return "legs"
	return "body"

static func health(type: String, base_hp: int) -> int:
	return maxi(1, int(round(base_hp * float(ALL[type].hp))))

## Damage after armour; armour shrugs off body shots but not headshots or explosives.
## [exposed]: the armour is down (a Brute winded after its slam).
static func damage_taken(type: String, dmg: int, headshot: bool, explosive: bool, exposed := false) -> int:
	if headshot or explosive or exposed: return dmg
	return maxi(1, int(round(dmg * (1.0 - float(ALL[type].armor)))))

## Player damage from a bloater burst at [dist] metres (linear falloff).
static func burst_damage(dist: float) -> int:
	if dist >= BLOATER_RADIUS: return 0
	return int(round(BLOATER_BURST * (1.0 - dist / BLOATER_RADIUS)))

static func guaranteed_drop(type: String) -> String:
	return "restock" if type == "brute" or type == "warden" else ""

## Armoured, heavy types (brute mini-boss and the Warden boss) share most behaviour.
static func is_heavy(type: String) -> bool: return type == "brute" or type == "warden"
