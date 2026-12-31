class_name Perks
## Perk tonics. Iron Hide Tonic is the original perk; Quickhand Draught and Fleetfoot Phial are new.
## Perk machines and the Overcharge Forge need the facility power on; the Mystery Crate does not.

const ALL := {
	"ironhide": {"name": "Iron Hide Tonic", "cost": 2500, "desc": "Doubles max health", "color": Color(0.85, 0.15, 0.1)},
	"quickhand": {"name": "Quickhand Draught", "cost": 3000, "desc": "Reloads twice as fast", "color": Color(0.1, 0.7, 0.3)},
	"fleetfoot": {"name": "Fleetfoot Phial", "cost": 2000, "desc": "Sprint 60% longer, move 15% faster", "color": Color(0.2, 0.5, 1.0)},
	"lazarus": {"name": "Lazarus Fizz", "cost": 2000, "desc": "Solo: get back up once when downed (max 3 buys)", "color": Color(0.35, 0.85, 1.0)},
	"marksman": {"name": "Marksman Mist", "cost": 2500, "desc": "Headshots hit 1.5x harder, steadier aim down sights", "color": Color(1.0, 0.75, 0.15)},
	"holster": {"name": "Holster Brew", "cost": 4000, "desc": "Carry a third gun", "color": Color(0.85, 0.5, 0.2)},
}
## The three core enhancements (health, reload, sprint); the other two are side-grades.
const CORE := ["ironhide", "quickhand", "fleetfoot"]
const STAMINA_MULT := 1.6
const SPEED_MULT := 1.15
const SPRINT_MULT := 1.7       ## sprint speed factor with Fleetfoot (1.5 without)
const RELOAD_MULT := 0.5
const HEALTH_MULT := 2.0
const MARKSMAN_HEAD := 1.5
const HOLSTER_SLOTS := 3       ## v10.47: guns carried with Holster Brew (Loadout.MAX_SLOTS without)
const MARKSMAN_ADS_SPREAD := 0.6

## Headshot multiplier for a player's perks (base 2x, Marksman Mist 3x).
static func head_mult(owned: Dictionary) -> float:
	return 2.0 * (MARKSMAN_HEAD if owned.get("marksman", false) else 1.0)

## Tries to buy [perk_id] for a player that owns [owned]. Returns an error string, or "" on success.
const LAZARUS_MAX := 3

## owned may hold "_lazarus_buys" (int) to enforce the self-revive limit.
static func buy(perk_id: String, owned: Dictionary, economy: Economy, power_on: bool) -> String:
	if not power_on: return "Power required"
	if owned.get(perk_id, false): return "Already owned"
	if perk_id == "lazarus" and int(owned.get("_lazarus_buys", 0)) >= LAZARUS_MAX: return "Sold out"
	if not economy.spend(ALL[perk_id].cost): return "Not enough points"
	owned[perk_id] = true
	if perk_id == "lazarus": owned["_lazarus_buys"] = int(owned.get("_lazarus_buys", 0)) + 1
	return ""

## "Iron Hide Tonic — Doubles max health" for every tonic held (pause screen and results).
static func effect_lines(owned: Dictionary) -> Array:
	var out := []
	for id in ALL:
		if owned.get(id, false) == true: out.append("%s — %s" % [ALL[id].name, ALL[id].desc])
	return out

## Perk ids held (skips bookkeeping keys).
static func held(owned: Dictionary) -> Array:
	var out := []
	for k in owned:
		if not String(k).begins_with("_") and owned[k] == true: out.append(k)
	return out
