class_name AtmosFx
extends Node3D
## v10.5 atmosphere pass (original): burning barrels with rising embers and a flickering fire light,
## neon accent strips in the fleet palette on the shop fronts, and slow drifting ground-fog sheets.
## AtmosLook.tier(preset) decides what runs: Low keeps it to emissive neon + a thin ember stream.

var barrels: Array = []       ## {light, flame, embers, seed}
var accent_lights: Array = []
var fog_sheets: Array = []
var neon_mats: Array = []
var glow_pools: Array = []    ## v10.6 additive ground glow under barrels and neon strips (cheap on every tier)
var _t := 0.0
var preset := "medium"
const FIRE_ENERGY := 2.1
static var _soft: Texture2D

static func soft_tex() -> Texture2D:
	if _soft == null:
		var n := 32; var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x - n / 2.0 + 0.5, y - n / 2.0 + 0.5).length() / (n / 2.0)
				var a := smoothstep(1.0, 0.0, d); img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_soft = ImageTexture.create_from_image(img)
	return _soft

func _unshaded(c: Color, additive := true, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if tex: m.albedo_texture = tex
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func build() -> void:
	for i in AtmosLook.BARRELS.size(): _barrel(AtmosLook.BARRELS[i], float(i) * 1.7 + 0.3)
	for s in AtmosLook.NEON_STRIPS: _neon(s)
	for f in AtmosLook.FOG_SHEETS: _fog(f[0], f[1])

func _barrel(at: Vector3, seed: float) -> void:
	var root := Node3D.new(); root.position = at; add_child(root)
	var body := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.3; cm.bottom_radius = 0.3; cm.height = 0.9; cm.radial_segments = 12; body.mesh = cm
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.22, 0.12, 0.07); bm.roughness = 0.85; bm.metallic = 0.4
	body.material_override = bm; body.position.y = 0.45; root.add_child(body)
	# glowing coals inside the rim (unshaded, so it reads on Low with glow off)
	var coal := MeshInstance3D.new(); var cd := CylinderMesh.new(); cd.top_radius = 0.27; cd.bottom_radius = 0.27; cd.height = 0.02
	coal.mesh = cd; coal.material_override = _unshaded(Color(1.0, 0.35, 0.05), false); coal.position.y = 0.86; root.add_child(coal)
	var flame := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.85, 1.25); flame.mesh = q
	var fm := _unshaded(Color(AtmosLook.FIRE, 0.85), true, soft_tex()); fm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	flame.material_override = fm; flame.position.y = 1.4; flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flame)
	var l := OmniLight3D.new(); l.light_color = AtmosLook.FIRE; l.light_energy = FIRE_ENERGY; l.omni_range = 7.5
	l.omni_attenuation = 1.4; l.shadow_enabled = false; l.light_specular = 0.3; l.position.y = 1.3; root.add_child(l)
	# v10.6: bigger, hotter embers that climb well above the flame and wander, so they read at street range
	var e := CPUParticles3D.new(); e.amount = 28; e.lifetime = 3.2; e.preprocess = 3.2
	e.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; e.emission_sphere_radius = 0.24
	e.direction = Vector3.UP; e.spread = 24.0; e.initial_velocity_min = 0.9; e.initial_velocity_max = 2.0
	e.gravity = Vector3(0.3, 0.45, 0.1); e.damping_min = 0.2; e.damping_max = 0.5
	e.tangential_accel_min = -0.6; e.tangential_accel_max = 0.6
	e.scale_amount_min = 0.55; e.scale_amount_max = 1.35
	var sc := Curve.new(); sc.add_point(Vector2(0, 1.0)); sc.add_point(Vector2(0.7, 0.75)); sc.add_point(Vector2(1, 0.2)); e.scale_amount_curve = sc
	var eq := QuadMesh.new(); eq.size = Vector2(0.09, 0.09); e.mesh = eq
	var em := _unshaded(Color(1.6, 1.1, 0.6), true, soft_tex()); em.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	em.vertex_color_use_as_albedo = true; e.material_override = em
	var ramp := Gradient.new(); ramp.set_color(0, Color(AtmosLook.EMBER_HOT, 1.0)); ramp.add_point(0.45, Color(1.0, 0.45, 0.08, 0.95)); ramp.set_color(ramp.get_point_count() - 1, Color(0.9, 0.12, 0.02, 0.0)); e.color_ramp = ramp
	e.position.y = 1.0; root.add_child(e)
	var snd := AudioStreamPlayer3D.new(); snd.unit_size = 2.5; snd.max_distance = 16.0; snd.volume_db = -12.0
	var s := load("res://audio/bed_embers_v105.wav") as AudioStreamWAV
	if s:
		s = s.duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate)
		snd.stream = s; snd.autoplay = true
	snd.position.y = 1.0; root.add_child(snd)
	# solid like the town's other fire barrels (world layer), so nobody walks through it
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.3; cy.height = 0.9
	cs.shape = cy; cs.position.y = 0.45; sb.add_child(cs); root.add_child(sb)
	# v10.6: glowing rust holes round the drum, a hot rim, and a warm pool on the ground (unshaded, all tiers)
	var hot := _unshaded(Color(1.0, 0.5, 0.12), false)
	for k in 7:
		var a := float(k) / 7.0 * TAU + seed
		var hole := MeshInstance3D.new(); var hq := QuadMesh.new(); hq.size = Vector2(0.06, 0.05 + 0.03 * (k % 3)); hole.mesh = hq
		hole.material_override = hot; hole.position = Vector3(sin(a) * 0.305, 0.25 + 0.5 * fmod(a * 1.7, 1.0), cos(a) * 0.305)
		hole.rotation.y = a; hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(hole)
	var rim := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.28; tm.outer_radius = 0.32; tm.rings = 16; tm.ring_segments = 4
	rim.mesh = tm; rim.material_override = _unshaded(Color(1.0, 0.42, 0.08), false); rim.position.y = 0.9; root.add_child(rim)
	var pool := MeshInstance3D.new(); var pq := QuadMesh.new(); pq.size = Vector2(3.2, 3.2); pool.mesh = pq
	pool.material_override = _unshaded(Color(1.0, 0.42, 0.1, 0.32), true, soft_tex()); pool.rotation.x = -PI / 2.0; pool.position.y = 0.03
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(pool)
	glow_pools.append(pool)
	barrels.append({"light": l, "flame": flame, "embers": e, "seed": seed, "root": root})

func _neon(spec: Array) -> void:
	var c := AtmosLook.neon_color(int(spec[2]))
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = spec[1]; mi.mesh = bm
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c * 1.6
	mi.material_override = m; mi.position = spec[0]; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); neon_mats.append(m)
	# soft halo behind the tube so it reads on Low (no post-process glow)
	var halo := MeshInstance3D.new(); var hq := QuadMesh.new()
	var sz: Vector3 = spec[1]
	hq.size = Vector2(maxf(sz.x, sz.z) + 0.6, 0.7); halo.mesh = hq
	halo.material_override = _unshaded(Color(c, 0.35), true, soft_tex()); halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = spec[0]
	if sz.x < sz.z: halo.rotation.y = PI / 2.0
	add_child(halo)
	# v10.6: neon spill on the wet pavement below the strip
	var spill := MeshInstance3D.new(); var sq := QuadMesh.new(); sq.size = Vector2(maxf(sz.x, sz.z) + 1.5, 2.6); spill.mesh = sq
	spill.material_override = _unshaded(Color(c, 0.22), true, soft_tex()); spill.rotation = Vector3(-PI / 2.0, PI / 2.0 if sz.x < sz.z else 0.0, 0.0)
	var outward := Vector3(-1.2, 0, 0) if sz.x < sz.z else Vector3(0, 0, -1.2)
	if (spec[0] as Vector3).x < 30.0 and sz.x < sz.z: outward.x = 1.2
	spill.position = Vector3((spec[0] as Vector3).x, 0.035, (spec[0] as Vector3).z) + outward
	spill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(spill); glow_pools.append(spill)
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = 0.9; l.omni_range = 5.0; l.omni_attenuation = 1.6
	l.shadow_enabled = false; l.light_specular = 0.5
	var inward := Vector3(-0.6, -0.4, 0.0) if sz.x < sz.z else Vector3(0.0, -0.4, -0.6)
	if (spec[0] as Vector3).x < 30.0 and sz.x < sz.z: inward.x = 0.6
	l.position = spec[0] + inward; add_child(l); accent_lights.append(l)

func _fog(center: Vector3, size: Vector2) -> void:
	var mi := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = size; mi.mesh = pm
	var nt := NoiseTexture2D.new(); nt.width = 128; nt.height = 128; nt.seamless = true
	var fn := FastNoiseLite.new(); fn.frequency = 0.02; fn.fractal_octaves = 3; nt.noise = fn
	# Use the noise for opacity so gaps reveal the paving instead of painting it grey.
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.58, 0.66, 0.65, 0.0))
	ramp.add_point(0.4, Color(0.58, 0.66, 0.65, 0.0))
	ramp.set_color(1, Color(0.64, 0.72, 0.71, 0.21))
	nt.color_ramp = ramp
	var m := _unshaded(Color.WHITE, false, nt)
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED; m.uv1_scale = Vector3(1.5, 1.5, 1)
	mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = center; add_child(mi); fog_sheets.append(mi)

func apply(p_preset: String) -> void:
	preset = p_preset
	var t := AtmosLook.tier(preset)
	for b in barrels:
		(b.embers as CPUParticles3D).amount = int(t.embers)
		((b.embers as CPUParticles3D).mesh as QuadMesh).size = Vector2.ONE * float(t.ember_size)
		(b.light as OmniLight3D).visible = t.fire_lights
	for l in accent_lights: l.visible = t.accent_lights
	for f in fog_sheets: f.visible = t.fog_sheets
	for m in neon_mats: m.albedo_color = Color(m.albedo_color, 1.0)

func _process(dt: float) -> void:
	_t += dt
	for b in barrels:
		var k := AtmosLook.fire_flicker(_t, b.seed)
		(b.light as OmniLight3D).light_energy = FIRE_ENERGY * k
		(b.flame as MeshInstance3D).scale = Vector3(0.9 + 0.15 * k, 0.75 + 0.35 * k, 1.0)
	for i in mini(glow_pools.size(), barrels.size()):
		var pm: StandardMaterial3D = glow_pools[i].material_override
		pm.albedo_color.a = 0.24 + 0.1 * AtmosLook.fire_flicker(_t, barrels[i].seed)
	if preset != "high": return
	for i in fog_sheets.size():
		var m: StandardMaterial3D = fog_sheets[i].material_override
		m.uv1_offset = Vector3(_t * 0.006 * (1.0 + i * 0.3), _t * 0.003, 0.0)
