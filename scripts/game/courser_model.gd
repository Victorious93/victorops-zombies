class_name CourserModel
## v10.4 original Nightcourser pack creature: a low, four-legged runner built from primitives.
## Not based on any Activision / Call of Duty model.

const EYE := Color(1.0, 0.7, 0.18)

static var _body_mat: StandardMaterial3D
static var _claw_mat: StandardMaterial3D

static func _mats() -> void:
	if _body_mat != null: return
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.28, 0.32, 0.27)
	_body_mat.roughness = 0.78
	_body_mat.emission_enabled = true
	_body_mat.emission = Color(0.12, 0.16, 0.12)
	_body_mat.emission_energy_multiplier = 0.2
	_claw_mat = _body_mat.duplicate()
	_claw_mat.albedo_color = Color(0.18, 0.16, 0.14)

static var _halo: StandardMaterial3D
static func _halo_mat() -> StandardMaterial3D:
	if _halo == null:
		_halo = StandardMaterial3D.new(); _halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; _halo.albedo_color = Color(1.0, 0.17, 0.84, 0.55)
		_halo.albedo_texture = AtmosFx.soft_tex(); _halo.no_depth_test = false
	return _halo

## Returns [root, AnimationPlayer] in the same shape as ModelLib.character.
static func build() -> Array:
	_mats()
	var root := Node3D.new()
	root.name = "Nightcourser"
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new(); cap.radius = 0.18; cap.height = 0.85; cap.radial_segments = 8; cap.rings = 2
	body.mesh = cap; body.material_override = _body_mat
	body.rotation_degrees.x = 90.0; body.position = Vector3(0, 0.32, 0)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)
	var head := MeshInstance3D.new()
	var sph := SphereMesh.new(); sph.radius = 0.16; sph.height = 0.28; sph.radial_segments = 10; sph.rings = 6
	head.mesh = sph; head.material_override = _body_mat
	head.position = Vector3(0, 0.38, -0.42)
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(head)
	var eye_mat := UndeadLook.eye_mat(EYE)
	for sx in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		var em := SphereMesh.new(); em.radius = 0.035; em.height = 0.07; em.radial_segments = 6; em.rings = 3
		e.mesh = em; e.material_override = eye_mat
		e.position = Vector3(sx * 0.08, 0.44, -0.52)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(e)
	# v10.8 pack telegraph: a soft neon-magenta glow round the eyes so a pack reads as pairs of eyes in the
	# dark from across the street (one unshaded billboard per courser; no light, cheap on every tier)
	var halo := MeshInstance3D.new(); var hq := QuadMesh.new(); hq.size = Vector2(0.42, 0.24); halo.mesh = hq
	halo.material_override = _halo_mat(); halo.position = Vector3(0, 0.44, -0.56)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; halo.name = "EyeHalo"
	root.add_child(halo)
	var legs: Array = []
	for i in 4:
		var side := -1.0 if i < 2 else 1.0
		var fore := -1.0 if i % 2 == 0 else 1.0
		var leg := MeshInstance3D.new()
		var lm := CapsuleMesh.new(); lm.radius = 0.045; lm.height = 0.42; lm.radial_segments = 6; lm.rings = 1
		leg.mesh = lm; leg.material_override = _claw_mat
		leg.position = Vector3(side * 0.16, 0.2, fore * 0.22)
		leg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		leg.set_meta("phase", float(i))
		root.add_child(leg); legs.append(leg)
	var ap := AnimationPlayer.new()
	root.add_child(ap)
	var lib := AnimationLibrary.new()
	for pair in [["Idle", 0.8], ["Walk", 0.55], ["Run", 0.4], ["Run_Arms", 0.4], ["Punch", 0.35], ["Attack", 0.35], ["HitReact", 0.28], ["Death", 0.7], ["Crawl", 0.5]]:
		lib.add_animation(pair[0], _clip(str(pair[0]), float(pair[1])))
	ap.add_animation_library("", lib)
	root.set_meta("legs", legs)
	var pump := CourserGait.new(); root.add_child(pump)
	return [root, ap]

static func _clip(name: String, dur: float) -> Animation:
	var a := Animation.new(); a.length = dur; a.loop_mode = Animation.LOOP_LINEAR if name in ["Idle", "Walk", "Run", "Run_Arms", "Crawl"] else Animation.LOOP_NONE
	return a


class CourserGait:
	extends Node
	## Pumps the four procedural legs so the pack creature reads as a staggering run.
	var t := 0.0
	func _process(dt: float) -> void:
		t += dt
		var root := get_parent()
		if root == null or not root.has_meta("legs"): return
		for leg in root.get_meta("legs"):
			if not is_instance_valid(leg): continue
			var ph: float = float(leg.get_meta("phase"))
			leg.rotation.x = sin(t * TAU * 4.0 + ph * 1.57) * 0.55
