class_name Loadout
extends RefCounted
## Two weapon slots (3D rule). Buying a third gun replaces the one in hand.
## v10.47: Holster Brew raises max_slots to Perks.HOLSTER_SLOTS.
const MAX_SLOTS := 2
var slots: Array = []  # of Ammo
var current := 0
var max_slots := MAX_SLOTS

func _init(start: WeaponDef) -> void:
	slots = [Ammo.new(start)]

func ammo() -> Ammo: return slots[current]
func weapon() -> WeaponDef: return slots[current].weapon

func has(id: String) -> int:
	for i in slots.size():
		if slots[i].weapon.id == id: return i
	return -1

## Adds or replaces; returns the slot index now held.
func give(w: WeaponDef) -> int:
	var i := has(w.id)
	if i >= 0:
		slots[i].swap(w)
	elif slots.size() < max_slots:
		slots.append(Ammo.new(w)); i = slots.size() - 1
	else:
		slots[current].swap(w); i = current
	if i != current: slots[current].cancel_reload()
	current = i
	return i

func replace_current(w: WeaponDef) -> void:
	slots[current].swap(w)

## Switching weapons abandons the reload of the gun being put away.
## Sets how many guns fit; when that shrinks, the guns not in hand go, newest first. Returns what was dropped.
func set_max_slots(n: int) -> Array:
	max_slots = maxi(1, n)
	var dropped: Array = []
	while slots.size() > max_slots:
		var i := slots.size() - 1
		if i == current: i -= 1
		dropped.append(slots[i].weapon)
		slots.remove_at(i)
		if current > i: current -= 1
	return dropped

func cycle() -> void:
	if slots.size() < 2: return
	slots[current].cancel_reload()
	current = (current + 1) % slots.size()

## Only the gun in hand reloads.
func update(dt: float) -> void:
	slots[current].update(dt)
