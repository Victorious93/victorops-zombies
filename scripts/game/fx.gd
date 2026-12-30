class_name Fx
extends Node3D
## Pooled-ish visual effects: blood floor pools, wall bullet holes, gibs, sparks, shells,
## splinters, explosions, points popups. Floor/wall "decals" are oriented quads so they also
## work on the gl_compatibility renderer (which has no Decal support).

const MAX_DECALS := 48
const MAX_GIBS := 30
const MAX_SPLATS := 40
const MAX_SPARK_EMITTERS := 48
var splats_alive: Array = []
var sparks_alive: Array = []
var game
var decals: Array = []
var gibs_alive: Array = []
var particle_scale := 1.0
var kills_pop := 0     ## v10.9 count of kill flash pops
var kills_burst := 0   ## v10.7 count of kill bursts (self-check)
var _blood_tex: Texture2D
var _hole_tex: Texture2D
var _soft_tex: Texture2D
var _mats := {}

func _ready() -> void:
	_blood_tex = _radial(Color(0.2, 0.0, 0.01, 0.95), Color(0.1, 0.0, 0.0, 0.0), 128, true)
	_hole_tex = _crater_tex()
	_soft_tex = _radial(Color(1, 1, 1, 1), Color(1, 1, 1, 0), 32, false)

func _radial(a: Color, b: Color, size: int, splat: bool) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = size
	var blobs: Array = []
	if splat:
		for i in 9: blobs.append([Vector2(rng.randf_range(0.2, 0.8), rng.randf_range(0.2, 0.8)) * size, rng.randf_range(0.08, 0.22) * size])
	for y in size:
		for x in size:
			var p := Vector2(x, y)
			var d := p.distance_to(Vector2(size, size) / 2) / (size / 2.0)
			var v := clampf(1.0 - d, 0, 1)
			for bl in blobs: v = maxf(v, clampf(1.0 - p.distance_to(bl[0]) / bl[1], 0, 1))
			v = smoothstep(0.0, 0.35, v)
			img.set_pixel(x, y, b.lerp(a, v))
	return ImageTexture.create_from_image(img)

## v10.2: a dark pit with a pale raised rim and a few hairline cracks, so holes read on both High and Low.
func _crater_tex() -> Texture2D:
	var n := 48
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 42
	var cracks: Array = []
	for i in 5: cracks.append(rng.randf() * TAU)
	var mid := Vector2(n, n) / 2.0
	for y in n:
		for x in n:
			var p := Vector2(x, y) - mid
			var d := p.length() / (n / 2.0)
			var a := 0.0
			if d < 0.22: a = 1.0
			elif d < 0.38: a = lerpf(1.0, 0.55, (d - 0.22) / 0.16)
			elif d < 0.55: a = lerpf(0.55, 0.85, (d - 0.38) / 0.17)   # raised rim
			elif d < 1.0: a = lerpf(0.55, 0.0, (d - 0.55) / 0.45)
			var ang := atan2(p.y, p.x)
			for c in cracks:
				var da := absf(wrapf(ang - c, -PI, PI))
				if da < 0.08 and d > 0.2 and d < 0.92: a = maxf(a, 0.7 * (1.0 - d))
			var col := Color(0.04, 0.035, 0.03, a) if d < 0.4 else Color(0.16, 0.14, 0.11, a)
			if d < 0.22: col = Color(0.02, 0.02, 0.02, a)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _quad_mat(key: String, tex: Texture2D, color := Color.WHITE, unshaded := false, additive := false) -> StandardMaterial3D:
	if _mats.has(key): return _mats[key]
	var m := StandardMaterial3D.new(); m.albedo_texture = tex; m.albedo_color = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.3
	if unshaded: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if additive: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mats[key] = m
	return m

func _add_decal(n: Node3D) -> void:
	decals.append(n)
	while decals.size() > MAX_DECALS:
		var old = decals.pop_front()   # may already be gone (a decal can be freed elsewhere): no typed assign
		if is_instance_valid(old): old.queue_free()

## Flat quad aligned to a surface normal.
func surface_quad(at: Vector3, normal: Vector3, size: float, mat: Material, life := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(size, size); mi.mesh = q
	mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var up := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	mi.global_position = at + normal * 0.012
	mi.look_at(at + normal * 2.0, up)
	mi.rotate_object_local(Vector3.FORWARD, randf() * TAU)
	if life > 0.0: get_tree().create_timer(life).timeout.connect(mi.queue_free)
	else: _add_decal(mi)
	return mi

func bullet_hole(at: Vector3, normal: Vector3, heavy := false) -> void:
	var sz := randf_range(CombatLook.HOLE_SIZE_MIN, CombatLook.HOLE_SIZE_MAX) * (CombatLook.HOLE_HEAVY if heavy else 1.0)
	surface_quad(at, normal, sz, _quad_mat("hole", _hole_tex))
	# unshaded impact flash (reads on Low, where post-process glow is off)
	surface_quad(at, normal, CombatLook.IMPACT_FLASH_SIZE * (1.3 if heavy else 1.0), _quad_mat("impact_flash", _soft_tex, Color(1.0, 0.85, 0.45, 0.95), true, true), CombatLook.IMPACT_FLASH_TIME)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.8, 0.45); l.light_energy = CombatLook.IMPACT_LIGHT_ENERGY * (1.3 if heavy else 1.0)
	l.omni_range = CombatLook.IMPACT_LIGHT_RANGE; l.shadow_enabled = false
	add_child(l); l.global_position = at + normal * 0.05
	var tl := create_tween(); tl.tween_property(l, "light_energy", 0.0, CombatLook.IMPACT_LIGHT_TIME); tl.tween_callback(l.queue_free)
	# hot spark streaks
	sparks(at, normal, Color(1.0, 0.8, 0.45), CombatLook.spark_count(heavy, 1.0), 0.26, 7.0)
	sparks(at, normal, Color(1.0, 0.95, 0.8), 4 if heavy else 3, 0.08, 2.2, 0.07)
	# v7.12 fix3: dust puffs within arm's reach of the camera fill the screen as dark blobs
	# (fast guns hitting a nearby barricade/wall), so only spawn them a safe distance away.
	if near_camera(at): return
	sparks(at, normal, Color(0.48, 0.44, 0.38), CombatLook.dust_count(heavy, 1.0), 0.6, 2.4, 0.07)
	if heavy: sparks(at, normal, Color(0.28, 0.25, 0.21), 6, 0.85, 3.2, 0.04)

## Brief unshaded flesh burst at a hit (visual only; blood decals stay on blood_hit).
func flesh_flash(at: Vector3, dir: Vector3) -> void:
	var n := (-dir if dir.length() > 0.01 else Vector3.UP).normalized()
	surface_quad(at, n, CombatLook.FLESH_FLASH_SIZE, _quad_mat("flesh_flash", _soft_tex, Color(0.85, 0.12, 0.08, 0.9), true, true), CombatLook.FLESH_FLASH_TIME)
	sparks(at, n, Color(0.75, 0.05, 0.04), 6, 0.2, 3.0, 0.035)

const PUFF_MIN_DIST := 2.5
func near_camera(at: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	return cam != null and cam.global_position.distance_to(at) < PUFF_MIN_DIST

## Big arterial burst for head/limb pops.
func blood_burst(at: Vector3, dir: Vector3, big := true) -> void:
	sparks(at, (dir + Vector3.UP * 0.6).normalized(), Color(0.6, 0.0, 0.0), 26 if big else 14, 0.55, 5.0, 0.05)
	sparks(at, Vector3.UP, Color(0.35, 0.0, 0.01), 12, 0.9, 2.0, 0.09)
	blood_hit(at, dir)

## Dirt spray when a zombie claws out of the ground.
func dirt_burst(at: Vector3) -> void:
	sparks(at + Vector3.UP * 0.1, Vector3.UP, Color(0.22, 0.17, 0.11), 18, 0.9, 3.5, 0.07)
	sparks(at + Vector3.UP * 0.1, Vector3.UP, Color(0.3, 0.26, 0.2), 10, 1.4, 1.2, 0.14)

func blood_hit(at: Vector3, dir: Vector3) -> void:
	sparks(at, -dir, Color(0.55, 0.0, 0.0), 8, 0.25, 2.5)
	# spatter on the floor / wall behind
	var space := get_world_3d().direct_space_state
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + dir * 2.5 + Vector3.DOWN * 1.2, 1))
	# v7.12 fix2: only splat on static world geometry (never on zombie bodies, which read as dark
	# blobs floating over them), and recycle a fixed pool so rapid fire can't stack splats.
	if not r.is_empty() and r.collider is StaticBody3D:
		var q := surface_quad(r.position, r.normal, randf_range(0.3, 0.6), _quad_mat("blood", _blood_tex))
		splats_alive.append(q)
		while splats_alive.size() > MAX_SPLATS:
			var old = splats_alive.pop_front()
			if is_instance_valid(old): old.queue_free()

## v7.14 blood trail marks behind wounded/crawling zombies: a capped ring of reused quads
## (BloodTrail.MAX_TRAIL), one shared material, no shadows, no per-drop allocation once warm.
var trail_ring := BloodTrail.Ring.new(BloodTrail.MAX_TRAIL)
var trail_marks: Array = []
var _trail_mesh: QuadMesh
func trail_mark(at: Vector3, dir: Vector3, size: Vector2) -> MeshInstance3D:
	var i := trail_ring.take()
	var mi: MeshInstance3D = trail_marks[i] if i < trail_marks.size() else null
	if mi == null or not is_instance_valid(mi):
		if _trail_mesh == null:
			_trail_mesh = QuadMesh.new(); _trail_mesh.size = Vector2.ONE; _trail_mesh.orientation = PlaneMesh.FACE_Y
		mi = MeshInstance3D.new(); mi.mesh = _trail_mesh
		mi.material_override = _quad_mat("trail", _blood_tex, Color(0.75, 0.75, 0.75, 0.85))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if i < trail_marks.size(): trail_marks[i] = mi
		else: trail_marks.append(mi)
	dir.y = 0
	var yaw := atan2(dir.x, dir.z) if dir.length() > 0.01 else randf() * TAU
	mi.global_transform = Transform3D(Basis(Vector3.UP, yaw + randf_range(-0.25, 0.25)).scaled(Vector3(size.x, 1.0, size.y)), Vector3(at.x, at.y + 0.015 + i * 0.0004, at.z))
	mi.visible = true
	return mi

func blood_pool(at: Vector3) -> void:
	var m := surface_quad(at + Vector3.UP * 0.01, Vector3.UP, 0.2, _quad_mat("blood", _blood_tex))
	var tw := create_tween(); tw.tween_property(m, "scale", Vector3.ONE * randf_range(3.5, 5.5), 2.4).set_ease(Tween.EASE_OUT)

func sparks(at: Vector3, normal: Vector3, color: Color, amount: int, life := 0.18, spd := 4.0, size := 0.03) -> void:
	sparks_alive = sparks_alive.filter(func(e): return is_instance_valid(e))
	if sparks_alive.size() >= MAX_SPARK_EMITTERS: return
	if color.r <= 0.8 and near_camera(at): return   # dark (alpha-blended) puffs never right in the player's face
	var p := CPUParticles3D.new(); sparks_alive.append(p)
	p.one_shot = true; p.emitting = false; p.amount = maxi(1, int(amount * particle_scale)); p.lifetime = life
	p.explosiveness = 1.0; p.direction = normal; p.spread = 50.0
	p.initial_velocity_min = spd * 0.5; p.initial_velocity_max = spd; p.gravity = Vector3(0, -9, 0)
	var q := QuadMesh.new(); q.size = Vector2(size, size); p.mesh = q
	p.scale_amount_min = 0.6; p.scale_amount_max = 1.4
	var m := _quad_mat("spark_%s" % color.to_html(), _soft_tex, color, true, color.r > 0.8)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	p.material_override = m
	add_child(p); p.global_position = at; p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)

func splinters(at: Vector3) -> void:
	sparks(at, Vector3.UP, Color(0.45, 0.3, 0.15), 10, 0.5, 3.0)

## Chunky physics gibs (dark red boxes) that settle and fade.
func gibs(at: Vector3, n: int, z: Node3D = null, force := Vector3.ZERO) -> void:
	n = maxi(1, int(n * particle_scale))
	var flesh: StandardMaterial3D = _mats.get("gib")
	if flesh == null:
		flesh = StandardMaterial3D.new(); flesh.albedo_color = Color(0.32, 0.03, 0.03); flesh.roughness = 0.25
		_mats.gib = flesh
	for i in n:
		var rb := RigidBody3D.new(); rb.collision_layer = 0; rb.collision_mask = 1; rb.mass = 0.3
		var s := randf_range(0.07, 0.16)
		var cs := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3.ONE * s; cs.shape = sh; rb.add_child(cs)
		var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(s, s * randf_range(0.6, 1.4), s); mi.mesh = bm
		mi.material_override = flesh; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; rb.add_child(mi)
		add_child(rb); rb.global_position = at + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.2), randf_range(-0.2, 0.2))
		rb.linear_velocity = Vector3(randf_range(-3, 3), randf_range(2, 5), randf_range(-3, 3)) + force * 0.4
		rb.angular_velocity = Vector3(randf_range(-10, 10), randf_range(-10, 10), randf_range(-10, 10))
		gibs_alive.append(rb)
		var rid := rb.get_instance_id()
		get_tree().create_timer(randf_range(4.0, 6.0)).timeout.connect(func():
			var o := instance_from_id(rid)
			if o: (o as Node).queue_free()
			gibs_alive = gibs_alive.filter(func(g): return is_instance_valid(g)))
	while gibs_alive.size() > MAX_GIBS:
		var old = gibs_alive.pop_front()
		if is_instance_valid(old): old.queue_free()
	sparks(at, Vector3.UP, Color(0.5, 0.0, 0.0), 14, 0.4, 4.0)

## Ejected brass: a small cylinder thrown right/up from the viewmodel, then dropped in world.
func shell(from: Vector3, right: Vector3, up: Vector3, big := false) -> void:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.006 if not big else 0.01; cm.bottom_radius = cm.top_radius; cm.height = 0.025 if not big else 0.05
	cm.radial_segments = 6; cm.rings = 1; mi.mesh = cm
	var brass: StandardMaterial3D = _mats.get("brass")
	if brass == null:
		brass = StandardMaterial3D.new(); brass.albedo_color = Color(0.85, 0.62, 0.25) if true else Color.RED; brass.metallic = 0.9; brass.roughness = 0.3
		_mats.brass = brass
	mi.material_override = brass; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); mi.global_position = from
	var vel := right * randf_range(1.6, 2.4) + up * randf_range(1.2, 2.0)
	var spin := Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
	var state := {v = vel, t = 0.0, bounced = false}
	var tick := func(dt: float) -> bool:
		state.t += dt
		state.v.y -= 9.8 * dt
		mi.global_position += state.v * dt
		mi.rotation += spin * dt
		if not state.bounced and state.t > 0.45:
			state.bounced = true
			if game and game.player and mi.global_position.distance_to(game.player.global_position) < 4.0:
				game.sfx.play_at("shell%d" % (randi() % 2 + 1), mi.global_position, -14, randf_range(0.9, 1.2))
		return state.t > 0.8
	_movers.append([mi, tick])

var _movers: Array = []
func _process(dt: float) -> void:
	_update_shocks(dt)
	for m in _movers.duplicate():
		if not is_instance_valid(m[0]) or m[1].call(dt):
			if is_instance_valid(m[0]): m[0].queue_free()
			_movers.erase(m)

func explosion(at: Vector3, radius: float) -> void:
	var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = radius * 0.6; sm.height = radius * 1.2
	sm.radial_segments = 12; sm.rings = 6; mi.mesh = sm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.55, 0.15, 0.85); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mi.material_override = m; add_child(mi); mi.global_position = at; mi.scale = Vector3.ONE * 0.2
	var tw := create_tween(); tw.tween_property(mi, "scale", Vector3.ONE, 0.18); tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.45)
	tw.tween_callback(mi.queue_free)
	var l := OmniLight3D.new(); l.light_color = Color(1, 0.6, 0.25); l.light_energy = 6.0; l.omni_range = radius * 2.5
	add_child(l); l.global_position = at + Vector3.UP * 0.5
	var tl := create_tween(); tl.tween_property(l, "light_energy", 0.0, 0.4); tl.tween_callback(l.queue_free)
	sparks(at, Vector3.UP, Color(1.0, 0.7, 0.3), 24, 0.6, 9.0)
	sparks(at, Vector3.UP, Color(0.15, 0.13, 0.12), 16, 1.2, 3.0)
	surface_quad(at + Vector3.UP * 0.02, Vector3.UP, radius * 0.9, _quad_mat("scorch", _hole_tex, Color(1, 1, 1, 0.85)))

## Floating "+N" points popup in world space.
func popup(at: Vector3, text: String, color := Color(1.0, 0.86, 0.3)) -> void:
	var l := Label3D.new(); l.text = text; l.font_size = 44; l.pixel_size = 0.004; l.outline_size = 10
	l.modulate = color; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.shaded = false
	add_child(l); l.global_position = at + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
	var tw := create_tween(); tw.tween_property(l, "global_position:y", at.y + 0.8, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.tween_callback(l.queue_free)

## v10.15 points popup: size and colour by gain (PopupLook), pops in with a little overshoot, then rises and fades.
func points_popup(at: Vector3, gain: int) -> void:
	if not PopupLook.enabled:
		popup(at, "+%d" % gain); return
	var l := Label3D.new(); l.text = "+%d" % gain; l.font_size = PopupLook.font_size(gain); l.pixel_size = 0.004; l.outline_size = 14
	l.modulate = PopupLook.color(gain); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.shaded = false
	add_child(l); l.global_position = at + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)); l.scale = Vector3.ONE * 0.6
	var ts := l.create_tween()
	ts.tween_method(func(t: float): l.scale = Vector3.ONE * PopupLook.pop_scale(t), 0.0, 0.2, 0.2)
	var tw := create_tween(); tw.tween_property(l, "global_position:y", at.y + PopupLook.rise(gain), 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.45)
	tw.tween_callback(l.queue_free)

## v10.1 Brute slam impact: a dust shockwave ring that rolls out past the danger radius, a low dust
## sheet, a short hot flash and a cracked scorch left on the ground. All quads/one torus, no shaders.
var shocks: Array = []   ## {ring, mat, sheet, sheet_mat, t, r, at}
func shockwave(at: Vector3, slam_radius: float) -> void:
	var ring := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.86; tm.outer_radius = 1.0; tm.rings = 32; tm.ring_segments = 4
	ring.mesh = tm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.62, 0.56, 0.5, 0.9); ring.material_override = m; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring); ring.global_position = at + Vector3.UP * 0.12
	var sheet := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2.ONE * 2.0; sheet.mesh = pm
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = _soft_tex; sm.albedo_color = Color(0.45, 0.42, 0.4, 0.55); sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sheet.material_override = sm; sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet); sheet.global_position = at + Vector3.UP * 0.3
	shocks.append({ring = ring, mat = m, sheet = sheet, sheet_mat = sm, t = 0.0, r = slam_radius})
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.55, 0.4); l.light_energy = 4.0; l.omni_range = slam_radius * 2.2
	add_child(l); l.global_position = at + Vector3.UP * 0.6
	var tl := create_tween(); tl.tween_property(l, "light_energy", 0.0, 0.35); tl.tween_callback(l.queue_free)
	surface_quad(at + Vector3.UP * 0.02, Vector3.UP, slam_radius * 0.75, _quad_mat("slam_crack", _crack_tex(), Color(1, 1, 1, 0.9)))
	sparks(at + Vector3.UP * 0.1, Vector3.UP, Color(0.3, 0.27, 0.24), int(20 * maxf(particle_scale, 0.4)), 0.9, 4.5, 0.08)

func _update_shocks(dt: float) -> void:
	for s in shocks.duplicate():
		s.t += dt
		var a := DuskLook.shock_alpha(s.t)
		if a <= 0.0:
			s.ring.queue_free(); s.sheet.queue_free(); shocks.erase(s); continue
		var r := DuskLook.shock_radius(s.t, s.r)
		s.ring.scale = Vector3(r, 1.0 + 2.0 * a, r); s.mat.albedo_color.a = a
		s.sheet.scale = Vector3.ONE * r * 0.9; s.sheet_mat.albedo_color.a = a * 0.6

var _crack: Texture2D
## Radial crack pattern for the slam decal (generated once): dark jagged spokes over a soft scorch.
func _crack_tex() -> Texture2D:
	if _crack: return _crack
	var n := 96; var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new(); rng.seed = 1010
	var spokes: Array = []
	for i in 9: spokes.append(TAU * i / 9.0 + rng.randf_range(-0.25, 0.25))
	for y in n:
		for x in n:
			var p := Vector2(x, y) - Vector2(n, n) / 2.0
			var d := p.length() / (n / 2.0)
			var ang := atan2(p.y, p.x)
			var a := clampf(0.55 - d * 0.6, 0.0, 0.55)   # soft scorch
			for s in spokes:
				var da := absf(wrapf(ang - s - sin(d * 9.0 + s) * 0.08, -PI, PI))
				if da * d * n * 0.5 < 1.4 * (1.0 - d) + 0.3 and d < 0.95: a = maxf(a, 0.95 * (1.0 - d * 0.7))
			img.set_pixel(x, y, Color(0.04, 0.035, 0.03, a))
	_crack = ImageTexture.create_from_image(img)
	return _crack

## v10.5 grave scar: a churned-dirt crater where an undead clawed out of the ground. It stays a few
## seconds (UndeadEntry.SCAR_LIFE) and then sinks away, so a crowd's rise points read on the street.
var scars_made := 0
var _scar_tex: Texture2D
func grave_scar(at: Vector3) -> MeshInstance3D:
	scars_made += 1
	if _scar_tex == null: _scar_tex = _radial(Color(0.36, 0.26, 0.16, 0.97), Color(0.24, 0.17, 0.1, 0.0), 64, true)
	var m := surface_quad(Vector3(at.x, at.y + 0.01, at.z), Vector3.UP, randf_range(1.3, 1.7), _quad_mat("grave_scar", _scar_tex), UndeadEntry.SCAR_LIFE)
	surface_quad(Vector3(at.x, at.y + 0.014, at.z), Vector3.UP, 0.8, _quad_mat("grave_pit", _hole_tex, Color(0.7, 0.6, 0.5, 0.9)), UndeadEntry.SCAR_LIFE)
	m.scale = Vector3.ONE * 0.7
	var tw := create_tween()
	tw.tween_property(m, "scale", Vector3.ONE, 0.5).set_ease(Tween.EASE_OUT)
	tw.tween_interval(UndeadEntry.SCAR_LIFE * 0.7 - 0.5)
	tw.tween_property(m, "scale", Vector3.ONE * 0.05, UndeadEntry.SCAR_LIFE * 0.3 - 0.1).set_ease(Tween.EASE_IN)
	return m

## v10.5 rebuild: a quick hot glint where each nail goes in.
## v10.7 rebuild read: a short burst of fleet-cyan sparks off a freshly nailed board (cheap one-shot particles).
func rebuild_burst(at: Vector3, normal: Vector3) -> void:
	sparks(at, normal + Vector3.UP * 0.4, Color(0.3, 1.0, 1.0), 14, 0.35, 2.6, 0.05)

## v10.7 kill read: original neon "soul spark" burst where an undead drops, magenta on a body kill, cyan on a
## headshot, so a kill reads at a glance in a crowd. Uses the shared spark pool (capped emitters).
func kill_burst(at: Vector3, headshot: bool) -> void:
	sparks(at, Vector3.UP, Color(0.4, 1.0, 1.0) if headshot else Color(1.0, 0.35, 0.9), 16 if headshot else 10, 0.5, 3.2, 0.06)
	kills_burst += 1
	kill_pop(at, headshot)

## v10.9 kill flash: a quick neon bloom that swells and vanishes where the undead falls
## (cyan, bigger for a headshot; magenta for a body kill). One additive quad, cheap on every tier.
static var kill_flash_on := true   ## v10.10 capture toggle (before/after shots)

func kill_pop(at: Vector3, headshot: bool) -> void:
	if not kill_flash_on: return
	var c := Color(0.3, 1.5, 1.8, 0.9) if headshot else Color(1.6, 0.35, 1.3, 0.8)
	pop(at, c, 2.4 if headshot else 1.7)
	kills_pop += 1

## v10.10 generic neon bloom: an additive billboard that swells from 0.4 to end_scale and fades in about 0.3 s.
func pop(at: Vector3, color: Color, end_scale: float) -> void:
	var mi := MeshInstance3D.new(); mi.add_to_group("fx_pop")
	var q := QuadMesh.new(); q.size = Vector2(0.6, 0.6); mi.mesh = q
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_texture = _soft_tex; m.albedo_color = color
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); mi.global_position = at; mi.scale = Vector3.ONE * 0.4
	var tw := mi.create_tween(); tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * end_scale, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.28).set_delay(0.06)
	tw.chain().tween_callback(mi.queue_free)

## v10.10 collecting a power-up: a ring of colour sparks and a bloom where it hung.
func pickup_burst(at: Vector3, color: Color) -> void:
	sparks(at, Vector3.UP, Color(maxf(color.r, 0.85), color.g, color.b), DropLook.PICKUP_BURST, 0.6, 3.5, 0.06)
	pop(at, Color(color.r, color.g, color.b, 0.8), 3.0)

## v10.10 capture helper: frees every live pop, spark emitter and gib so one shot never carries into the next.
func clear_transients() -> int:
	var n := 0
	for c in get_children():
		if c.is_in_group("fx_pop") or c is CPUParticles3D or c is RigidBody3D:
			c.queue_free(); n += 1
	sparks_alive.clear()
	return n

func nail_glint(at: Vector3, normal: Vector3) -> void:
	sparks(at, normal, Color(1.0, 0.85, 0.55), 5, 0.12, 2.0, 0.025)
