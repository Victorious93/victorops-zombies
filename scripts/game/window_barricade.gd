class_name WindowBarricade
extends Node3D
## Visual + state for one boarded window. Local X runs along the wall, local +Z points outside.

var id := ""
var area := ""
var bar := Barricade.new()
var width := 1.6
var planks: Array = []
var inside_point: Vector3
var outside_point: Vector3
var spawn_point: Vector3

var rest: Array = []   ## each plank's nailed-in transform (slam_plank animates back to it)
var stubs: Array = []  ## v10.5: per plank slot, the two splintered stubs left nailed to the frame once it is torn off
const SLAM_TIME := 0.26      ## v10.6: a board flies up from the ground outside (or the player's hands) into place
var debris: Array = []        ## v10.6: torn boards lying on the ground outside, oldest first (one per torn slot)
const MAX_DEBRIS := 6
const FLASH_ALPHA := 0.85     ## v10.7 rebuild pulse strength (was 0.55)
const FLASH_HOLD := 0.12      ## full-strength hold before the fade
const FLASH_FADE := 0.7       ## fade time (was 0.45)
const FLASH_LIGHT := 2.6      ## v10.9: a short cyan light pop on the wall around the nailed board
const FLASH_RANGE := 2.4
signal plank_flashed(mi: MeshInstance3D)
var flash_count := 0           ## v10.9: capture hook (shots wait for this to tick, then grab the peak)
static var light_pop_on := true     ## v10.10 capture toggle (before/after shots)
static var capture_hold := 0.0 ## v10.9: captures stretch the full-strength hold so the shot lands on the peak
var climbers: Array = []      ## v10.6.1 undead currently climbing through this window
var gate_cd := 0.0            ## v10.6.1 seconds until another climb may start here

func _physics_process(dt: float) -> void:
	gate_cd = maxf(0.0, gate_cd - dt)

func climbing_count() -> int:
	climbers = climbers.filter(func(z): return is_instance_valid(z) and z.state == Zombie.State.VAULT)
	return climbers.size()

func begin_climb(z: Node) -> void:
	climbers.append(z); gate_cd = WindowClimb.ENTRY_GAP
const SLAM_FROM := Vector3(0.0, -0.55, -0.9)   ## start offset (local; -Z is inside, toward the player)

## v10.42: how far outside zombies start (7 m on the street; an upstairs window's are on its balcony).
var spawn_out := 7.0
var spawn_spread := 2.0

func build(p_width: float) -> void:
	width = p_width
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.24, 0.14); wood.roughness = 0.9
	for i in bar.max_planks:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(width + 0.35, 0.15, 0.06)
		mi.mesh = bm; mi.material_override = wood
		mi.position = Vector3(0, 1.12 + i * 0.18, 0.16 + (i % 2) * 0.04)
		mi.rotation.z = randf_range(-0.18, 0.18)
		add_child(mi); planks.append(mi); rest.append(mi.transform)
		# v10.5: nail heads on both ends of the plank (ride with it when it is ripped or slammed back)
		for sx: float in [-1.0, 1.0]:
			var nail := MeshInstance3D.new(); var nm := BoxMesh.new(); nm.size = Vector3(0.035, 0.035, 0.02); nail.mesh = nm
			nail.material_override = _nail_mat(); nail.position = Vector3(sx * (width * 0.5 + 0.08), 0.0, -0.035)
			mi.add_child(nail)
		# splintered stubs that stay on the frame after this plank is torn away
		var pair: Array = []
		for sx: float in [-1.0, 1.0]:
			var st := MeshInstance3D.new(); var sm := BoxMesh.new()
			sm.size = Vector3(UndeadEntry.STUB_LEN, 0.13, 0.05); st.mesh = sm; st.material_override = _stub_mat()
			st.position = Vector3(sx * (width * 0.5 + 0.175 - UndeadEntry.STUB_LEN * 0.5), mi.position.y, mi.position.z)
			st.rotation.z = mi.rotation.z + randf_range(-0.25, 0.25); st.visible = false
			# v10.6 jagged pale splinter at the torn end so a ripped slot reads from across the room
			var tip := MeshInstance3D.new(); var tm := BoxMesh.new(); tm.size = Vector3(0.16, 0.05, 0.04); tip.mesh = tm
			tip.material_override = _stub_mat(); tip.position = Vector3(-sx * UndeadEntry.STUB_LEN * 0.5, 0.03, 0.0); tip.rotation.z = sx * 0.55
			st.add_child(tip)
			add_child(st); pair.append(st)
		stubs.append(pair)
	inside_point = to_global(Vector3(0, 0, -1.0))
	outside_point = to_global(Vector3(0, 0, 1.1))
	spawn_point = to_global(Vector3(randf_range(-spawn_spread, spawn_spread), 0, spawn_out))
	refresh()

func refresh() -> void:
	var n := bar.planks()
	trim_debris()
	for i in planks.size():
		planks[i].visible = i < n
		if i < stubs.size():
			for st in stubs[i]: st.visible = UndeadEntry.stub_visible(i, n)

static var _nail: StandardMaterial3D
static func _nail_mat() -> StandardMaterial3D:
	if _nail == null:
		_nail = StandardMaterial3D.new(); _nail.albedo_color = Color(0.22, 0.22, 0.24); _nail.metallic = 0.8; _nail.roughness = 0.4
	return _nail
static var _stub: StandardMaterial3D
static func _stub_mat() -> StandardMaterial3D:
	if _stub == null:   # paler, freshly split wood so torn slots read against the dark frame
		_stub = StandardMaterial3D.new(); _stub.albedo_color = Color(0.82, 0.64, 0.42); _stub.roughness = 0.95
		_stub.emission_enabled = true; _stub.emission = Color(0.25, 0.18, 0.1)   # v10.6: still reads in a dark alley
	return _stub

## World points of plank i's two nails (for the rebuild glint).
func nail_points(i: int) -> Array:
	if i < 0 or i >= rest.size(): return []
	var r: Transform3D = rest[i]
	return [to_global(r * Vector3(-(width * 0.5 + 0.08), 0, -0.035)), to_global(r * Vector3(width * 0.5 + 0.08, 0, -0.035))]

## Unit normal pointing from the window toward the inside (where the player rebuilds from).
func inside_normal() -> Vector3:
	return -global_transform.basis.z.normalized()

func center() -> Vector3:
	return global_position + Vector3(0, 1.0, 0)

## Repair feel: plank i swings in from the player's side, slams onto the frame with a small overshoot.
## Returns the world point of impact (for dust/splinters).
func slam_plank(i: int) -> Vector3:
	if i < 0 or i >= planks.size(): return center()
	var mi: MeshInstance3D = planks[i]; var r: Transform3D = rest[i]
	mi.visible = true
	var from := Transform3D(Basis.from_euler(Vector3(0.9, randf_range(-0.5, 0.5), r.basis.get_euler().z + randf_range(-0.6, 0.6))), r.origin + SLAM_FROM)
	var d := take_debris()   # classic rebuild: the torn board flies back up off the ground outside
	if d != null:
		from = d.transform; d.queue_free()
	mi.transform = from
	var tw := create_tween()
	tw.tween_method(func(a: float): mi.transform = _fly(from, r.translated_local(Vector3(0, 0, 0.05)), a), 0.0, 1.0, SLAM_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mi, "transform", r, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func(): flash_plank(mi))
	return to_global(r.origin)

## Arc between two transforms (lifts over the sill instead of cutting through the wall).
static func _fly(a: Transform3D, b: Transform3D, k: float) -> Transform3D:
	var o := a.origin.lerp(b.origin, k) + Vector3(0, 0.6 * sin(k * PI), 0)
	return Transform3D(a.basis.slerp(b.basis, k), o)

## v10.6 rebuild read: the freshly nailed board pulses fleet cyan for a moment.
func flash_plank(mi: MeshInstance3D) -> void:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	# v10.7: brighter, longer pulse (HDR cyan so Medium/High glow picks it up; unshaded so Low still reads it)
	m.albedo_color = Color(0.25, 1.4, 1.8, FLASH_ALPHA); mi.material_overlay = m
	var lt := OmniLight3D.new(); lt.light_energy = 0.0 if not light_pop_on else FLASH_LIGHT; lt.light_color = Color(0.2, 0.9, 1.0); lt.omni_range = FLASH_RANGE
	lt.shadow_enabled = false; lt.name = "FlashLight"; mi.add_child(lt); lt.position = Vector3(0, 0, 0.25)
	flash_count += 1; plank_flashed.emit(mi)
	var tw := create_tween()
	tw.tween_interval(FLASH_HOLD + capture_hold)
	tw.tween_property(m, "albedo_color:a", 0.0, FLASH_FADE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(lt, "light_energy", 0.0, FLASH_FADE * 0.6)
	tw.tween_callback(lt.queue_free)
	tw.tween_callback(func(): if mi.material_overlay == m: mi.material_overlay = null)

## Removes and returns the newest board lying outside (null when none).
func take_debris() -> MeshInstance3D:
	while not debris.is_empty():
		var d = debris.pop_back()
		if is_instance_valid(d):
			var tw = d.get_meta("tw", null)
			if tw is Tween and (tw as Tween).is_valid(): (tw as Tween).kill()
			return d
	return null

## Keeps exactly one board on the ground per torn slot (a full refill, e.g. a power-up, clears them).
func trim_debris() -> void:
	var keep := clampi(bar.max_planks - bar.planks(), 0, MAX_DEBRIS)
	debris = debris.filter(func(d): return is_instance_valid(d))
	while debris.size() > keep:
		var d = debris.pop_front(); d.queue_free()

## Zombie rips the top plank: a loose copy is yanked outward, spins, drops and fades.
func rip_plank() -> void:
	var n := bar.planks()  # planks left before this rip
	if n <= 0 or n > planks.size(): refresh(); return
	var src: MeshInstance3D = planks[n - 1]
	var loose := MeshInstance3D.new(); loose.mesh = src.mesh; loose.material_override = src.material_override
	add_child(loose); loose.transform = src.transform
	var out := src.position + Vector3(randf_range(-0.4, 0.4), 0.25, 0.9)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(loose, "position", out, 0.18).set_ease(Tween.EASE_OUT)
	tw.tween_property(loose, "rotation", Vector3(randf_range(-1, 1), randf_range(-1.5, 1.5), randf_range(-2, 2)), 0.7)
	# v10.6: it lands flat on the ground outside and stays there until the window is rebuilt
	var rest_rot := Vector3(0.0, randf_range(-0.6, 0.6), randf_range(-0.15, 0.15))
	var land := Vector3(out.x + randf_range(-0.3, 0.3), 0.04 + 0.05 * debris.size(), out.z + 0.5 + randf_range(0.0, 0.5))
	tw.chain().tween_property(loose, "position", land, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(loose, "rotation", rest_rot, 0.45)
	loose.set_meta("tw", tw)
	debris.append(loose)
	if debris.size() > MAX_DEBRIS: (debris.pop_front() as Node).queue_free()
