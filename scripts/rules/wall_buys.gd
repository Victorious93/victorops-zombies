class_name WallBuys
## Data-driven wall-buy loadouts. Each named spot maps to a gun id and price.
## Classic is the v10 layout; Swapped hangs three Extra-pack (non-wonder) guns instead.
## The Armory starter pick still moves one of the current loadout's guns into the spawn (diner) spot.

const CLASSIC := "classic"
const SWAPPED := "swapped"
const MODES := ["classic", "swapped"]
const SPOTS := ["diner", "alley", "street"]

## Each row is [spot, weapon_id, price]. Order is the default hanging order (diner, alley, street).
const LOADOUTS := {
	CLASSIC: [
		["diner", "smg", 1000],
		["alley", "scatter", 1200],
		["street", "rifle", 1400],
	],
	SWAPPED: [
		["diner", "burst", 1100],
		["alley", "slug", 1400],
		["street", "twin", 1000],
	],
}

static func normalize(mode: String) -> String:
	return mode if LOADOUTS.has(mode) else CLASSIC

static func entries(mode: String) -> Array:
	return LOADOUTS[normalize(mode)]

static func guns(mode: String) -> Array:
	var out: Array = []
	for e in entries(mode):
		out.append(e[1])
	return out

static func is_wall_gun(id: String) -> bool:
	return Weapons.WALL_PRICES.has(id)

static func price(id: String) -> int:
	return int(Weapons.WALL_PRICES.get(id, 0))

## Three [id, price] pairs for the diner / alley / street spots. If [starter] is in the
## loadout it is moved to the diner (spawn) spot; the others keep relative order.
static func arranged(mode: String, starter: String = "") -> Array:
	var rest: Array = []
	var first: Array = []
	for e in entries(mode):
		var row: Array = [e[1], e[2]]
		if starter != "" and e[1] == starter and first.is_empty():
			first = row
		else:
			rest.append(row)
	if first.is_empty():
		return rest
	rest.push_front(first)
	return rest

static func label_for(mode: String) -> String:
	return "Classic" if normalize(mode) == CLASSIC else "Swapped"
