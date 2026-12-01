class_name MysteryCrate
extends RefCounted
## Mystery Crate: weighted random weapon for a point cost (same table as the libGDX MysteryBox).

const COST := 950
const DEFAULT_TABLE := [["scatter", 25], ["smg", 25], ["rifle", 22], ["lmg", 13], ["cannon", 10], ["nova", 5]]
## v10.3 Extra Guns pack. prism is the rare wonder-style roll. Combined with DEFAULT_TABLE when enabled.
const EXTRA_TABLE := [["burst", 12], ["slug", 10], ["twin", 12], ["prism", 4]]

var cost: int = COST
var table: Array = DEFAULT_TABLE.duplicate(true)

## Classic table, or classic plus the Extra Guns pack. Always a fresh copy so rolls cannot mutate the consts.
static func table_for(extra_guns: bool) -> Array:
	var t: Array = DEFAULT_TABLE.duplicate(true)
	if extra_guns:
		t.append_array(EXTRA_TABLE.duplicate(true))
	return t

func use_extra(extra_guns: bool) -> void:
	table = table_for(extra_guns)

func total_weight() -> int:
	var t := 0
	for e in table: t += e[1]
	return t

func probability_of(weapon_id: String) -> float:
	var w := 0
	for e in table:
		if e[0] == weapon_id: w += e[1]
	return float(w) / total_weight()

## Never returns an excluded weapon unless nothing else is left. [exclude] is one id or a list of ids
## (v10: every weapon the player already carries, so the crate cannot overwrite an upgraded gun).
func roll(rng: RandomNumberGenerator, exclude = "") -> String:
	var skip: Array = exclude if exclude is Array else [exclude]
	var pool := table.filter(func(e): return not (e[0] in skip))
	if pool.is_empty(): pool = table
	var sum := 0
	for e in pool: sum += e[1]
	var r := rng.randi_range(0, sum - 1)
	for e in pool:
		if r < e[1]: return e[0]
		r -= e[1]
	return pool[-1][0]

## Spend and roll; "" if unaffordable.
func buy(economy: Economy, rng: RandomNumberGenerator, current = "") -> String:
	if not economy.spend(cost): return ""
	return roll(rng, current)
