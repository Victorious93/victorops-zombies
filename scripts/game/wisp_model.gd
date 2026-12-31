class_name WispModel
## v10.48 original Static Wisp: a floating knot of crackling static, built from primitives in code.
## A white-blue core (the weak point) inside a flickering shell of light, three sparks circling it and
## short arcs that jump off it. No rig, no textures, no light of its own (cheap on every tier: a pack
## round can hold a dozen of them).

const CORE := Color(0.72, 0.9, 1.0)
const GLOW := Color(0.35, 0.75, 1.0)
const SPARKS := 3
const ARC_SEGS := 4
const ARC_SEG := 0.16      ## length of one piece of a bolt (m)

static var _core_mat: StandardMaterial3D
static var _shell_mat: StandardMaterial3D
static var _spark_mat: StandardMaterial3D
static var _arc_mat: StandardMaterial3D

static func _mats() -> void:
	if _core_mat != null: return
	_core_mat = StandardMaterial3D.new(); _core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.albedo_color = CORE
	_shell_mat = StandardMaterial3D.new(); _shell_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shell_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _shell_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_shell_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; _shell_mat.albedo_color = Color(GLOW.r, GLOW.g, GLOW.b, 0.32)
	_shell_mat.albedo_texture = AtmosFx.soft_tex()
	_spark_mat = _core_mat.duplicate(); _spark_mat.albedo_color = Color(0.7, 0.9, 1.0)
	_arc_mat = StandardMaterial3D.new(); _arc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _arc_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_arc_mat.albedo_color = Color(0.75, 0.95, 1.0, 1.0)

static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, name := "") -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mat; m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if name != "": m.name = name
	parent.add_child(m)
	return m

## Returns [root, AnimationPlayer] in the same shape as ModelLib.character.
static func build() -> Array:
	_mats()
	var root := Node3D.new(); root.name = "StaticWisp"
	var body := Node3D.new(); body.name = "Body"; body.position.y = ZombieTypes.WISP_CORE_Y; root.add_child(body)
	var core := SphereMesh.new(); core.radius = ZombieTypes.WISP_CORE_R; core.height = ZombieTypes.WISP_CORE_R * 2.0
	core.radial_segments = 12; core.rings = 6
	_mesh(body, core, _core_mat, Vector3.ZERO, "Core")
	var shell := QuadMesh.new(); shell.size = Vector2(1.1, 1.1)
	_mesh(body, shell, _shell_mat, Vector3.ZERO, "Shell")
	var inner := QuadMesh.new(); inner.size = Vector2(0.55, 0.55)
	_mesh(body, inner, _shell_mat, Vector3.ZERO, "Inner")
	var sparks: Array = []
	for i in SPARKS:
		var sm := SphereMesh.new(); sm.radius = 0.035; sm.height = 0.07; sm.radial_segments = 6; sm.rings = 3
		var s := _mesh(body, sm, _spark_mat)
		s.set_meta("phase", TAU * float(i) / SPARKS); sparks.append(s)
	# arcs: each a jagged bolt of ARC_SEGS short pieces, re-drawn every time it jumps off the core
	var arcs: Array = []
	var seg := BoxMesh.new(); seg.size = Vector3(0.022, 0.022, ARC_SEG)
	for i in 2:
		var a := Node3D.new(); a.visible = false; body.add_child(a)
		for k in ARC_SEGS: _mesh(a, seg, _arc_mat)
		arcs.append(a)
	var ap := AnimationPlayer.new(); root.add_child(ap)
	var lib := AnimationLibrary.new()
	for pair in [["Idle", 0.8], ["Walk", 0.55], ["Run", 0.4], ["Run_Arms", 0.4], ["Punch", 0.35], ["Attack", 0.35], ["HitReact", 0.28], ["Death", 0.4]]:
		var a := Animation.new(); a.length = float(pair[1])
		a.loop_mode = Animation.LOOP_LINEAR if pair[0] in ["Idle", "Walk", "Run", "Run_Arms"] else Animation.LOOP_NONE
		lib.add_animation(pair[0], a)
	ap.add_animation_library("", lib)
	root.set_meta("body", body); root.set_meta("sparks", sparks); root.set_meta("arcs", arcs)
	var drift := WispDrift.new(); drift.name = "Drift"; root.add_child(drift)
	return [root, ap]

## Lays the pieces of one bolt end to end from the core outward along dir, each bent a little off the last.
static func zigzag(bolt: Node3D, dir: Vector3) -> void:
	var at := dir * ZombieTypes.WISP_CORE_R
	var d := dir
	for piece in bolt.get_children():
		var side := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		d = (d + side * randf_range(-0.9, 0.9) + d.cross(side) * randf_range(-0.6, 0.6)).normalized()
		var mid := at + d * ARC_SEG * 0.5
		(piece as Node3D).transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT), mid)
		at += d * ARC_SEG

## Bob height (m) above the hover point at time t, for a wisp whose own phase is ph.
static func bob(t: float, ph: float) -> float:
	return sin(t * 2.3 + ph) * 0.12 + sin(t * 5.1 + ph * 1.7) * 0.03

## Shell brightness 0..1 at time t: a steady glow with fast static flicker that never goes dark.
static func flicker(t: float, ph: float) -> float:
	var n := sin(t * 37.0 + ph) * sin(t * 23.0 + ph * 2.0)
	return clampf(0.78 + 0.22 * n, 0.55, 1.0)


class WispDrift:
	extends Node
	## Bobs the body, spins the sparks round the core and fires a short arc now and then.
	var t := 0.0
	var ph := randf() * TAU
	var arc_cd := 0.0
	func _process(dt: float) -> void:
		t += dt
		var root := get_parent()
		if root == null or not root.has_meta("body"): return
		var body: Node3D = root.get_meta("body")
		if not is_instance_valid(body): return
		body.position.y = ZombieTypes.WISP_CORE_Y + WispModel.bob(t, ph)
		var f := WispModel.flicker(t, ph)
		body.scale = Vector3.ONE * (0.92 + 0.08 * f)
		for s in root.get_meta("sparks"):
			if not is_instance_valid(s): continue
			var a: float = float(s.get_meta("phase")) + t * 4.2
			s.position = Vector3(cos(a) * 0.28, sin(a * 1.3) * 0.12, sin(a) * 0.28)
		arc_cd -= dt
		for a in root.get_meta("arcs"):
			if not is_instance_valid(a): continue
			if arc_cd <= 0.0 and randf() < 0.5:
				a.visible = true
				WispModel.zigzag(a, Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized())
			elif arc_cd < -0.06:
				a.visible = false
		if arc_cd < -0.06: arc_cd = randf_range(0.15, 0.6)
