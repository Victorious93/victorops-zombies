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
const SLAM_TIME := 0.16      ## v7.7 repair feel: plank flies from the player's hands into place
const SLAM_FROM := Vector3(0.0, -0.55, -0.9)   ## start offset (local; -Z is inside, toward the player)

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
			add_child(st); pair.append(st)
		stubs.append(pair)
	inside_point = to_global(Vector3(0, 0, -1.0))
	outside_point = to_global(Vector3(0, 0, 1.1))
	spawn_point = to_global(Vector3(randf_range(-2, 2), 0, 7.0))
	refresh()

func refresh() -> void:
	var n := bar.planks()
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
		_stub = StandardMaterial3D.new(); _stub.albedo_color = Color(0.62, 0.46, 0.3); _stub.roughness = 0.95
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
	mi.position = r.origin + SLAM_FROM; mi.rotation = Vector3(0.9, randf_range(-0.5, 0.5), r.basis.get_euler().z + randf_range(-0.6, 0.6))
	var tw := create_tween()
	tw.tween_property(mi, "transform", r.translated_local(Vector3(0, 0, 0.05)), SLAM_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mi, "transform", r, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	return to_global(r.origin)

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
	tw.chain().tween_property(loose, "position", Vector3(out.x, 0.05, out.z + 0.6), 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_interval(2.5)
	tw.chain().tween_callback(loose.queue_free)
