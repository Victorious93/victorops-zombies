class_name MysteryCrate
extends RefCounted
## Mystery Crate: weighted random weapon for a point cost (same table as the libGDX MysteryBox).

const COST := 950
## v11: the five extra guns join the crate. The Nova stays the rarest roll (total weight 160).
const DEFAULT_TABLE := [["scatter", 25], ["smg", 25], ["rifle", 22], ["lmg", 13], ["cannon", 10], ["nova", 5],
	["wasp", 14], ["marksman", 12], ["hammer", 10], ["vanguard", 12], ["brace", 12]]

var cost: int = COST
var table: Array = DEFAULT_TABLE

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
