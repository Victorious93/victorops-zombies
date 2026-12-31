class_name HavenDome
extends RefCounted
## v10.46 (owner, 2026-12-30: "you're about to die ... throw some type of device out that puts a force field over
## you to stop any zombies from getting in you, and you can only carry one of those at a time ... it's giving you
## time to heal"). The Haven Dome replaces the Aegis Bubble: thrown down at your feet, it keeps the undead out
## of a circle, nothing that is inside takes damage, and anyone standing in it heals fast. Pure rules.

const NAME := "Haven Dome"
const RADIUS := 2.6        ## metres (flat): the field's edge
const TIME := 10.0         ## seconds it stands
const HEAL := 18.0         ## health per second for anyone inside, on top of nothing (no wait after a hit)
const FADE := 1.5          ## the last seconds it flickers out
const BODY := 0.4          ## a zombie's body radius, kept outside the edge
const SHOVE := 2.4         ## when it ends, undead this far past the edge stagger back...
## v10.47: every ZAP_EVERY s it zaps the undead pressed against it: ZAP_FRAC of a walker's health this round,
## and a shove outward. In bot games a crowd ringed the dome, waited, and downed the player the moment it
## ended; the zaps thin that ring while it stands.
const ZAP_EVERY := 1.0
const ZAP_FRAC := 0.08
const ZAP_REACH := 0.5     ## how far past the edge (m) a zombie counts as pressed against it
const ZAP_PUSH := 4.0
const SHOVE_PUSH := 8.0    ## ...thrown outward at this speed (m/s; about 2.7 m before it dies away)...
const SHOVE_STUN := 2.5    ## ...frozen this long (heavies half)...
const SHOVE_SLOW := 5.0    ## ...and slowed until this, so you can break out

var at := Vector3.ZERO
var time_left := TIME

func _init(pos := Vector3.ZERO) -> void: at = pos

func up() -> bool: return time_left > 0.0

## Ticks; returns true on the tick it ends.
func update(dt: float) -> bool:
	if time_left <= 0.0: return false
	time_left -= dt
	return time_left <= 0.0

static func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func covers(pos: Vector3) -> bool:
	return up() and flat(at, pos) <= RADIUS and absf(pos.y - at.y) < 2.6

## Where a zombie at pos must stand: unchanged outside the field, or pushed straight out to its edge.
func push_out(pos: Vector3) -> Vector3:
	if not up() or absf(pos.y - at.y) > 2.6: return pos
	var off := Vector2(pos.x - at.x, pos.z - at.z)
	var edge := RADIUS + BODY
	if off.length() >= edge: return pos
	var dir := off.normalized() if off.length() > 0.01 else Vector2(1, 0)
	return Vector3(at.x + dir.x * edge, pos.y, at.z + dir.y * edge)

## 0..1 how solid it looks: full, then flickering down over the last FADE seconds.
func alpha(t: float) -> float:
	if time_left >= FADE: return 1.0
	var k := clampf(time_left / FADE, 0.0, 1.0)
	return k * (0.6 + 0.4 * (0.5 + 0.5 * sin(t * 40.0)))
