class_name Viewmodel
extends Node3D
## First-person arms + gun. Gun meshes are CC0 Quaternius models; sleeves are procedural and the
## hands use the CC0 glove model. All motion (sway, bob, kick, reload, knife, throw) is procedural.

const HIP_POS := Vector3(0.13, -0.095, -0.42)
const SIGHT_H := 0.055   ## red-dot height above the gun's centre line
const ADS_POS := Vector3(0.0, -SIGHT_H, -0.27)

var gun: Node3D
var muzzle: Node3D
var arms: Node3D
var sight: Node3D
var knife: Node3D
var grenade_hand: Node3D
var flash: MeshInstance3D
var flash_light: OmniLight3D
var flash_t := 0.0
var shown := ""
var sway := Vector2.ZERO
var bob := 0.0
var kick := 0.0
var knife_t := 0.0
var throw_t := 0.0
var swap_t := 0.0
## v7.9 perk drink: 1 -> 0 over DRINK_TIME; gun drops, a procedural bottle comes up and tips back.
var drink_t := 0.0
var bottle: Node3D
var bottle_mat: StandardMaterial3D
const DRINK_TIME := 1.5
var ads_k := 0.0
const FILL_HIP := Vector3(-0.25, 0.25, 0.15)
const FILL_ADS := Vector3(-0.18, 0.08, 0.32)
var sleeve_mat: StandardMaterial3D
var reload_phase := -1.0
var model_name := ""
var overlay := false   ## render on the viewmodel layer (see ViewmodelOverlay)
## Fore-end grip point, as a fraction of gun length ahead of centre.
const FORE_AT := 0.24
## v7.4: bulky guns sit lower, further right and further out at hip so they no longer fill the view.
const HIP_TRIM := {launcher = Vector3(0.07, -0.09, -0.16)}
static func hip_pos(model: String) -> Vector3: return HIP_POS + HIP_TRIM.get(model, Vector3.ZERO)
var fps_arms: FpsArms   ## set by Player before set_weapon(); null in tests -> legacy glove props

func setup(sleeve: Color) -> void:
	sleeve_mat = StandardMaterial3D.new(); sleeve_mat.albedo_color = sleeve.darkened(0.55); sleeve_mat.roughness = 0.8; sleeve_mat.rim_enabled = true; sleeve_mat.rim = 0.4
	flash = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = CombatLook.FLASH_SIZE; flash.mesh = q
	var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1.0, 0.8, 0.45); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; fm.albedo_texture = _star_tex()
	flash.material_override = fm; flash.visible = false; flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# v7.13: white-hot core; v10.2: a crossed streak so the burst reads as a muzzle flash, not a coin
	var core := MeshInstance3D.new(); var cq := QuadMesh.new(); cq.size = CombatLook.FLASH_CORE; core.mesh = cq
	var hcm := StandardMaterial3D.new(); hcm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; hcm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hcm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; hcm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; hcm.albedo_texture = _star_tex()
	hcm.albedo_color = Color(1, 1, 0.92, 0.9); core.material_override = hcm; core.rotation.z = 0.4; flash.add_child(core)
	var streak := MeshInstance3D.new(); var sq := QuadMesh.new(); sq.size = CombatLook.FLASH_STREAK; streak.mesh = sq
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; sm.albedo_texture = _star_tex()
	sm.albedo_color = Color(1.0, 0.85, 0.5, 0.85); streak.material_override = sm; streak.rotation.z = PI / 2; flash.add_child(streak)
	flash_light = OmniLight3D.new(); flash_light.light_color = Color(1, 0.75, 0.4); flash_light.omni_range = CombatLook.FLASH_RANGE
	flash_light.light_energy = 0.0; flash_light.shadow_enabled = false
	knife = ModelLib.prop("knife", 0.26, true, false)
	knife.visible = false  # parented to the camera by Player
	grenade_hand = Node3D.new(); grenade_hand.visible = false
	var g := ModelLib.prop("grenade", 0.075, false, false); g.position = Vector3(0, -0.03, 0); grenade_hand.add_child(g)
	grenade_hand.add_child(_hand(Vector3(0, -0.06, 0.03), Vector3(0.3, 0, 0)))
	bottle = Node3D.new(); bottle.visible = false; bottle.name = "PerkBottle"
	bottle_mat = StandardMaterial3D.new(); bottle_mat.albedo_color = Color(0.85, 0.15, 0.1, 0.85)
	bottle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bottle_mat.emission_enabled = true; bottle_mat.emission_energy_multiplier = 0.8
	bottle_mat.roughness = 0.15; bottle_mat.metallic_specular = 0.9
	var body := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.028; cm.bottom_radius = 0.03; cm.height = 0.12
	body.mesh = cm; body.material_override = bottle_mat; bottle.add_child(body)
	var neck := MeshInstance3D.new(); var nm := CylinderMesh.new(); nm.top_radius = 0.011; nm.bottom_radius = 0.026; nm.height = 0.06
	neck.mesh = nm; neck.position.y = 0.09; neck.material_override = bottle_mat; bottle.add_child(neck)
	var cap := MeshInstance3D.new(); var capm := CylinderMesh.new(); capm.top_radius = 0.013; capm.bottom_radius = 0.013; capm.height = 0.015
	var capmat := StandardMaterial3D.new(); capmat.albedo_color = Color(0.75, 0.7, 0.6); capmat.metallic = 0.8
	cap.mesh = capm; cap.position.y = 0.128; cap.material_override = capmat; bottle.add_child(cap)
	bottle.add_child(_hand(Vector3(0, -0.01, 0.035), Vector3(0.2, 0, 0)))
	position = HIP_POS

func drink(c: Color) -> void:
	drink_t = 1.0
	if bottle_mat: c.a = 0.85; bottle_mat.albedo_color = c; bottle_mat.emission = c
	swap_t = 0.0

func drinking() -> bool: return drink_t > 0.0

## Drink choreography for progress p (0..1). Returns [bottle_pos, bottle_rot, gun_lower(0..1)].
## Gun drops away first, bottle rises to the mouth, tips back to drink, then drops as the gun returns.
static func drink_pose(p: float) -> Array:
	p = clampf(p, 0.0, 1.0)
	var lower := _smooth(0.0, 0.15, p) * (1.0 - _smooth(0.82, 1.0, p))
	var rise := _smooth(0.1, 0.35, p) * (1.0 - _smooth(0.75, 0.92, p))
	var tip := _smooth(0.35, 0.5, p) * (1.0 - _smooth(0.68, 0.8, p))
	var pos := Vector3(0.01, lerpf(-0.42, -0.1, rise), lerpf(-0.46, -0.4, rise))   # stays well past the near plane
	pos.y += tip * 0.03; pos.z += tip * 0.03
	var rot := Vector3(lerpf(0.0, 1.15, tip) + 0.15 * rise, 0.0, lerpf(0.25, 0.05, rise))
	return [pos, rot, lower]

func _star_tex() -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var p := Vector2(x - 31.5, y - 31.5) / 32.0
			var r := p.length(); var a := atan2(p.y, p.x)
			var star := clampf(1.0 - r / (0.35 + 0.65 * pow(absf(cos(a * 3.0)), 8.0)), 0, 1)
			var core := clampf(1.0 - r * 2.5, 0, 1)
			var v := clampf(star * 0.8 + core, 0, 1)
			img.set_pixel(x, y, Color(1, 0.85 + 0.15 * core, 0.5 + 0.5 * core, v))
	return ImageTexture.create_from_image(img)

func _hand(pos: Vector3, rot: Vector3) -> Node3D:
	var h := ModelLib.prop("glove", 0.11, false, false)
	h.position = pos; h.rotation = rot
	return h

func _sleeve(from: Vector3, to: Vector3, r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = r; cm.bottom_radius = r * 1.15; cm.height = from.distance_to(to); cm.radial_segments = 8; cm.rings = 1
	mi.mesh = cm; mi.material_override = sleeve_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arms.add_child(mi)
	mi.position = (from + to) / 2
	var dir := (to - from).normalized()
	mi.basis = Basis(Quaternion(Vector3.UP, dir))
	return mi

## v7.12 Hive Reaper look: glowing organic shell over the LMG body, a huge drum, bio-veins.
## `heat` (0..1, the spin-up) drives the glow.
var alien_mat: StandardMaterial3D
var alien_core: MeshInstance3D
## v7.12 fix: glow is clamped so long bursts read as hot green-orange, never white blow-out.
const HEAT_EMIT_MIN := 0.2
const HEAT_EMIT_MAX := 0.6
const HEAT_CORE_ALPHA_MIN := 0.35
const HEAT_CORE_ALPHA_MAX := 0.7
const HEAT_CORE_SCALE_MAX := 1.2
const ALIEN_FLASH_MAX := 1.2
const COOL_GLOW := Color(0.15, 0.6, 0.25)
const HOT_GLOW := Color(0.75, 0.38, 0.06)
static func heat_energy(h: float) -> float:
	return clampf(lerpf(HEAT_EMIT_MIN, HEAT_EMIT_MAX, clampf(h, 0.0, 1.0)), HEAT_EMIT_MIN, HEAT_EMIT_MAX)
static func heat_color(h: float) -> Color:
	return COOL_GLOW.lerp(HOT_GLOW, clampf(h, 0.0, 1.0) * 0.6)
static func heat_core_alpha(h: float) -> float:
	return clampf(lerpf(HEAT_CORE_ALPHA_MIN, HEAT_CORE_ALPHA_MAX, clampf(h, 0.0, 1.0)), HEAT_CORE_ALPHA_MIN, HEAT_CORE_ALPHA_MAX)
static func heat_core_scale(h: float) -> float:
	return clampf(1.0 + 0.2 * clampf(h, 0.0, 1.0), 1.0, HEAT_CORE_SCALE_MAX)
var heat := 0.0:
	set(v):
		heat = clampf(v, 0.0, 1.0)
		if alien_mat:
			alien_mat.emission = heat_color(heat); alien_mat.emission_energy_multiplier = heat_energy(heat)
		if alien_core and is_instance_valid(alien_core):
			var cm := alien_core.material_override as StandardMaterial3D
			var c := heat_color(heat).lightened(0.3); c.a = heat_core_alpha(heat); cm.albedo_color = c
			alien_core.scale = Vector3.ONE * heat_core_scale(heat)

static func alien_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.04, 0.07, 0.05); m.roughness = 0.9; m.metallic = 0.0; m.metallic_specular = 0.1
	m.emission_enabled = true; m.emission = COOL_GLOW; m.emission_energy_multiplier = HEAT_EMIT_MIN
	m.rim_enabled = false
	return m

static func alienize(g: Node3D) -> StandardMaterial3D:
	var m := alien_material()
	var muzzle_node := g.get_node_or_null("Muzzle")
	for c in g.find_children("*", "MeshInstance3D", true, false):
		# v7.12 fix: never touch the muzzle flash (it carries its own material that fire()/set_weapon recolour).
		# Overriding it made the flash tint write cream (1,0.8,0.45) into the shared alien material.
		if muzzle_node and muzzle_node.is_ancestor_of(c): continue
		(c as MeshInstance3D).material_override = m
	var len: float = ModelLib.GUN_LEN.get("lmg", 0.6)
	var drum := MeshInstance3D.new(); var cy := CylinderMesh.new()
	cy.top_radius = len * 0.2; cy.bottom_radius = len * 0.2; cy.height = len * 0.16; drum.mesh = cy
	drum.material_override = m; drum.rotation.z = PI / 2; drum.position = Vector3(0, -len * 0.16, -len * 0.05); g.add_child(drum)
	var core := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = len * 0.07; sp.height = len * 0.14; core.mesh = sp
	var cm := StandardMaterial3D.new(); cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var cc := COOL_GLOW.lightened(0.3); cc.a = HEAT_CORE_ALPHA_MIN; cm.albedo_color = cc
	core.name = "AlienCore"; core.material_override = cm; core.position = drum.position + Vector3(len * 0.09, 0, 0); g.add_child(core)
	for i in 3:   # ribbed bio-veins along the barrel
		var r := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = len * 0.05; tm.outer_radius = len * 0.07; r.mesh = tm
		r.material_override = m; r.rotation.x = PI / 2; r.position = Vector3(0, 0.0, -len * (0.25 + 0.12 * i)); g.add_child(r)
	return m

## v7.12: the Hive Reaper sits smaller and further right/down so it fills at most ~1/3 of the screen.
const ALIEN_SCALE := 0.6
const ALIEN_OFFSET := Vector3(0.1, -0.08, 0.05)
func _place_gun(w: WeaponDef) -> void:
	if w.id == Weapons.ALIEN:
		gun.scale = Vector3.ONE * ALIEN_SCALE; gun.position = ALIEN_OFFSET
	else:
		gun.scale = Vector3.ONE; gun.position = Vector3.ZERO

func _apply_alien() -> void:
	alien_mat = alienize(gun); alien_core = gun.find_child("AlienCore", true, false) as MeshInstance3D
	if overlay: ViewmodelOverlay.to_layer(gun)
	heat = heat

## The material the gun body actually renders with (first surface of the first non-flash mesh).
func gun_body_material() -> Material:
	var muzzle_node := gun.get_node_or_null("Muzzle")
	for c in gun.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or (muzzle_node and muzzle_node.is_ancestor_of(mi)): continue
		return mi.get_active_material(0)
	return null

func set_weapon(w: WeaponDef) -> void:
	var key := "%s:%d" % [w.id, w.tier]
	if key == shown: return
	var first := shown == ""
	shown = key
	if gun:
		if flash.get_parent(): flash.get_parent().remove_child(flash)
		if flash_light.get_parent(): flash_light.get_parent().remove_child(flash_light)
		gun.queue_free(); arms.queue_free()
	model_name = Weapons.MODELS.get(w.id, "pistol")
	gun = ModelLib.gun(model_name)
	add_child(gun)
	muzzle = gun.get_node("Muzzle")
	muzzle.add_child(flash); muzzle.add_child(flash_light)
	alien_mat = null; alien_core = null
	if w.id == Weapons.ALIEN: pass   # alien material goes on last (see _apply_alien), after every other tint
	elif w.tier > 0: _tint_upgraded(gun, w.color, camo_texture(w.tier))
	else: _shade_metal(gun)
	var fc: Color = AltAmmo.COLORS.get(w.alt_ammo, Color(1.0, 0.8, 0.45))   # alt ammo tints the muzzle flash
	(flash.material_override as StandardMaterial3D).albedo_color = Color(fc.r, fc.g, fc.b, (flash.material_override as StandardMaterial3D).albedo_color.a)
	flash_light.light_color = fc
	# small cool fill light so arms + gun are never pure silhouettes (short range: barely touches the world)
	if fill == null:
		fill = OmniLight3D.new(); fill.light_color = Color(0.7, 0.85, 1.0); fill.light_energy = 0.7
		fill.omni_range = 0.9; fill.position = Vector3(-0.25, 0.25, 0.15); fill.light_specular = 0.6; add_child(fill)
	var len: float = ModelLib.GUN_LEN.get(model_name, 0.4)
	# arms: right hand on the grip, left hand under the fore-end
	arms = Node3D.new(); add_child(arms)
	var grip := Vector3(0.0, -0.06, len * 0.18)
	var fore := Vector3(-0.01, -0.07, len * 0.12)
	if len > 0.3:   # v7.3: palm goes under the real fore-end surface, measured from the mesh
		fore = fore_point(model_name, len)
	if fps_arms: fps_arms.attach(gun, grip, fore, len > 0.3)   # rigged CC0 arms reach the gun via IK
	else:
		arms.add_child(_hand(grip + Vector3(0.012, -0.01, 0.02), Vector3(-0.4, PI, 0.15)))
		arms.add_child(_hand(fore + Vector3(-0.02, -0.01, 0.0), Vector3(-0.2, PI, -0.5)))
	# red-dot sight (unshaded so it reads in the dark)
	sight = Node3D.new(); gun.add_child(sight)
	var housing := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.012; tm.outer_radius = 0.016
	tm.rings = 12; tm.ring_segments = 6; housing.mesh = tm; housing.rotation.x = PI / 2
	var hm := StandardMaterial3D.new(); hm.albedo_color = Color(0.06, 0.06, 0.07); hm.metallic = 0.6; hm.roughness = 0.4
	housing.material_override = hm; sight.add_child(housing)
	var dot := MeshInstance3D.new(); var dq := SphereMesh.new(); dq.radius = 0.0014; dq.height = 0.0028; dot.mesh = dq
	var dm := StandardMaterial3D.new(); dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; dm.albedo_color = Color(1, 0.1, 0.05)
	dm.no_depth_test = true; dm.render_priority = 10
	dot.material_override = dm; dot.position.z = -0.002; sight.add_child(dot)
	sight.position = Vector3(0, SIGHT_H, -0.02)
	ModelLib.set_shadows(self, false)
	if overlay: ViewmodelOverlay.to_layer(self)
	if w.id == Weapons.ALIEN: _apply_alien()
	_place_gun(w)
	if not first: swap_t = 1.0

var fill: OmniLight3D

func _shade_metal(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(i)
			if base is StandardMaterial3D:
				var m := (base as StandardMaterial3D).duplicate() as StandardMaterial3D
				m.rim_enabled = true; m.rim = 0.5; m.rim_tint = 0.3; m.roughness = minf(m.roughness, 0.55)
				mi.set_surface_override_material(i, m)
	for ch in n.get_children(): _shade_metal(ch)

static var _camo_cache := {}

## Overcharge Forge camo: a procedural blotch pattern (original, generated at runtime) in the tier's palette.
static func camo_texture(tier: int) -> Texture2D:
	if _camo_cache.has(tier): return _camo_cache[tier]
	var pal := AltAmmo.camo(tier)
	if pal.is_empty(): return null
	var n := FastNoiseLite.new(); n.seed = 7000 + tier; n.frequency = 0.09; n.fractal_octaves = 2
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 64:
			var v := n.get_noise_2d(x, y)
			var c: Color = pal[0] if v < -0.05 else (pal[1] if v > 0.22 else pal[0].lerp(pal[1], 0.45).darkened(0.3))
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_camo_cache[tier] = tex
	return tex

func _tint_upgraded(n: Node, c: Color, camo: Texture2D = null) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(i)
			if base is StandardMaterial3D:
				var m := (base as StandardMaterial3D).duplicate() as StandardMaterial3D
				m.albedo_color = m.albedo_color.lerp(c, 0.35); m.metallic = maxf(m.metallic, 0.55); m.roughness = 0.35
				m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 0.12
				m.rim_enabled = true; m.rim = 0.8; m.rim_tint = 0.6   # reads as overcharged metal, not a flat purple blob
				if camo:
					m.albedo_texture = camo; m.albedo_color = Color(1, 1, 1); m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 9.0
					m.emission_texture = camo; m.emission = Color(1, 1, 1); m.emission_energy_multiplier = 0.35
				mi.set_surface_override_material(i, m)
	for ch in n.get_children(): _tint_upgraded(ch, c, camo)

func fire(strength: float) -> void:
	kick = minf(kick + strength, 2.2)
	flash.visible = true; flash.rotation.z = randf() * TAU
	flash.scale = Vector3.ONE * randf_range(0.85, 1.25) * clampf(0.85 + strength * 0.4, 0.95, 1.85)
	flash_light.light_energy = CombatLook.flash_energy(strength); flash_t = CombatLook.FLASH_TIME
	if alien_mat: flash_light.light_energy = minf(flash_light.light_energy, ALIEN_FLASH_MAX)   # 18 shots/s keeps the light on; cap it

func add_sway(look_delta: Vector2) -> void:
	sway += look_delta * 0.6
	sway = sway.limit_length(0.08)

## state: ads (bool), speed01, sprint, reload01 (-1 if not reloading), dt
func tick(dt: float, ads: bool, move01: float, sprint: bool, reload01: float) -> void:
	ads_k = move_toward(ads_k, 1.0 if ads else 0.0, dt * 7.0)
	bob += dt * move01 * (12.0 if sprint else 8.0)
	sway = sway.lerp(Vector2.ZERO, clampf(dt * 8.0, 0, 1))
	kick = lerpf(kick, 0.0, clampf(dt * 12.0, 0, 1))
	swap_t = move_toward(swap_t, 0.0, dt * 3.0)
	var target := hip_pos(model_name).lerp(ADS_POS, ads_k)
	var bob_amt := lerpf(1.0, 0.2, ads_k) * move01
	var off := Vector3(sin(bob) * 0.012, -absf(cos(bob)) * 0.012, 0) * bob_amt
	off += Vector3(-sway.x * 0.25, sway.y * 0.25, 0) * lerpf(1.0, 0.3, ads_k)
	off.z += kick * 0.06
	off.y += kick * 0.012
	if sprint: off += Vector3(-0.06, -0.06, 0.04)
	var rot := Vector3(kick * 0.2 + (-0.45 if sprint else 0.0), sway.x * 0.5, sin(bob * 0.5) * 0.03 * bob_amt)
	if sprint: rot.y += 0.6; rot.z += 0.25
	# reload: tilt + dip, magazine pull/insert beats
	if reload01 >= 0.0:
		var rp := reload_pose(reload01); off += rp[0]; rot += rp[1]
	# swap: drop out of frame, then raise with a roll and a small settle overshoot
	var sp := swap_pose(swap_t); off += sp[0]; rot += sp[1]
	# knife / throw: lower the gun while the other hand acts
	var lower := maxf(sin(clampf(knife_t, 0, 1) * PI), sin(clampf(throw_t, 0, 1) * PI))
	if drink_t > 0.0:
		drink_t = maxf(0.0, drink_t - dt / DRINK_TIME)
		var dp := drink_pose(1.0 - drink_t)
		lower = maxf(lower, float(dp[2]) * 1.6)
		if bottle:
			bottle.visible = drink_t > 0.0 and float(dp[1].x) >= 0.0 and (1.0 - drink_t) > 0.08 and (1.0 - drink_t) < 0.93
			bottle.position = dp[0]; bottle.rotation = dp[1]
	off.y -= lower * 0.18; rot.x -= lower * 0.5
	position = position.lerp(target + off, clampf(dt * 18, 0, 1))
	rotation = rotation.lerp(rot, clampf(dt * 16, 0, 1))
	if sight: sight.visible = ads_k > 0.2
	if fps_arms: fps_arms.set_ads(ads_k)
	if fill:   # ADS: fill slides toward the eye-left so the gun's back face and the support glove are not a silhouette
		fill.position = FILL_HIP.lerp(FILL_ADS, ads_k); fill.light_energy = lerpf(0.7, 1.1, ads_k)
	if knife_t > 0.0:
		knife_t -= dt / 0.35
		var p := 1.0 - clampf(knife_t, 0, 1)
		knife.visible = knife_t > 0.0
		knife.position = Vector3(lerpf(0.22, -0.18, p), lerpf(-0.05, -0.12, p), -0.42 - sin(p * PI) * 0.12)
		knife.rotation = Vector3(-PI / 2 + 0.3, lerpf(0.8, -0.8, p), PI / 2)
	if throw_t > 0.0:
		throw_t -= dt / 0.6
		var p := 1.0 - clampf(throw_t, 0, 1)
		grenade_hand.visible = throw_t > 0.0 and p < 0.75
		grenade_hand.position = Vector3(-0.15, lerpf(-0.2, 0.05, p), lerpf(-0.3, -0.65, p))
	if flash_t > 0.0:
		var was := flash_t
		flash_t -= dt
		if was > CombatLook.FLASH_FLICKER and flash_t <= CombatLook.FLASH_FLICKER:
			flash.scale *= 0.55; flash.rotation.z += 0.8; flash_light.light_energy *= CombatLook.FLASH_FLICKER_KEEP
		if flash_t <= 0.0: flash.visible = false; flash_light.light_energy = 0.0

static func _smooth(a: float, b: float, t: float) -> float: return smoothstep(a, b, t)

## Keyframed reload (procedural, eased): tilt in -> mag out (drop jolt) -> mag in (upward slap)
## -> charge (snap back) -> settle. Returns [offset, rotation] added to the hip pose.
static func reload_pose(t: float) -> Array:
	t = clampf(t, 0.0, 1.0)
	var tilt := _smooth(0.0, 0.18, t) * (1.0 - _smooth(0.82, 1.0, t))
	var off := Vector3(-0.03, -0.09, 0.02) * tilt
	var rot := Vector3(-0.3, 0.25, 0.75) * tilt
	off.y -= sin(clampf((t - 0.24) / 0.14, 0.0, 1.0) * PI) * 0.025          # mag out: gun dips
	off.y += sin(clampf((t - 0.5) / 0.1, 0.0, 1.0) * PI) * 0.035            # mag in: slap up
	rot.x += sin(clampf((t - 0.5) / 0.1, 0.0, 1.0) * PI) * 0.12
	var ch := sin(clampf((t - 0.72) / 0.1, 0.0, 1.0) * PI)                  # charge: pulled back
	off.z += ch * 0.04; rot.z -= ch * 0.2
	return [off, rot]

## swap_t runs 1 -> 0. First third: drop out; rest: raise with ease-out-back and a roll-in.
static func swap_pose(swap_t: float) -> Array:
	if swap_t <= 0.0: return [Vector3.ZERO, Vector3.ZERO]
	var p := 1.0 - clampf(swap_t, 0.0, 1.0)
	var down: float
	if p < 0.3: down = _smooth(0.0, 0.3, p)
	else:
		var u := (p - 0.3) / 0.7
		var c1 := 1.70158; var c3 := c1 + 1.0
		var back := 1.0 + c3 * pow(u - 1.0, 3) + c1 * pow(u - 1.0, 2)      # ease-out-back 0 -> 1 (overshoots)
		down = 1.0 - back
	return [Vector3(0.02, -0.25, 0.0) * down, Vector3(-0.5, 0.0, -0.35) * down]

## Fore-end underside grip point (gun space) per model, tuned against hip/ADS renders
## (v7.3 tools: /tmp/arms3.sh); falls back to a fraction of the gun length.
const FORE_GRIP := {
	smg = Vector3(0.0, 0.026, -0.16), rifle = Vector3(0.0, 0.034, -0.15), lmg = Vector3(0.0, 0.05, -0.15),
	shotgun = Vector3(0.0, -0.012, -0.12), launcher = Vector3(0.0, -0.1, -0.15), raygun = Vector3(0.0, 0.0, -0.1)}
static func fore_point(model: String, len: float) -> Vector3:
	return FORE_GRIP.get(model, Vector3(0.0, -0.015, -len * FORE_AT))

## v7.12 debug: dump every visible mesh under the viewmodel (and the rigged arms) with the material it
## actually renders with. Enabled with VOZ_VM_LOG=1; used to chase the Hive Reaper cream wash-out.
func log_materials(tag := "") -> void:
	var roots: Array = [self]
	if fps_arms: roots.append(fps_arms)
	for r in roots:
		for c in (r as Node).find_children("*", "MeshInstance3D", true, false):
			var mi := c as MeshInstance3D
			if not mi.is_visible_in_tree() or mi.mesh == null: continue
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				var d := "%s" % m
				if m is StandardMaterial3D:
					var sm := m as StandardMaterial3D
					d = "alb=%s em=%s x%.2f unshaded=%s" % [sm.albedo_color, sm.emission if sm.emission_enabled else Color.BLACK, sm.emission_energy_multiplier, sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED]
				print("VMLOG %s %s s%d aabb=%s %s" % [tag, mi.name, i, mi.get_aabb().size, d])
