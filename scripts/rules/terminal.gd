class_name Terminal
## v10.43 (owner: replace the Tech Locker and the armour racks with "some type of computer" and a roll dial where
## you click what you want to buy; also armour upgrades). One menu, the same on every terminal: each gadget by
## name, the three armour packs, and the next Vault Plating upgrade (needs power). Pure rules; TerminalMenu draws it.

const NAME := "Victor-Net Terminal"
const GADGET_PRICE := Backpack.LOCKER_PRICE   ## the Tech Locker's price, but now you choose which gadget

## Every row: {id, name, desc, cost, ok, why}. `ok` false greys the row out and `why` says what is missing.
static func items(p, power_on: bool) -> Array:
	var out: Array = []
	for g in Backpack.GADGETS:
		var d: Dictionary = Backpack.GADGETS[g]
		var full: bool = p.backpack.is_full_for(g)
		out.append({"id": "gadget:" + g, "kind": "gadget", "name": d.name, "desc": d.desc, "cost": GADGET_PRICE,
			"ok": not full, "why": "Bag full" if full else ""})
	for a in ["light", "medium", "heavy"]:
		var pk: Dictionary = ArmorState.PACKS[a]
		var full: bool = p.armor.is_full()
		out.append({"id": "armor:" + a, "kind": "armor", "name": pk.name, "desc": "+%d armour" % pk.armor, "cost": pk.cost,
			"ok": not full, "why": "Armour full" if full else ""})
	var t: int = p.armor.tier
	if t < ArmorState.TIERS.size():
		var td: Dictionary = ArmorState.TIERS[t]
		out.append({"id": "plating", "kind": "upgrade", "name": td.name,
			"desc": "Armour cap %d, %d%% less damage" % [td.cap, int(round(td.resist * 100.0))], "cost": td.cost,
			"ok": power_on, "why": "" if power_on else "Needs power"})
	else:
		out.append({"id": "plating", "kind": "upgrade", "name": "Vault Plating", "desc": "Fully upgraded", "cost": 0, "ok": false, "why": "Maxed"})
	return out

## Wheel maths: the row index after scrolling `steps` from `i` over `n` rows (wraps round).
static func spin(i: int, steps: int, n: int) -> int:
	return posmod(i + steps, maxi(n, 1))
