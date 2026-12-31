class_name Zombie
extends CharacterBody3D
## Rigged CC0 zombie (Quaternius, see ASSETS.md) driven by its own AnimationPlayer:
## walk / run / attack / hit-react / death / crawl. Leg damage can turn a walker into a crawler.
## States: rise outside -> walk to its window -> tear planks -> vault in -> chase on the navmesh.

enum State { RISE, TO_WINDOW, TEAR, VAULT, CHASE, DEAD }
const HEAD_Y := 1.45
const LEG_Y := 0.62
const HEIGHT := 1.8

var game
var window: WindowBarricade
var state := State.RISE
var hp := 100
var max_hp := 100
var speed := 1.1
var runner := false
var gait := 0  ## Gait.Tier
var react_yaw := 0.0
var react_roll := 0.0
var crawler := false
var leg_damage := 0
var t := 0.0
var attack_cd := 0.0
var attack_anim_t := 0.0
var groan_cd := 0.0
var step_cd := 0.0
var repath := 0.0
var agent: NavigationAgent3D
var model: Node3D
var ap: AnimationPlayer
var variant := "zombie_a"
var anims := {}
var cur_anim := ""
var shape: CollisionShape3D
var vault_from: Vector3
var knock := Vector3.ZERO
var flash_t := 0.0
var meshes: Array = []
var eye_light: OmniLight3D
var gate_wait := 0.0       ## v10.6.1 seconds spent waiting at an open window for its turn to climb
var climb_phase := ""   ## v10.6 current WindowClimb phase (for one-shot cues)
var voice := 1           ## which groan this zombie uses (each has its own voice)
var voice_pitch := 1.0
var stagger_t := 0.0
var lunge_cd := 1.5
var lunge_t := 0.0
var windup_t := -1.0     ## >0: an attack is winding up and lands when it reaches 0
## v10 elite ground slam (Brute / Warden), see ZombieTypes.SLAM_*
var type_scale := Vector3.ONE   ## the type's silhouette scale (kept through hit flashes)
var slam_cd := 3.0       ## seconds until the next slam may start
var slam_t := -1.0       ## >0: slam winding up (red ring growing on the floor)
var winded_t := 0.0      ## >0: recovering after a slam; armour is down
var exposed := false     ## armour does nothing while true
var slam_ring: MeshInstance3D
var weak_light: OmniLight3D
const RISE_TIME := 1.5   ## v7.10 seconds to claw out of the ground
var rise_kick := 0.0
## v7.10 ground-rise height for progress k (0 buried → 1 standing): three jolting heaves, eased out.
static func rise_offset(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	var steps := (floorf(k * 3.0) + smoothstep(0.0, 1.0, fmod(k * 3.0, 1.0) * 1.6)) / 3.0
	return -1.8 * (1.0 - minf(steps, 1.0))
var drop_in := false     ## spawned on top of the perimeter wall and drops down
var drop_v := 0.0
var skel: Skeleton3D
var head_popped := false
var death_fling := Vector3.ZERO
var death_tilt := Vector3.ZERO
var ztype := "walker"        ## ZombieTypes id: walker / sprinter / brute / bloater
var explosive_hit := false   ## set by explosions right before damage: gibs instead of a clean ragdoll
var lean := 0.0              ## resting forward lean (sprinters hunch)
var tell_cd := 2.0
var dmg_mult := 1.0
var ragdoll: PhysicalBoneSimulator3D
var pustules: Array = []
static var live_ragdolls := 0
## v10.34 co-op M2: on the host every zombie has a network id; on a joining phone a zombie is a puppet that
## the host's snapshots move (no AI, no damage of its own: hits are sent to the host).
var nid := 0
var net_window_id := ""   ## v10.39 host: kept to send this zombie again to a phone that rejoins
var net_look_seed := 0
var puppet := false
var net_state := 0
var net_flags := 0
var net_seen := 0.0
var interp := NetInterp.new()
var _net_attack_prev := false

const DEATH_SINK_TIME := 1.0   ## v10.37: seconds at the end of the corpse timer spent sinking
const MAX_RAGDOLLS := 6      ## mobile budget: older bodies fall back to the animated death
const LUNGE_RANGE := 2.9
const LUNGE_SPEED := 5.5
const WINDUP := 0.22

func setup(p_game, p_window: WindowBarricade, round: int, p_type := "walker") -> void:
	game = p_game; window = p_window; ztype = p_type
	max_hp = ZombieTypes.health(ztype, Rounds.zombie_health(round)); hp = max_hp
	# shamblers until round 5, then a growing share of sprinters (Frenzy rounds: everyone runs)
	# classic gait tiers: shamblers early, joggers mid, sprinting hordes later (special rounds: all sprint)
	gait = Gait.Tier.SPRINT if Rounds.is_special(round) else Gait.pick(round, randf())
	runner = gait != Gait.Tier.WALK
	speed = Gait.speed(gait, round) * randf_range(0.9, 1.12)
	spawn_round = round; lean = Gait.lean(gait)
	variant = UndeadLook.pick_variant(ztype, randf())
	voice = randi() % 5 + 1
	voice_pitch = randf_range(0.78, 1.22) * (0.88 if variant == "zombie_b" else (1.16 if variant == "human_f" else 1.0))
	drop_in = randf() < 0.35
	var td: Dictionary = ZombieTypes.ALL[ztype]
	dmg_mult = td.dmg
	match ztype:
		"sprinter":
			runner = true; speed = Rounds.RUN_SPEED * randf_range(1.15, 1.3); lean = 0.35; voice_pitch *= 1.3
		"brute", "warden":
			runner = false; speed = Rounds.WALK_SPEED * 1.35; variant = "zombie_a"; voice_pitch = 0.6 if ztype == "brute" else 0.42; drop_in = false
			if ztype == "warden": speed = Rounds.WALK_SPEED * 1.7
		"bloater":
			runner = false; speed = Rounds.WALK_SPEED * 0.85; variant = "zombie_b"; voice_pitch *= 0.75
		"crawler":
			runner = false; speed = Rounds.WALK_SPEED * 0.65; variant = "zombie_a"; voice_pitch *= 0.85; drop_in = false
		"special":
			runner = gait != Gait.Tier.WALK; speed *= 1.15; lean = 0.25; voice_pitch *= 1.15
		"courser":
			runner = true; speed = Rounds.RUN_SPEED * randf_range(0.95, 1.08); lean = 0.4; voice_pitch *= 1.45; drop_in = true
		"wisp":   # v10.48: glides rather than runs, a touch slower than a courser; drifts down into the yard
			runner = true; speed = Rounds.RUN_SPEED * randf_range(0.78, 0.9); lean = 0.0; voice_pitch = randf_range(0.85, 1.25); drop_in = true
	outfit = pick_outfit(ztype, randi())   # v7.5: fitted per variant
	if HordeLook.uses_archetype(ztype) and archetype == "":
		archetype = HordeLook.pick_archetype("", randi())
	voice = UndeadEntry.voice_for(ztype, randi())   # v10.5: six original synthesized throats
	pre_maimed = outfit != "" and ztype != "crawler" and randf() < 0.2

func _ready() -> void:
	add_to_group("voz_zombie")
	collision_layer = 2
	collision_mask = 1
	shape = CollisionShape3D.new(); var cap := CapsuleShape3D.new()
	cap.radius = 0.32; cap.height = HEIGHT; shape.shape = cap; shape.position.y = HEIGHT / 2
	add_child(shape)
	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.6; agent.target_desired_distance = 0.5
	agent.radius = 0.4; agent.height = 1.8
	add_child(agent)
	var ch := HEIGHT * randf_range(0.94, 1.06); set_meta("char_h", ch)
	var c: Array = CourserModel.build() if ztype == "courser" else (WispModel.build() if ztype == "wisp" else ModelLib.character(variant, ch))
	model = c[0]; ap = c[1]
	if ztype == "courser":
		cap.radius = 0.28; cap.height = ZombieTypes.COURSER_BODY_H; shape.position.y = ZombieTypes.COURSER_BODY_H * 0.5
		agent.radius = 0.28; agent.height = 0.7
	elif ztype == "wisp":   # v10.48: it moves like the rest, so its capsule stands on the floor (a floating
		# capsule sank 0.9 m into the ground and the wisps got stuck all over the map); it reaches just past the core
		cap.radius = 0.3; cap.height = ZombieTypes.WISP_BODY_H; shape.position.y = ZombieTypes.WISP_BODY_H * 0.5
		agent.radius = 0.3; agent.height = 1.6
	var td: Dictionary = ZombieTypes.ALL[ztype]
	var sc: float = td.scale
	var arch_sc := HordeLook.archetype_scale(archetype) if (HordeLook.enabled and HordeLook.uses_archetype(ztype) and archetype != "") else Vector3.ONE
	model.scale = UndeadLook.body_scale(ztype) * sc * arch_sc   # v10.21 + v10.27: archetype body/height variety
	if ZombieTypes.is_heavy(ztype):
		cap.radius = 0.5; cap.height = HEIGHT * sc; shape.position.y = HEIGHT * sc / 2
	elif ztype == "bloater":
		cap.radius = 0.48
	type_scale = model.scale
	model.rotation.y = PI  # model faces +Z; gameplay forward is -Z
	add_child(model)
	for key in ["Walk", "Run", "Run_Arms", "Punch", "Attack", "Death", "Crawl", "HitReact", "HitRecieve", "Idle", "Idle_Attack", "Run_Attack"]:
		var n := ModelLib.anim_name(ap, [key])
		if n != "": anims[key] = n
	if anims.has("HitRecieve") and not anims.has("HitReact"): anims.HitReact = anims.HitRecieve
	if anims.has("Attack") and not anims.has("Punch"): anims.Punch = anims.Attack
	# v7.14: zombie_b's stock Run is a human jog; swap in an original code-built shamble-sprint.
	if ap and variant == "zombie_b" and anims.has("Run"):
		var zr := ZombieRunClip.install(ap, anims.Run)
		if zr != "": anims.Run = zr
	_collect_meshes(model)
	var human := HumanModel.is_human(variant)
	for mi in meshes:
		(mi as GeometryInstance3D).visibility_range_end = 48.0
		for si in (mi as MeshInstance3D).mesh.get_surface_count():
			if human:
				var hm := (mi as MeshInstance3D).get_active_material(si)
				if hm is StandardMaterial3D: (mi as MeshInstance3D).set_surface_override_material(si, _human_mat(hm, ztype, skin))
				continue
			var m := (mi as MeshInstance3D).mesh.surface_get_material(si)
			if m is StandardMaterial3D: (mi as MeshInstance3D).set_surface_override_material(si, _skin_mat(m, ztype, skin))
	ModelLib.set_shadows(model, game == null or game.settings_shadows())
	if ap:
		for k in ["Walk", "Run", "Run_Arms", "Crawl", "Idle"]:
			if anims.has(k): ap.get_animation(anims[k]).loop_mode = Animation.LOOP_LINEAR
		base_scale = randf_range(0.9, 1.1); ap.speed_scale = base_scale
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty(): skel = sks[0]
	if skel:
		zpose = ZombiePose.new(); zpose.configure(ztype); zpose.head_scale = HordeLook.head_scale_for(ztype, UndeadLook.head_scale_for(ztype, variant)); zpose.arms_baked = human
		zpose.head_lift = not human   # v10.29: the human clips already hold the head up
		if HordeLook.enabled and HordeLook.uses_archetype(ztype) and archetype != "":
			zpose.hunch = HordeLook.archetype_hunch(archetype)
		if human: zpose.hunch *= HUMAN_HUNCH
		skel.add_child(zpose)
		_eyes()
		_face_detail()
	_dress()
	_outfit()
	_apply_rim()
	if ztype == "crawler" and can_crawl(): _become_crawler(true)
	if zpose and has_hat(): zpose.head_twitch = 0.3   # hatted heads twitch less so caps stay seated
	if pre_maimed: _maim_silently()
	if not ZombieTypes.is_beast(ztype) and UndeadLook.missing_jaw(randf()): _missing_jaw()
	t = 0.9; groan_cd = randf_range(1, 6)
	if drop_in:
		# climbs over the yard wall: appears on top, drops down with a thud
		model.position.y = 2.6; t = 0.9
		if anims.has("Run"): _play("Run", 0.1, 0.5)
	else:
		model.position.y = -1.8; t = RISE_TIME
		_play("Idle")
		if game and game.fx: game.fx.dirt_burst(global_position); game.fx.grave_scar(global_position)
		if game and game.sfx:
			game.sfx.play_at("dirt_rise", global_position, -6, randf_range(0.85, 1.1))
			game.sfx.play_at("rise_v105", global_position + Vector3.UP * 0.3, -5, voice_pitch)
		if zpose: zpose.reach_target = 1.0; zpose.reach = 1.0; zpose.lift = 1.0   # v10.5: hands break the surface first

## Cold blue-green rim so zombies read as silhouettes in the dark. Shared per source material (batches).
static var _rim_cache := {}
static func _rim_mat(src: StandardMaterial3D) -> StandardMaterial3D:
	if not _rim_cache.has(src):
		var m := src.duplicate() as StandardMaterial3D
		m.rim_enabled = true; m.rim = 0.7; m.rim_tint = 0.15
		_rim_cache[src] = m
	return _rim_cache[src]

## Skin variations: 8 shared tints x grime/blood detail per type (shared materials keep batching).
const SKINS := [Color(0.68, 0.76, 0.6), Color(0.64, 0.68, 0.62), Color(0.74, 0.72, 0.58), Color(0.6, 0.68, 0.66),
	Color(0.70, 0.74, 0.66), Color(0.58, 0.64, 0.62), Color(0.72, 0.75, 0.63), Color(0.62, 0.66, 0.70)]   ## v10.2: more rotting greys, still never orange
var skin := randi() % SKINS.size()
const FILL := 0.12   ## self-fill emission so dark variants stay readable
static var _skin_cache := {}
static var _grime: Texture2D
static func grime_tex() -> Texture2D:
	if _grime == null:
		var n := FastNoiseLite.new(); n.seed = 77; n.frequency = 0.035; n.fractal_octaves = 4
		var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var v := n.get_noise_2d(x, y) * 0.5 + 0.5
				var b := n.get_noise_2d(x * 3.1 + 500, y * 3.1) * 0.5 + 0.5
				# dark grime where v is low, dried blood blotches where b is high
				# v7.14: neutral grey grime only. The atlas meshes sample this almost per-face, so the old
				# red blood/wound blotches tinted whole bodies brown-orange. Wounds now live in the overlay.
				var c := Color(0.62, 0.62, 0.6).lerp(Color.WHITE, smoothstep(0.22, 0.72, v))
				if b > 0.7: c = c.lerp(Color(0.5, 0.47, 0.44), smoothstep(0.7, 0.8, b))
				img.set_pixel(x, y, c)
		_grime = ImageTexture.create_from_image(img)
	return _grime
## v10.28 human undead materials. The rot is already in the textures (tools/gen_human_rot.py), so skin only
## gets a light per-zombie tint (the grim palette, brought up to full brightness and half strength), grime and
## the faint self-fill; clothes and hair keep their baked dirt. Eyes are left to _eyes(). Shared per source.
const HUMAN_HUNCH := 0.5
## v10.44: corpse skin, not a pale mint glow: more of the grey-green tint, a little darker, and no self-fill.
const HUMAN_TINT_MIX := 0.7
const HUMAN_SKIN_DIM := 0.8
const HUMAN_WOUND_SCALE := 2.6   ## finer wound patches on the metre-scale human meshes (zombie_rim wound_scale)
## Dark, dusty hair colours (the Quaternius hair maps are light grey, meant to be tinted).
const HUMAN_HAIR := [Color(0.22, 0.19, 0.16), Color(0.12, 0.11, 0.10), Color(0.30, 0.27, 0.22), Color(0.38, 0.37, 0.35), Color(0.20, 0.13, 0.09)]   ## the zombie clips already stoop; ZombiePose adds half its usual bend on top
static var _human_cache := {}
static func human_kind(mat_name: String) -> String:
	if mat_name.contains("Eye"): return "eye"
	if mat_name.contains("Hair"): return "hair"
	if mat_name.contains("Superhero") or mat_name.contains("Regular"): return "skin"
	return "cloth"
static func human_tint(idx: int, type: String) -> Color:
	var t: Color = HordeLook.skin_tint(idx) if HordeLook.enabled else UndeadLook.skin_tint(idx, SKINS, type)
	var mx := maxf(t.r, maxf(t.g, t.b))
	var full := Color(t.r / mx, t.g / mx, t.b / mx)
	return Color.WHITE.lerp(full, HUMAN_TINT_MIX) * HUMAN_SKIN_DIM
static func _human_mat(src: StandardMaterial3D, type: String, idx: int) -> StandardMaterial3D:
	var kind := human_kind(String(src.resource_name))
	if kind == "eye": return src
	var key := "%d|%s|%d" % [src.get_instance_id(), type, idx if kind != "cloth" else 0]
	if not _human_cache.has(key):
		var m := src.duplicate() as StandardMaterial3D
		m.rim_enabled = false
		if kind == "skin":
			var tint := human_tint(idx, type) * (ZombieTypes.ALL[type].tint as Color)
			m.albedo_color = Color(tint.r, tint.g, tint.b)
			m.detail_enabled = true; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			m.detail_albedo = grime_tex(); m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
			m.roughness = 0.82; m.metallic_specular = 0.25
			m.emission_enabled = false
		elif kind == "hair":
			m.albedo_color = HUMAN_HAIR[posmod(idx, HUMAN_HAIR.size())]; m.roughness = 0.85
		else:
			m.roughness = 0.95
		_human_cache[key] = m
	return _human_cache[key]

static func _skin_mat(src: StandardMaterial3D, type: String, idx: int) -> StandardMaterial3D:
	var key := "%d|%s|%d|%s|%s|%s" % [src.get_instance_id(), type, idx, UndeadLook.grim, HordeLook.enabled, HordeLook.sharp]
	if not _skin_cache.has(key):
		var m := src.duplicate() as StandardMaterial3D
		var base_skin: Color = HordeLook.skin_tint(idx) if (HordeLook.enabled and UndeadLook.grim and not (type in ["brute", "warden", "bloater"])) else UndeadLook.skin_tint(idx, SKINS, type)
		var tint: Color = base_skin * (ZombieTypes.ALL[type].tint as Color)
		m.albedo_color = Color(tint.r, tint.g, tint.b)
		if UndeadLook.grim and type != "bloater": m.albedo_texture = UndeadLook.corpse_tex(src.albedo_texture)   # v10.21
		m.detail_enabled = true; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		m.detail_albedo = grime_tex(); m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
		m.roughness = 0.7; m.metallic_specular = 0.35   # clammy
		if UndeadLook.grim: m.roughness = 0.82; m.metallic_specular = 0.25   # v10.21: dry, dead skin under the flashlight
		# v7.14: uv1_scale stays 1 — scaling UV1 also shifted the albedo atlas lookups onto brown/orange
		# cells (the real cause of "orange zombies"). Light-dependent rim off; zombie_rim overlay instead.
		m.rim_enabled = false
		if HordeLook.enabled and HordeLook.sharp:
			m.normal_enabled = true
			m.normal_texture = HordeLook.skin_normal()
			m.normal_scale = 0.35
		# faint self-fill (no per-zombie light): bodies keep a readable silhouette even outside lamp pools
		m.emission_enabled = true; m.emission = Color(tint.r, tint.g, tint.b) * 0.5; m.emission_energy_multiplier = UndeadLook.fill()
		if type == "bloater":
			m.emission = Color(0.25, 0.4, 0.05); m.emission_energy_multiplier = 0.3
		elif type == "special":
			m.emission = Color(0.16, 0.72, 0.92); m.emission_energy_multiplier = 0.38
		_skin_cache[key] = m
	return _skin_cache[key]

var zpose: ZombiePose
var eyes: Array = []
static var _eye_mat: StandardMaterial3D
## Glowing eyes on the head bone (unshaded + bright emission so they bloom in the dark; no light per zombie).
var head_snap: HeadSnap
func _eyes() -> void:
	var hb := skel.find_bone("Head")
	if hb < 0: return
	head_snap = HeadSnap.new(); head_snap.bone = hb; skel.add_child(head_snap)
	var eye_mat := HordeLook.eye_mat(ztype) if HordeLook.enabled else UndeadLook.eye_mat(UndeadLook.eye_color(spawn_round, ztype))
	if HumanModel.is_human(variant):
		# v10.28: the human bodies have real eyeballs; those glow instead of two floating spheres
		var em := skel.get_node_or_null("Eyes") as MeshInstance3D
		if em: em.material_override = eye_mat; em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; eyes.append(em); return
	var ba := BoneAttachment3D.new(); ba.bone_name = "Head"; skel.add_child(ba)
	var gs := skel.global_transform.basis.get_scale() if skel.is_inside_tree() else skel.basis.get_scale() * model.scale
	var inv := Vector3(1.0 / maxf(gs.x, 0.001), 1.0 / maxf(gs.y, 0.001), 1.0 / maxf(gs.z, 0.001))
	var head_h := HEIGHT * 0.075   # eye height above the head joint
	var er := 0.021 if HordeLook.enabled else 0.016
	var ez := 0.128 if HordeLook.enabled else 0.11
	# v10.28: the sharp face's eye sockets sit wider and further forward on the big cartoon skull,
	# so the cyan spheres move out into them (and just past the skin) instead of hiding by the nose.
	var ex := 0.046
	if HordeLook.enabled and HordeLook.sharp:
		ex = 0.150; ez = 0.255; head_h = 0.160
	for sx in [-1.0, 1.0]:
		var mi := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = er; sm.height = er * 2.0
		sm.radial_segments = 6; sm.rings = 3; mi.mesh = sm; mi.material_override = eye_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = inv; mi.position = Vector3(sx * ex, head_h, ez) * inv
		ba.add_child(mi); eyes.append(mi)

static var _dress_mats := {}
static func _dress_mat(key: String) -> StandardMaterial3D:
	if not _dress_mats.has(key):
		var m := StandardMaterial3D.new()
		match key:
			"plate_horde":
				m.albedo_color = Color(0.08, 0.10, 0.16); m.metallic = 0.78; m.roughness = 0.48
				m.rim_enabled = true; m.rim = 0.65; m.rim_tint = 0.4
			"plate_legacy":
				m.albedo_color = Color(0.22, 0.21, 0.2); m.metallic = 0.8; m.roughness = 0.45
				m.rim_enabled = true; m.rim = 0.5
			"ember_horde":
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color = Color(1.0, 0.17, 0.84, 0.28)
			"ember_horde_sharp":
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color = Color(1.0, 0.17, 0.84, 0.06)
			"ember_legacy":
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color = Color(1.0, 0.42, 0.06, 0.3)
			"bloater_glow":
				m.albedo_color = Color(0.6, 0.95, 0.2); m.emission_enabled = true
				m.emission = Color(0.55, 1.0, 0.15); m.emission_energy_multiplier = 1.6
			"special_cyan":
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = HordeLook.EYE_CYAN * 1.6; m.emission_enabled = true
				m.emission = HordeLook.EYE_CYAN; m.emission_energy_multiplier = 2.8
			"special_magenta":
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = HordeLook.RIM_MAGENTA * 1.4; m.emission_enabled = true
				m.emission = HordeLook.RIM_MAGENTA; m.emission_energy_multiplier = 2.4
		_dress_mats[key] = m
	return _dress_mats[key]

## Type silhouettes: brute dark-navy armoured plates + glowing weak head, bloater pustules, glowing special accents.
func _dress() -> void:
	if ztype in ["walker", "sprinter", "crawler", "courser", "wisp"]: return
	var root := model
	var inv := Vector3.ONE
	if skel: var gs := skel.global_transform.basis.get_scale(); inv = Vector3(1.0 / gs.x, 1.0 / gs.y, 1.0 / gs.z)
	var plate := _dress_mat("plate_horde" if HordeLook.enabled else "plate_legacy")
	var glow := _dress_mat("bloater_glow")
	var parts: Array = []
	if ZombieTypes.is_heavy(ztype):
		# v10: no helmet. The bare glowing skull is the weak point; everything else is plated.
		var ember := _dress_mat(("ember_horde_sharp" if HordeLook.sharp else "ember_horde") if HordeLook.enabled else "ember_legacy")
		var halo_sz := Vector3(0.46, 0.46, 0.46) if (HordeLook.enabled and HordeLook.sharp) else Vector3(1.0, 1.0, 1.0)
		parts = [["Head", halo_sz, Vector3(0, 0.3, 0.02), ember], ["Torso", Vector3(0.62, 0.36, 0.12), Vector3(0, 0.12, -0.26), plate], ["Shoulder.L", Vector3(0.3, 0.12, 0.34), Vector3(0, 0.08, 0), plate],
			["Shoulder.R", Vector3(0.3, 0.12, 0.34), Vector3(0, 0.08, 0), plate], ["Torso", Vector3(0.62, 0.4, 0.14), Vector3(0, 0.12, 0.3), plate]]
	elif ztype == "special":
		var cy := _dress_mat("special_cyan")
		var mg := _dress_mat("special_magenta")
		var core_bone := "Torso" if (skel and skel.find_bone("Torso") >= 0) else "Body"
		parts = [
			[core_bone, Vector3(0.18, 0.18, 0.18), Vector3(0.0, 0.16, 0.22), cy],
			[core_bone, Vector3(0.11, 0.11, 0.11), Vector3(-0.22, 0.26, 0.10), mg],
			[core_bone, Vector3(0.11, 0.11, 0.11), Vector3(0.22, 0.26, 0.10), mg],
		]
	else:
		for i in 6: parts.append(["Body", Vector3.ONE * randf_range(0.12, 0.2), Vector3(randf_range(-0.2, 0.2), randf_range(0.1, 0.55), randf_range(0.05, 0.22)), glow])
	for pt in parts:
		var holder: Node3D = root
		if skel and skel.find_bone(pt[0]) >= 0:
			var ba := BoneAttachment3D.new(); ba.bone_name = pt[0]; skel.add_child(ba); holder = ba
		var mi := MeshInstance3D.new()
		if ZombieTypes.is_heavy(ztype) and pt[0] == "Head":
			var hm := SphereMesh.new(); hm.radius = pt[1].x / 2; hm.height = pt[1].x; hm.radial_segments = 20; hm.rings = 10; mi.mesh = hm
		elif ZombieTypes.is_heavy(ztype):
			var bm := BoxMesh.new(); bm.size = pt[1]; mi.mesh = bm
		else:
			var sm := SphereMesh.new(); sm.radius = pt[1].x / 2; sm.height = pt[1].x; sm.radial_segments = 8; sm.rings = 4; mi.mesh = sm
			if ztype == "bloater": pustules.append(mi)
		mi.material_override = pt[3]
		var grow: Vector3 = model.scale if ZombieTypes.is_heavy(ztype) else Vector3.ONE
		if holder != root: mi.scale = inv * grow; mi.position = pt[2] * inv * grow
		else: mi.position = pt[2]
		mi.set_meta("base_scale", mi.scale)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	if ztype == "bloater":
		var l := OmniLight3D.new(); l.light_color = Color(0.5, 1.0, 0.2); l.light_energy = 0.8; l.omni_range = 2.5
		l.position = Vector3(0, 1.0, 0); add_child(l)
	if ZombieTypes.is_heavy(ztype):
		weak_light = OmniLight3D.new(); weak_light.light_color = HordeLook.RIM_MAGENTA if HordeLook.enabled else Color(1.0, 0.45, 0.1); weak_light.light_energy = 1.1; weak_light.omni_range = 2.6
		weak_light.position = Vector3(0, head_y() + 0.25, 0); add_child(weak_light)


## v10.28: brow, sockets, nose, ears, jaw and teeth on the head bone. Shared meshes/materials.
var face_nodes: Array = []
func _face_detail() -> void:
	for n in face_nodes:
		if is_instance_valid(n): n.queue_free()
	face_nodes.clear()
	if skel == null or not HordeLook.enabled or not HordeLook.sharp: return
	if HumanModel.is_human(variant): return   # v10.29: real faces (brows, eyes, nose, ears) are in the mesh
	if skel.find_bone("Head") < 0: return
	var ba := BoneAttachment3D.new(); ba.bone_name = "Head"; skel.add_child(ba); face_nodes.append(ba)
	var gs := skel.global_transform.basis.get_scale() if skel.is_inside_tree() else skel.basis.get_scale() * model.scale
	var inv := Vector3(1.0 / maxf(gs.x, 0.001), 1.0 / maxf(gs.y, 0.001), 1.0 / maxf(gs.z, 0.001))
	for pt in HordeLook.face_parts():
		var mi := MeshInstance3D.new(); mi.mesh = part_mesh(pt[0])
		mi.material_override = cloth_mat(pt[3], false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sz: Vector3 = pt[1]
		mi.scale = inv * sz
		mi.position = (pt[2] as Vector3) * inv
		ba.add_child(mi)

## v7.4 variety: procedural (original) clothing on light zombies — worker hi-vis + hard hat, lab coat, guard uniform + cap, or bare rags.
const OUTFITS := UndeadLook.OUTFITS
var outfit := ""
var archetype := ""       ## v10.27 HordeLook archetype id (laborer/nurse/business/farmer/punk/waitress/mechanic/elderly)
var pre_maimed := false   ## spawns already missing a forearm
static func pick_outfit(type: String, roll: int) -> String:
	return UndeadLook.pick_outfit(type, roll)
## v7.5: [bone, shape, size, centre, colour, emissive]. shape: "shell" (rounded elliptical tube), "dome" (rounded cap), "brim", "patch".
## Centre/size are in the character's height-normalised model space (HEIGHT = 1.8, front = +Z), measured per variant
## with a vertex/bone probe. zombie_a: torso y 0.6..0.95, x +-0.31, z -0.40..0.06; hips y 0.45..0.6; skull top y 1.8 (z -0.09..0.37).
## zombie_b: body y 0.5..1.1, x +-0.22, z -0.11..0.42; head top y 1.8 (x +-0.25, z -0.15..0.36). Hats sit ON the skull, not inside it.
const FIT := {
	"zombie_a": {"chest": ["Torso", Vector3(0, 0.77, -0.17), Vector3(0.68, 0.36, 0.52)], "hips": ["Hips", Vector3(0, 0.5, -0.17), Vector3(0.7, 0.2, 0.52)],
		"head": ["Head", Vector3(0, 1.65, 0.12), Vector3(0.64, 0.36, 0.68)], "badge_z": 0.09},
	"zombie_b": {"chest": ["Body", Vector3(0, 0.84, 0.06), Vector3(0.5, 0.42, 0.58)], "hips": ["Body", Vector3(0, 0.58, 0.05), Vector3(0.5, 0.16, 0.36)],
		"head": ["Head", Vector3(0, 1.62, 0.12), Vector3(0.68, 0.26, 0.62)], "badge_z": 0.37},
	# v10.28 human bodies (measured from the rest pose of human_m/f.scn: shirt y 0.92-1.55, skull top 1.8,
	# head about 0.18 m wide). Archetype coats, dresses, caps and badges sit over the real peasant clothes.
	"human_m": {"chest": ["Torso", Vector3(0, 1.25, -0.02), Vector3(0.47, 0.44, 0.35)], "hips": ["Hips", Vector3(0, 0.95, -0.03), Vector3(0.42, 0.18, 0.31)],
		"head": ["Head", Vector3(0, 1.77, -0.01), Vector3(0.22, 0.13, 0.24)], "badge_z": 0.16},
	"human_f": {"chest": ["Torso", Vector3(0, 1.26, -0.01), Vector3(0.39, 0.40, 0.31)], "hips": ["Hips", Vector3(0, 0.96, -0.03), Vector3(0.40, 0.18, 0.31)],
		"head": ["Head", Vector3(0, 1.76, -0.01), Vector3(0.21, 0.13, 0.23)], "badge_z": 0.15},
}
static func outfit_parts(o: String, v := "zombie_a") -> Array:
	if not FIT.has(v): return []
	var f: Dictionary = FIT[v]
	var ch: Array = f.chest; var hp: Array = f.hips; var hd: Array = f.head
	var c: Vector3 = ch[1]; var cs: Vector3 = ch[2]; var h: Vector3 = hd[1]; var hs: Vector3 = hd[2]
	var bz: float = f.badge_z
	var top := c.y + cs.y * 0.3
	match o:
		"worker": return [[ch[0], "shell", cs, c, Color(0.95, 0.45, 0.05), false],
			[ch[0], "shell", Vector3(cs.x * 1.03, 0.035, cs.z * 1.03), c - Vector3(0, cs.y * 0.22, 0), Color(0.85, 0.9, 0.8), true],
			[ch[0], "shell", Vector3(cs.x * 1.03, 0.035, cs.z * 1.03), c + Vector3(0, cs.y * 0.18, 0), Color(0.85, 0.9, 0.8), true],
			[hd[0], "dome", hs, h, Color(0.9, 0.75, 0.1), false],
			[hd[0], "brim", Vector3(hs.x * 1.18, 0.03, hs.z * 1.18), h + Vector3(0, hs.y * 0.08, 0.02), Color(0.85, 0.7, 0.1), false]]
		"labcoat": return [[ch[0], "shell", cs * Vector3(1.02, 1.04, 1.02), c, Color(0.82, 0.84, 0.8), false],
			[hp[0], "shell", hp[2] * Vector3(1.05, 1.6, 1.05), hp[1] - Vector3(0, hp[2].y * 0.4, 0), Color(0.78, 0.8, 0.76), false],
			[ch[0], "patch", Vector3(0.1, 0.07, 0.02), Vector3(cs.x * 0.2, top, bz), Color(0.3, 0.5, 0.7), false]]
		"guard": return [[ch[0], "shell", cs, c, Color(0.1, 0.13, 0.24), false],
			[hp[0], "shell", Vector3(hp[2].x * 1.04, 0.06, hp[2].z * 1.04), hp[1] + Vector3(0, hp[2].y * 0.4, 0), Color(0.03, 0.03, 0.03), false],
			[hd[0], "dome", hs * Vector3(1.0, 0.85, 1.0), h, Color(0.08, 0.1, 0.2), false],
			[hd[0], "brim", Vector3(hs.x * 0.75, 0.03, hs.z * 0.5), h + Vector3(0, hs.y * 0.12, hs.z * 0.45), Color(0.04, 0.05, 0.1), false],
			[ch[0], "patch", Vector3(0.07, 0.07, 0.02), Vector3(-cs.x * 0.2, top, bz), Color(0.85, 0.7, 0.2), true]]
		"soldier": return [[ch[0], "shell", cs, c, Color(0.28, 0.32, 0.22), false],
			[hp[0], "shell", hp[2] * Vector3(1.04, 1.15, 1.04), hp[1], Color(0.22, 0.24, 0.18), false],
			[ch[0], "patch", Vector3(0.08, 0.06, 0.02), Vector3(cs.x * 0.18, top, bz), Color(0.35, 0.22, 0.1), false],
			[hd[0], "dome", hs * Vector3(0.95, 0.7, 0.95), h + Vector3(0, hs.y * 0.05, 0), Color(0.24, 0.26, 0.18), false],
			[hd[0], "brim", Vector3(hs.x * 0.7, 0.025, hs.z * 0.45), h + Vector3(0, hs.y * 0.08, hs.z * 0.4), Color(0.18, 0.2, 0.14), false]]
		"diner": return [[ch[0], "shell", cs * Vector3(1.02, 0.9, 1.02), c, Color(0.45, 0.12, 0.16), false],
			[ch[0], "shell", Vector3(cs.x * 1.08, cs.y * 0.7, cs.z * 0.35), c + Vector3(0, -cs.y * 0.05, cs.z * 0.28), Color(0.78, 0.74, 0.68), false],
			[hp[0], "shell", hp[2] * Vector3(1.05, 1.3, 1.05), hp[1] - Vector3(0, hp[2].y * 0.15, 0), Color(0.2, 0.18, 0.16), false]]
		"mechanic": return [[ch[0], "shell", cs * Vector3(1.04, 1.05, 1.04), c, Color(0.22, 0.32, 0.4), false],
			[hp[0], "shell", hp[2] * Vector3(1.08, 1.5, 1.08), hp[1] - Vector3(0, hp[2].y * 0.25, 0), Color(0.18, 0.26, 0.32), false],
			[ch[0], "patch", Vector3(0.09, 0.07, 0.02), Vector3(-cs.x * 0.18, top, bz), Color(0.7, 0.45, 0.1), true]]
	return []
static var _mesh_cache := {}
## Unit-sized rounded meshes (scaled per part) — no more raw boxes.
static func part_mesh(shape: String) -> Mesh:
	if not _mesh_cache.has(shape):
		var m: Mesh
		match shape:
			"shell", "brim":
				var cm := CylinderMesh.new(); cm.top_radius = 0.5; cm.bottom_radius = 0.5 if shape == "brim" else 0.53
				cm.height = 1.0; cm.radial_segments = 14; cm.rings = 2; m = cm
			"dome", "bun":
				var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 14; sm.rings = 7; m = sm
			"spike":
				var sp := CylinderMesh.new(); sp.top_radius = 0.04; sp.bottom_radius = 0.5; sp.height = 1.0; sp.radial_segments = 8; sp.rings = 1; m = sp
			"mohawk":
				var pr := PrismMesh.new(); pr.size = Vector3.ONE; m = pr
			_:
				var bm := BoxMesh.new(); bm.size = Vector3.ONE; m = bm
		_mesh_cache[shape] = m
	return _mesh_cache[shape]
static var _cloth_cache := {}
static func cloth_mat(c: Color, emissive: bool) -> StandardMaterial3D:
	var k := "%s|%s" % [c.to_html(), emissive]
	if not _cloth_cache.has(k):
		var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.95
		m.detail_enabled = true; m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL; m.detail_albedo = grime_tex()
		if emissive: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 0.6
		_cloth_cache[k] = m
	return _cloth_cache[k]
var outfit_nodes: Array = []
func set_outfit(o: String) -> void:
	outfit = o; _outfit()
	if zpose: zpose.head_twitch = 0.3 if has_hat() else 1.0
func set_archetype(a: String) -> void:
	archetype = a; _outfit()
	if zpose:
		if HordeLook.enabled and archetype != "": zpose.hunch = HordeLook.archetype_hunch(archetype)
		zpose.head_twitch = 0.3 if has_hat() else 1.0
func has_hat() -> bool:
	if HordeLook.enabled and archetype != "" and HordeLook.uses_archetype(ztype):
		return HordeLook.archetype_parts(archetype, variant).any(func(p): return p[1] in ["dome", "brim", "mohawk", "bun"])
	return outfit_parts(outfit, variant).any(func(p): return p[1] == "dome" and UndeadLook.keeps_part(p[1]))
func _outfit() -> void:
	for n in outfit_nodes: if is_instance_valid(n): n.queue_free()
	outfit_nodes.clear()
	if skel == null: return
	var use_horde := HordeLook.enabled and archetype != "" and HordeLook.uses_archetype(ztype)
	if not use_horde and outfit == "":
		if HumanModel.is_human(variant): _human_dye([])   # back to the plain clothes
		return
	var parts: Array = HordeLook.archetype_parts(archetype, variant) if use_horde else outfit_parts(outfit, variant)
	if use_horde and HordeLook.sharp:
		parts = parts.duplicate()
		parts.append_array(HordeLook.sharp_details(archetype, variant))
	var human := HumanModel.is_human(variant)
	if human: parts = _human_dye(parts)
	var model_from_skel := model.global_transform.affine_inverse() * skel.global_transform
	var k := model_height() / HEIGHT   # parts are authored at HEIGHT; follow the per-zombie height jitter
	for pt in parts:
		if not use_horde and not UndeadLook.keeps_part(pt[1]): continue   # v10.21: no toy hats in legacy mode
		var bi := skel.find_bone(pt[0])
		if bi < 0: continue
		var ba := BoneAttachment3D.new(); ba.bone_name = pt[0]; skel.add_child(ba); outfit_nodes.append(ba)
		var mi := MeshInstance3D.new(); mi.mesh = part_mesh(pt[1])
		var col: Color = pt[4] if use_horde else UndeadLook.grim_cloth(UndeadLook.tint_cloth(pt[4], outfit, skin))
		var glows: bool = bool(pt[5]) if use_horde else UndeadLook.cloth_glows(pt[5])
		mi.material_override = cloth_mat(col, glows)
		var at: Vector3 = pt[3]
		if human and pt[0] == "Hips" and pt[1] == "patch": at.z -= HUMAN_HIP_INSET   # aprons/stains sit on the trousers
		var want := Transform3D(Basis.from_scale(pt[2] * k), at * k)   # in model space
		# BoneAttachment applies the bone pose in skeleton space; undo the skeleton->model part too
		mi.transform = (model_from_skel * skel.get_bone_global_rest(bi)).affine_inverse() * want
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ba.add_child(mi)
## v10.28: the human bodies already wear real shirts and trousers, so the archetype's big coat/skirt
## shells would read as humps. Drop them and dye the real clothes with the shell colours instead; the
## small parts (caps, hair, badges, ties, aprons, belts, mohawk, spikes, blood) stay as extra detail.
const HUMAN_HIP_INSET := 0.05
const HUMAN_SHELL_MAX_H := 0.1   # thinner shells are belts and bands: keep them
static var _dye_cache := {}
func _human_dye(parts: Array) -> Array:
	var top := Color.WHITE; var legs := Color.WHITE; var got_top := false; var got_legs := false
	var kept := []
	for pt in parts:
		if pt[1] == "shell" and (pt[2] as Vector3).y >= HUMAN_SHELL_MAX_H:
			if pt[0] == "Torso" and not got_top: top = pt[4]; got_top = true
			elif pt[0] == "Hips" and not got_legs: legs = pt[4]; got_legs = true
			continue
		kept.append(pt)
	for mi in meshes:
		if not (mi is MeshInstance3D) or not is_instance_valid(mi): continue
		var n := String(mi.name)
		if not n.contains("_Peasant_"): continue
		var col := Color.WHITE
		if n.ends_with("_Body") or n.ends_with("_Arms"): col = top if got_top else Color.WHITE
		elif n.ends_with("_Legs"): col = legs if got_legs else Color.WHITE
		var m3 := mi as MeshInstance3D
		for si in m3.mesh.get_surface_count():
			var key := "undyed_%d" % si
			if not m3.has_meta(key): m3.set_meta(key, m3.get_active_material(si))
			var base: Material = m3.get_meta(key)
			if base == null or human_kind(String(base.resource_name)) != "cloth": continue
			m3.set_surface_override_material(si, base if col == Color.WHITE else dye_mat(base, col))
	return kept
## Cloth dye: the archetype colour lifted so its brightest channel is at least 0.7 (the peasant texture
## is mid-grey cloth, so a raw near-black multiply would erase its folds and stitching).
static func human_dye_color(c: Color) -> Color:
	var mx := maxf(c.r, maxf(c.g, c.b))
	var k := maxf(1.0, 0.7 / maxf(mx, 0.01))
	return Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0))
static func dye_mat(src: Material, col: Color) -> Material:
	if not (src is StandardMaterial3D): return null
	var key := "%d|%s" % [src.get_instance_id(), col.to_html()]
	if not _dye_cache.has(key):
		var m := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.albedo_color = human_dye_color(col)
		_dye_cache[key] = m
	return _dye_cache[key]
## Height of the character in model space (ModelLib normalises it to HEIGHT * jitter).
func model_height() -> float:
	return float(get_meta("char_h", HEIGHT))
func _maim_silently() -> void:
	var b := "LowerArm.L" if randf() < 0.5 else "LowerArm.R"
	if skel and skel.find_bone(b) >= 0: arm_lost = true; _pop_bone(b)

## v10.4: some undead are already missing a lower jaw (original procedural wound, not a ripped asset).
func _missing_jaw() -> void:
	for b in ["Jaw", "jaw", "Mandible", "Chin"]:
		if skel and skel.find_bone(b) >= 0:
			_pop_bone(b); return
	if skel == null or skel.find_bone("Head") < 0: return
	var ba := BoneAttachment3D.new(); ba.bone_name = "Head"; skel.add_child(ba)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.05; sm.height = 0.07; sm.radial_segments = 8; sm.rings = 4
	mi.mesh = sm; mi.material_override = _gore_mat()
	var gs := skel.global_transform.basis.get_scale() if skel.is_inside_tree() else Vector3.ONE
	var inv := Vector3(1.0 / maxf(gs.x, 0.001), 1.0 / maxf(gs.y, 0.001), 1.0 / maxf(gs.z, 0.001))
	mi.scale = inv
	mi.position = Vector3(0, -0.07, 0.08) * inv; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ba.add_child(mi)

var gore_nodes: Array = []
static var _gore_shared: StandardMaterial3D
static func _gore_mat() -> StandardMaterial3D:
	if _gore_shared == null:
		_gore_shared = StandardMaterial3D.new()
		_gore_shared.albedo_color = Color(0.28, 0.04, 0.04)
		_gore_shared.roughness = 0.9
		_gore_shared.emission_enabled = true
		_gore_shared.emission = Color(0.25, 0.02, 0.02)
		_gore_shared.emission_energy_multiplier = 0.25
	return _gore_shared

## Per-limb gore patch on the hit bone (shared material, capped for mobile draw calls).
func _limb_gore(part: String) -> void:
	if skel == null or gore_nodes.size() >= 4: return
	var bone := "Head" if part == "head" else ("LowerLeg.L" if part == "legs" else "Torso")
	if skel.find_bone(bone) < 0:
		bone = "Body" if skel.find_bone("Body") >= 0 else ("Head" if skel.find_bone("Head") >= 0 else "")
	if bone == "": return
	var ba := BoneAttachment3D.new(); ba.bone_name = bone; skel.add_child(ba); gore_nodes.append(ba)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.06 if part == "head" else 0.08; sm.height = sm.radius * 1.4; sm.radial_segments = 8; sm.rings = 4
	mi.mesh = sm; mi.material_override = _gore_mat()
	mi.position = Vector3(randf_range(-0.06, 0.06), randf_range(-0.04, 0.05), 0.1)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ba.add_child(mi)

func _collect_meshes(n: Node) -> void:
	if n is MeshInstance3D: meshes.append(n)
	for c in n.get_children(): _collect_meshes(c)

## v10.6 one-shot sound / dust / animation cues as the window climb moves through its phases.
func _climb_cue(ph: String) -> void:
	if game == null or window == null: return
	match ph:
		"grab":
			_play("Punch" if anims.has("Punch") else "Idle", 0.15, 0.6)
			game.sfx.play_at("sill_grab_v106", window.center(), -3, randf_range(0.9, 1.1))
			game.fx.splinters(window.global_position + Vector3(0, WindowClimb.SILL_Y, 0))
		"haul":
			_play("Walk" if anims.has("Walk") else "Idle", 0.2, 0.55)
			game.sfx.play_at("climb_v6", window.center(), -4, randf_range(0.9, 1.1))
		"perch":
			_play("Idle" if anims.has("Idle") else "Walk", 0.2)
			game.sfx.play_at(_attack_sfx(), window.center(), -6, voice_pitch)
		"land":
			_play("Run" if (runner and anims.has("Run")) else ("Walk" if anims.has("Walk") else "Idle"), 0.15)
			if ztype != "wisp":
				game.sfx.play_at("land_thud", global_position, -5, randf_range(0.8, 1.0))
				game.fx.dirt_burst(global_position)

## v11.0 co-op: whom to chase. Solo: always the local player. Co-op: the nearest standing player
## (Coop.pick_target), re-picked every Coop.RETARGET seconds so it doesn't flip between two.
var _chase_tgt = null
var _chase_t := 0.0
func _chase_target(dt: float):
	if game == null: return null
	if not game.has_method("target_player") or game.players.size() <= 1: return game.player
	_chase_t -= dt
	if _chase_t <= 0.0 or not is_instance_valid(_chase_tgt) or _chase_tgt.spectating:
		_chase_tgt = game.target_player(global_position); _chase_t = Coop.RETARGET
	return _chase_tgt
func _nearest_player(at: Vector3):
	if game == null: return null
	if not game.has_method("target_player") or game.players.size() <= 1: return game.player
	return game.target_player(at)

## v10.6.1: an undead waiting its turn at an open window still claws at anyone standing in reach of it.
func _window_swipe(dt: float) -> void:
	swipe_cd -= dt
	var pl = _nearest_player(window.inside_point)
	if pl and swipe_cd <= 0.0 and not pl.is_downed and _flat_dist(pl.global_position) < SWIPE_REACH + 0.6 \
			and pl.global_position.distance_to(window.inside_point) < SWIPE_REACH:
		swipe_cd = 1.3
		pl.take_damage(SWIPE_DAMAGE * dmg_mult, global_position)
		game.sfx.play_at(_attack_sfx(), window.center(), -2, voice_pitch)

func _play(key: String, blend := 0.2, spd := 1.0) -> void:
	if ap == null or not anims.has(key): return
	if cur_anim == key and ap.is_playing(): return
	cur_anim = key
	if not STRIDE.has(key): ap.speed_scale = base_scale
	ap.play(anims[key], blend, spd)

## Stride matching: playback rate follows the zombie's real ground speed (smoothed), so feet don't
## skate when it is shoved, slowed in a crowd or speeding up; nearly stopped in a jam -> idle sway.
var ground_speed := -1.0
var base_scale := 1.0   ## per-zombie playback variance
const STRIDE := {"Crawl": 0.6, "Run": 3.2, "Run_Arms": 3.6, "Walk": 1.1}
static func stride_rate(clip: String, v: float) -> float:
	var lo := 0.55 if clip.begins_with("Run") else 0.6
	return clampf(v / STRIDE.get(clip, 1.1), lo, 1.6)

## v7.13: the run cycle follows the gait tier (jog → Run, sprint → Run_Arms).
func locomotion_clip() -> String:
	var tier: int = gait if gait != Gait.Tier.WALK else Gait.Tier.JOG
	if ztype == "sprinter": tier = Gait.Tier.SPRINT
	return Gait.clip_for(tier, anims)

func _locomotion() -> void:
	var hv := Vector2(velocity.x, velocity.z).length()
	ground_speed = hv if ground_speed < 0.0 else lerpf(ground_speed, hv, 0.15)
	var clip := "Crawl" if crawler and anims.has("Crawl") else "Walk" if proc_crawl else (locomotion_clip() if runner else "Walk")
	if ground_speed < (0.25 if cur_anim == "Idle" else 0.12) and anims.has("Idle") and not crawler and is_physics_processing() and state != State.DEAD:
		_play("Idle", 0.35)
		return
	_play(clip, 0.3, 1.0)
	if ap and cur_anim == clip: ap.speed_scale = base_scale * stride_rate(clip, ground_speed if ground_speed > 0.01 else speed)

## part: "head", "leg" or "body" (from the hit height).
const SWIPE_DAMAGE := 45.0     ## 100 HP player: down on the third hit (2 with chip damage)
const CRAWLER_DAMAGE := 30.0
const SWIPE_REACH := 1.7        ## reach-through-the-window range
var knifed := false
var stuck_t := 0.0
var last_pos := Vector3.ZERO
var swipe_cd := 1.0

func take_damage(dmg: int, headshot: bool, player, part := "body", force := Vector3.ZERO, knife := false) -> void:
	if state == State.DEAD or puppet: return   # v10.34: a puppet's health belongs to the host
	if game and game.power.active("onetouch"): dmg = maxi(dmg, hp)
	knifed = knife
	dmg = ZombieTypes.damage_taken(ztype, dmg, headshot, explosive_hit, exposed)
	if ZombieTypes.is_heavy(ztype) and not headshot and not explosive_hit and not exposed and game and game.fx:
		game.fx.sparks(global_position + Vector3.UP * 1.3, force.normalized() * -1.0 + Vector3.UP * 0.3, Color(1, 0.8, 0.4), 8, 0.3, 4.0)
		game.sfx.play_at("plank_rip", global_position + Vector3.UP * 1.3, -12, 2.2)
	hp -= dmg
	flash_t = CombatLook.HIT_FLASH_TIME
	if game and game.fx:
		var hit_at := global_position + Vector3.UP * (1.55 if headshot else 1.1)
		if ztype != "wisp": game.fx.flesh_flash(hit_at, force)
	# v7.11 gibbing: heavy hits and explosives tear limbs off (legs → crawler) on non-lethal hits
	if hp > 0 and not headshot:
		var g := Gib.decide(part, float(dmg) / max_hp, explosive_hit, randf(), arm_lost, crawler)
		if g in ["arm", "both"]: _lose_arm()
		if g in ["legs", "both"] and can_crawl() and not crawler:
			_become_crawler()
			if game and game.fx: game.fx.gibs(global_position + Vector3.UP * 0.5, 5, self, force * 0.3)
	if part == "legs" and not crawler:
		leg_damage += dmg
		if leg_damage > max_hp * 0.45 and can_crawl() and hp > 0:
			_become_crawler()
	if hp <= 0:
		die(player, headshot, force, dmg)
		return
	if ztype != "wisp": _limb_gore(part)
	_apply_rim()
	# stagger: knocked back, slowed, interrupts a wind-up on big hits
	var heavy := float(dmg) / max_hp * (0.25 if ZombieTypes.is_heavy(ztype) else 1.0)
	if state == State.CHASE and not crawler:
		var f := force; f.y = 0
		knock += f.limit_length(6.0) * clampf(heavy * 2.5, 0.15, 1.0)
		stagger_t = maxf(stagger_t, clampf(0.12 + heavy * 0.8, 0.12, 0.6))
		if heavy > 0.2 and slam_t <= 0.0: windup_t = -1.0; lunge_t = 0.0
		if heavy > 0.12 or headshot:
			cur_anim = ""; _play("HitReact", 0.04, 1.4); attack_anim_t = stagger_t
	# directional hit reaction: head snaps back, side hits twist, leg hits stumble, big hits shove
	var side := 0.0
	if force.length() > 0.01: side = force.normalized().dot(global_basis.x)
	var hpart := "head" if headshot else ("leg" if part == "legs" else "torso")
	var kind := HitReact.classify(hpart, float(dmg) / max_hp, side)
	var pose := HitReact.pose(kind) * (0.35 if ZombieTypes.is_heavy(ztype) else 1.0)
	if kind == HitReact.Kind.HEAD_SNAP and head_snap: head_snap.snap(randf_range(-1.0, 1.0))
	if not crawler:
		model.rotation.x = lean + pose.x if kind != HitReact.Kind.NONE else lean + clampf(-heavy * 0.9, -0.35, 0.0)
		react_yaw = pose.y; react_roll = pose.z
		if state == State.CHASE: stagger_t = maxf(stagger_t, HitReact.stagger_time(kind) * (0.4 if ZombieTypes.is_heavy(ztype) else 1.0))

## v7.11: the round's last zombie glows red (cheap omni, no shadow) so it can be found.
var last_glow: OmniLight3D
func mark_last() -> void:
	if last_glow: return
	last_glow = OmniLight3D.new(); last_glow.light_color = Color(1.0, 0.1, 0.05); last_glow.light_energy = 1.6
	last_glow.omni_range = 3.0; last_glow.position = Vector3(0, 1.2, 0); last_glow.shadow_enabled = false
	add_child(last_glow)
	# v7.12: unshaded pulsing red rim on every mesh so it reads even under bright lamps
	if _rim_last == null:
		_rim_last = ShaderMaterial.new(); _rim_last.shader = load("res://shaders/last_rim.gdshader")
	for m in meshes:
		if m is GeometryInstance3D: (m as GeometryInstance3D).material_overlay = _rim_last
static var _rim_last: ShaderMaterial
## v7.14 rim/wound overlay: 4 shared materials (wound level 0..3) so it batches; lamp-independent.
const RIM_COLOR := Color(0.55, 0.66, 0.78)
const WOUND_LEVELS := 4
static var _rim_mats := {}
static func wound_level(hp_frac: float) -> int:
	if hp_frac >= 0.75: return 0
	if hp_frac >= 0.5: return 1
	if hp_frac >= 0.25: return 2
	return 3
static func rim_material(level: int, type := "walker") -> ShaderMaterial:
	var lv := clampi(level, 0, WOUND_LEVELS - 1)
	var bucket := ("horde_special" if type == "special" else "horde") if HordeLook.enabled else "legacy"
	if HordeLook.enabled and HordeLook.sharp: bucket += "_sharp"
	var key := "%s|%d" % [bucket, lv]
	if not _rim_mats.has(key):
		var sh: Shader = load("res://shaders/zombie_rim.gdshader")
		var m := ShaderMaterial.new(); m.shader = sh
		if HordeLook.enabled:
			m.set_shader_parameter("rim_color", HordeLook.rim_color(type))
			m.set_shader_parameter("rim_strength", HordeLook.rim_strength(type))
		else:
			m.set_shader_parameter("rim_color", RIM_COLOR)
		m.set_shader_parameter("wound", float(lv) / (WOUND_LEVELS - 1))
		m.set_shader_parameter("wound_seed", float(lv) * 3.7)
		_rim_mats[key] = m
	return _rim_mats[key]
var _wound_lv := -1
func _apply_rim() -> void:
	if last_glow or ztype == "wisp": return   # v10.48: light has no wounds
	var human := HumanModel.is_human(variant)
	# v10.28: the human bodies already carry their rot and dried blood in the textures
	var lv := maxi(wound_level(float(hp) / maxf(1.0, float(max_hp))), UndeadLook.base_wound())   # v10.44: humans show wounds from the start too
	if crawler: lv = maxi(lv, 2)
	if lv == _wound_lv: return
	_wound_lv = lv
	var mat := rim_material(lv, ztype)
	for m in meshes:
		if m is GeometryInstance3D and is_instance_valid(m):
			(m as GeometryInstance3D).material_overlay = mat
			# instance seed: same shared material (batches) but different wound placement per zombie
			(m as GeometryInstance3D).set_instance_shader_parameter("wound_id", float(skin))
			if human: (m as GeometryInstance3D).set_instance_shader_parameter("wound_scale", HUMAN_WOUND_SCALE)
## v7.14 blood trail: distance walked since the last drop.
var trail_dist := 0.0
func _trail(moved: float) -> void:
	if ztype == "wisp": return   # v10.48: it leaves no blood
	trail_dist += moved
	var hf := float(hp) / maxf(1.0, float(max_hp))
	if BloodTrail.should_drop(trail_dist, hf, crawler):
		trail_dist = 0.0
		if game and game.fx and game.fx.has_method("trail_mark"):
			game.fx.trail_mark(global_position, -global_basis.z, BloodTrail.mark_size(hf, crawler))
## v7.12 rim strength (0..1) for the pulse at time t: never fully dark so the outline always reads.
static func last_pulse(t: float) -> float: return 0.55 + 0.45 * (0.5 + 0.5 * sin(t * TAU * 1.4))
## v7.12 sprint ramp: in later rounds a chaser speeds up the longer it hunts (walk → jog → sprint).
var spawn_round := 1
var chase_time := 0.0
func _ramp(dt: float) -> void:
	if crawler or ZombieTypes.is_heavy(ztype) or ztype != "walker": return
	chase_time += dt
	var nt := Gait.ramp(gait, spawn_round, chase_time)
	if nt == gait: return
	gait = nt; runner = true
	speed = Gait.speed(gait, spawn_round) * randf_range(0.95, 1.08)
	lean = Gait.lean(gait)
	if game and game.sfx: game.sfx.play_at(UndeadEntry.groan_sound(voice), global_position + Vector3.UP * 1.5, 0, voice_pitch * 1.25)
func make_crawler() -> void:
	if not crawler and state != State.DEAD and can_crawl(): _become_crawler()
## zombie_a has a keyframed Crawl clip; zombie_b (simple rig) crawls procedurally: prone body, arms dragging.
func can_crawl() -> bool:
	if ZombieTypes.is_beast(ztype): return false
	if HumanModel.is_human(variant): return skel != null   # v10.30: procedural crawl on the human rig
	return anims.has("Crawl") or (skel != null and skel.find_bone("Body") >= 0)
var proc_crawl := false
const CRAWL_PITCH := 1.38   ## prone: model pitched forward (rad)
const CRAWL_LIFT := 0.16    ## chest height off the floor (m)
const CRAWL_BACK := 0.85    ## shift so the torso, not the feet, sits on the collider

func _become_crawler(silent := false) -> void:
	crawler = true; runner = false
	if not silent: speed *= 0.5
	(shape.shape as CapsuleShape3D).height = 0.9; shape.position.y = 0.45
	if anims.has("Crawl"):
		if silent:
			for b in ["LowerLeg.L", "LowerLeg.R"]: _pop_bone(b)
		else:
			_pop_bone("LowerLeg.L" if randf() < 0.5 else "LowerLeg.R")
	else:
		proc_crawl = true
		# legless: both legs torn off at the hip (zombie_b "Leg", human rig "UpperLeg")
		for b in (["UpperLeg.L", "UpperLeg.R"] if HumanModel.is_human(variant) else ["Leg.L", "Leg.R"]): _pop_bone(b)
		if zpose: zpose.crawl = true
		if not silent: _crawl_pose(1.0)
	if game and not silent:
		game.fx.gibs(global_position + Vector3.UP * 0.4, 4, self)
		game.fx.blood_burst(global_position + Vector3.UP * 0.4, Vector3.UP, false)
		game.sfx.play_at("gore", global_position, -6, randf_range(0.9, 1.1))

## Limb/head pop: collapse the bone (and its children) to nothing so the mesh tears off there.
var arm_lost := false
## Dismemberment: the lower arm pops off at the elbow with a blood spray (the zombie keeps coming).
func _lose_arm() -> void:
	if skel == null: return
	var b := "LowerArm.L" if randf() < 0.5 else "LowerArm.R"
	if skel.find_bone(b) < 0: b = "Arm.L_end" if randf() < 0.5 else "Arm.R_end"
	if skel.find_bone(b) < 0: return
	arm_lost = true; _pop_bone(b)
	if game and game.fx:
		var at := global_position + Vector3.UP * 1.2
		game.fx.gibs(at, 3, self); game.fx.blood_burst(at, Vector3.UP * 0.4 + global_basis.x * (1.0 if b.ends_with("L") else -1.0), false)
		game.sfx.play_at("gore", at, -6, randf_range(0.9, 1.1))

## Lay the procedural crawler prone (k = blend 0..1 toward the pose).
func _crawl_pose(k: float) -> void:
	model.rotation.x = lerpf(model.rotation.x, CRAWL_PITCH, k)
	model.position.y = lerpf(model.position.y, CRAWL_LIFT, k)
	model.position.z = lerpf(model.position.z, CRAWL_BACK * model_height() / HEIGHT, k)

func _pop_bone(bone: String) -> void:
	if skel == null: return
	var i := skel.find_bone(bone)
	if i < 0: return
	skel.set_bone_pose_scale(i, Vector3.ONE * 0.001)
	set_meta("popped_" + bone.replace(".", "_"), i)

func _exit_tree() -> void:
	if ragdoll: live_ragdolls = maxi(0, live_ragdolls - 1); ragdoll = null

## v10.48: the swing's sound: a voice for the undead, a crackle of static for a wisp.
func _attack_sfx() -> String:
	return "alt_shock_v7" if ztype == "wisp" else UndeadEntry.attack_sound(randi())

func head_y() -> float:
	return ZombieTypes.head_height(ztype, model.scale.y if model else 1.0)   # v10.8 courser fix

func die(player, headshot: bool, force := Vector3.ZERO, dmg := 0) -> void:
	if not puppet and game and game.get("net") != null and game.net.is_host(): game.net.on_zombie_died(self, player, headshot, force, dmg)
	if zpose: zpose.active = false
	for e in eyes:
		if is_instance_valid(e): e.visible = false
	state = State.DEAD; t = 4.0
	collision_layer = 0
	slam_t = -1.0; winded_t = 0.0; exposed = false
	if slam_ring: slam_ring.queue_free(); slam_ring = null
	if weak_light: weak_light.queue_free(); weak_light = null
	if slow_t > 0.0 and game and game.fx:   # frozen kill shatters into ice
		game.fx.sparks(global_position + Vector3.UP, Vector3.UP, AltAmmo.COLORS[AltAmmo.FREEZE], 18, 0.6, 5.0)
		game.sfx.play_at("shatter_v7", global_position + Vector3.UP, -2)
	velocity = Vector3.ZERO
	if ztype == "wisp":   # v10.48: it bursts into sparks and is gone; no body, no blood
		_wisp_burst()
		queue_free()
		if game: game.on_zombie_killed(self, player, headshot, knifed)
		return
	if game and game.fx: game.fx.kill_burst(global_position + Vector3.UP * (head_y() if headshot else 1.1), headshot)   # v10.7
	if ztype == "bloater":
		_burst()
		queue_free()
		if game: game.on_zombie_killed(self, player, headshot, knifed)
		return
	var gibbed := explosive_hit and (not ZombieTypes.is_heavy(ztype))
	if gibbed and game:
		# explosive kill: limbs and head come off, a big burst of gore, the rest goes limp
		for b in ["Head", "LowerArm.L", "LowerArm.R", "LowerLeg.L", "LowerLeg.R", "Arm.L", "Leg.R"]:
			if randf() < 0.55: _pop_bone(b)
		game.fx.gibs(global_position + Vector3.UP, 16, self, force * 1.5)
		game.fx.blood_burst(global_position + Vector3.UP, force.normalized(), true)
		game.sfx.play_at("gib_burst", global_position + Vector3.UP, 0, randf_range(0.9, 1.1))
	if _start_ragdoll(force):
		t = 5.0
	elif anims.has("Death"):
		cur_anim = ""; _play("Death", 0.05, randf_range(1.1, 1.5))
	# fake ragdoll: the body is flung along the hit and topples that way while the death anim plays
	var f := force; f.y = 0
	death_fling = f.limit_length(7.0) * 0.55 + f.normalized() * 0.6
	death_tilt = Vector3(clampf(f.length() * 0.12, 0.15, 0.9), 0, randf_range(-0.35, 0.35))
	if game:
		var gore := headshot or dmg >= max_hp * 2 or force.length() > 4.0
		game.fx.blood_pool(global_position)
		if headshot and (dmg >= max_hp * 0.5 or randf() < 0.6):
			head_popped = true; _pop_bone("Head")
			game.fx.blood_burst(global_position + Vector3.UP * HEAD_Y, force.normalized())
		if gore: game.fx.gibs(global_position + Vector3.UP * (1.5 if headshot else 1.0), 6 if headshot else 9, self, force)
		game.on_zombie_killed(self, player, headshot, knifed)
		if eye_light: eye_light.queue_free()
		if ZombieTypes.is_heavy(ztype): game.sfx.play_at("brute_roar", global_position + Vector3.UP * 2, 2, 0.8)

## v10.48 Static Wisp death: a flash of sparks and a crackle where its core was.
func _wisp_burst() -> void:
	if game == null: return
	var at := global_position + Vector3.UP * ZombieTypes.WISP_CORE_Y
	if game.fx:
		game.fx.sparks(at, Vector3.UP, WispModel.GLOW, 26, 0.5, 6.0, 0.04)
		game.fx.sparks(at, Vector3.DOWN, WispModel.CORE, 12, 0.3, 3.0, 0.03)
	if game.sfx: game.sfx.play_at("emp_burst_v13", at, -6, randf_range(1.3, 1.6))

## Bloater pop: toxic burst that hurts the player nearby and leaves a lingering gas cloud.
func _burst() -> void:
	if game == null: return
	var at := global_position + Vector3.UP * 0.9
	game.fx.blood_burst(at, Vector3.UP, true)
	game.fx.gibs(at, 10, self, Vector3.UP * 3)
	game.sfx.play_at("bloater_pop", at, 3)
	game.sfx.play_at("gas_hiss", at, -2)
	if game.has_method("gas_cloud"): game.gas_cloud(at)
	for q in (game.players if "players" in game and not game.players.is_empty() else [game.player]):
		if q == null or not is_instance_valid(q) or q.spectating: continue
		var dmg := ZombieTypes.burst_damage(q.global_position.distance_to(at))
		if dmg > 0: q.take_damage(dmg, at); q.add_trauma(0.5)
	for z in game.zombies:
		if z != self and is_instance_valid(z) and z.state != State.DEAD and z.global_position.distance_to(at) < ZombieTypes.BLOATER_RADIUS:
			z.take_damage(60, false, null, "body", (z.global_position - at).normalized() * 5)

## Real physics ragdoll (PhysicalBone3D capsules on the main bones). Capped for mobile; returns false
## when over budget or the rig has no usable bones, so the caller falls back to the animated death.
const RAG_BONES := ["Hips", "Torso", "Head", "UpperArm.L", "LowerArm.L", "UpperArm.R", "LowerArm.R",
	"UpperLeg.L", "LowerLeg.L", "UpperLeg.R", "LowerLeg.R", "Body", "Arm.L", "Arm.R", "Leg.L", "Leg.R"]
func _start_ragdoll(force: Vector3) -> bool:
	var cap_n: int = game.settings.data().get("ragdolls", MAX_RAGDOLLS) if game and game.settings else MAX_RAGDOLLS
	if skel == null or live_ragdolls >= cap_n: return false
	if ap: ap.stop()
	var sim := PhysicalBoneSimulator3D.new(); skel.add_child(sim)
	var gs := skel.global_transform.basis.get_scale().x
	var made := 0
	for bn in RAG_BONES:
		var i := skel.find_bone(bn)
		if i < 0 or skel.get_bone_pose_scale(i).x < 0.01: continue
		# bone length = distance to its first child (or a default)
		var len := 0.25 / gs
		var kids := skel.get_bone_children(i)
		if not kids.is_empty(): len = maxf(skel.get_bone_rest(kids[0]).origin.length(), 0.08 / gs)
		var pb := PhysicalBone3D.new(); pb.bone_name = bn; pb.name = "PB_" + bn
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE if bn != "Hips" and bn != "Body" else PhysicalBone3D.JOINT_TYPE_NONE
		pb.collision_layer = 16; pb.collision_mask = 1
		pb.mass = 3.0 if bn in ["Hips", "Torso", "Body"] else 1.2
		pb.linear_damp = 0.4; pb.angular_damp = 2.0; pb.friction = 0.9
		pb.body_offset = Transform3D(Basis(), Vector3(0, -len / 2, 0))
		var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new()
		var r := (0.16 if bn in ["Hips", "Torso", "Body", "Head"] else 0.07) / gs
		cap.radius = r; cap.height = maxf(len, r * 2.1); cs.shape = cap
		pb.add_child(cs); sim.add_child(pb); made += 1
	if made < 4: sim.queue_free(); return false
	ragdoll = sim; live_ragdolls += 1
	sim.physical_bones_start_simulation()
	var imp := force.limit_length(9.0); imp.y = maxf(imp.y, 1.0)
	for pb in sim.get_children():
		if pb is PhysicalBone3D: (pb as PhysicalBone3D).apply_central_impulse(imp * (0.6 if explosive_hit else 0.35))
	return true

## Forge alternate-ammo status effects (AltAmmo).
var burn_t := 0.0
var burn_dps := 0.0
var burn_acc := 0.0
var burn_by = null
var slow_t := 0.0
var status_fx_t := 0.0

func apply_status(kind: String, hit_dmg: int, by) -> void:
	match kind:
		AltAmmo.FIRE: burn_t = AltAmmo.BURN_TIME; burn_dps = AltAmmo.burn_dps(hit_dmg); burn_by = by
		AltAmmo.SHOCK: stagger_t = maxf(stagger_t, AltAmmo.STUN_TIME * (0.4 if ZombieTypes.is_heavy(ztype) else 1.0))
		AltAmmo.FREEZE: slow_t = AltAmmo.SLOW_TIME

## v7.13 Pulse Charge EMP: frozen for stun seconds (no swings), slowed until slow seconds.
var emp_t := 0.0
func emp_stun(stun: float, slow: float) -> void:
	var k := 0.5 if ZombieTypes.is_heavy(ztype) else 1.0
	stagger_t = maxf(stagger_t, stun * k); slow_t = maxf(slow_t, slow); emp_t = maxf(emp_t, slow)

func status_kind() -> String:
	if burn_t > 0.0: return AltAmmo.FIRE
	if slow_t > 0.0: return AltAmmo.FREEZE
	return ""

func _tick_status(dt: float) -> void:
	slow_t = maxf(0.0, slow_t - dt)
	if emp_t > 0.0:
		emp_t -= dt
		if game and game.fx and fmod(emp_t, 0.25) < dt: game.fx.sparks(global_position + Vector3(randf_range(-0.3, 0.3), randf_range(0.6, 1.7), randf_range(-0.3, 0.3)), Vector3.UP, Color(0.4, 0.65, 1.0), 4, 0.15, 3.0)
	if burn_t > 0.0:
		burn_t -= dt; burn_acc += burn_dps * dt
		if burn_acc >= 1.0:
			var d := int(burn_acc); burn_acc -= d
			take_damage(d, false, burn_by)
	var k := status_kind()
	if k == "" or game == null or game.fx == null: return
	status_fx_t -= dt
	if status_fx_t <= 0.0:
		status_fx_t = 0.12
		game.fx.sparks(global_position + Vector3.UP * randf_range(0.6, 1.6), Vector3.UP, AltAmmo.COLORS[k], 4, 0.25, 2.0)

func push(v: Vector3) -> void:
	knock += v

func _physics_process(dt: float) -> void:
	if flash_t > 0.0:
		flash_t -= dt
		var on := flash_t > 0.0
		model.scale = type_scale * (1.03 if on else 1.0)   # v10 fix: the hit flash used to reset every type to scale 1
	attack_anim_t -= dt
	if puppet and state != State.DEAD:
		_puppet_tick(dt); return
	if state != State.DEAD: _tick_status(dt)
	match state:
		State.DEAD:
			t -= dt
			if ragdoll:
				# v10.37: the fallen body lies, then sinks into the floor before it is removed
				if t < DEATH_SINK_TIME: global_position.y -= dt * 0.45
				if t <= 0.0: queue_free()
				return
			if death_fling.length() > 0.05:
				global_position += death_fling * dt
				death_fling = death_fling.move_toward(Vector3.ZERO, dt * 9.0)
			# topple in the direction of the fling (relative to our own facing)
			model.rotation.x = lerpf(model.rotation.x, -death_tilt.x * 0.6, dt * 6)
			model.rotation.z = lerpf(model.rotation.z, death_tilt.z, dt * 6)
			if t < DEATH_SINK_TIME: model.position.y -= dt * 0.6   # v10.37: lies for most of the 4 s, then sinks
			if t <= 0.0: queue_free()
			return
		State.RISE:
			if _rise_visual(dt):
				model.rotation.x = 0
				model.position.y = 0; state = State.TO_WINDOW; agent.target_position = window.outside_point
				if zpose: zpose.reach_target = 0.35; zpose.lift = 0.0
		State.TO_WINDOW:
			if _flat_dist(window.outside_point) < 0.7:
				state = State.TEAR; t = 1.0; watch.reset()
			else:
				_nav_move(window.outside_point, dt)
				_unstick(dt, window.outside_point)
		State.TEAR:
			_face(window.center()); velocity = Vector3.ZERO
			if window.bar.is_broken():
				# v10.6.1 entry gate: one at a time per window, and on pack rounds only while the room is not full
				gate_wait += dt
				if WindowClimb.can_start(WaveSequence.is_special(game.round), game.inside_count(), window.climbing_count(), window.gate_cd, gate_wait):
					window.begin_climb(self); gate_wait = 0.0
					state = State.VAULT; t = 0.0; vault_from = global_position
					_play("Run" if anims.has("Run") else "Walk", 0.1)
				else:
					_play("Punch", 0.2, 0.5)
					if zpose: zpose.reach_target = 1.0
					_window_swipe(dt)
			else:
				_play("Punch", 0.2, 0.8)
				if zpose: zpose.reach_target = UndeadEntry.tear_reach(window.bar.planks(), window.bar.max_planks)   # v10.5 arms through the gap
				# reach through the gap and swipe anyone standing at the window
				swipe_cd -= dt
				var pl = _nearest_player(window.inside_point)
				if pl and swipe_cd <= 0.0 and window.bar.planks() < window.bar.max_planks and not pl.is_downed \
						and _flat_dist(pl.global_position) < SWIPE_REACH + 0.6 and pl.global_position.distance_to(window.inside_point) < SWIPE_REACH:
					swipe_cd = 1.3
					pl.take_damage(SWIPE_DAMAGE * dmg_mult, global_position)
					game.sfx.play_at(_attack_sfx(), window.center(), -2, voice_pitch)
				t -= dt
				if t <= 0.0:
					t = randf_range(0.9, 1.4)
					if ap and anims.has("Punch"): ap.seek(0.0)
					window.rip_plank()
					window.bar.damage(window.bar.plank_hp); window.refresh()
					game.sfx.play_at("plank_rip", window.center(), -4, randf_range(0.9, 1.1))
					game.sfx.play_at("plank_crack_v105", window.center(), -3, randf_range(0.9, 1.1))
					game.sfx.play_at("plank_pull_v6", window.center(), -3, randf_range(0.9, 1.1))
					game.fx.splinters(window.center())
		State.VAULT:
			# v10.6 classic climb: grab the sill, haul up onto it, crouch there, tip over and drop inside
			var t0 := t
			t += dt / WindowClimb.duration(gait != Gait.Tier.WALK)
			var k := clampf(t, 0, 1)
			if t0 <= 0.0: climb_phase = ""
			var ph := WindowClimb.phase(k)
			if ph != climb_phase:
				climb_phase = ph; _climb_cue(ph)
			var ps := WindowClimb.pose(k)
			var ins: Vector3 = window.inside_point
			var sill := Vector3(window.global_position.x, (vault_from.y + ins.y) * 0.5, window.global_position.z)
			var h: float = ps.h
			var p := vault_from.lerp(sill, h) if h <= 1.0 else sill.lerp(ins, h - 1.0)
			p.y += float(ps.y)
			global_position = p
			model.rotation.x = lean + float(ps.pitch)
			if zpose: zpose.reach_target = ps.reach; zpose.lift = ps.lift
			if t >= 1.0:
				model.rotation.x = lean; global_position = ins
				_climb_cue("land")
				state = State.CHASE; repath = 0.0; watch.reset()
		State.CHASE:
			var pl = _chase_target(dt)
			if pl == null: return
			_ramp(dt)
			var d := _flat_dist(pl.global_position)
			if zpose: zpose.reach_target = 1.0 if (d < 7.0 and attack_anim_t <= 0.0 and not crawler and not runner) else (0.55 if not crawler and not runner else (0.4 if d < 7.0 and runner else 0.0))
			var dy: float = absf(pl.global_position.y - global_position.y)
			lunge_cd -= dt
			slam_cd -= dt
			if winded_t > 0.0:
				# winded after a slam: rooted, bent over, armour down
				winded_t -= dt; velocity = Vector3.ZERO
				if winded_t <= 0.0: _slam_recover()
			elif slam_t > 0.0:
				# telegraph: it only tracks the player for the first half, so stepping out of the ring works
				slam_t -= dt; velocity = Vector3.ZERO
				if slam_t > ZombieTypes.SLAM_WINDUP * 0.5: _face(pl.global_position)
				_slam_ring_update()
				if slam_t <= 0.0: _slam_land(pl)
			elif ZombieTypes.is_heavy(ztype) and slam_cd <= 0.0 and windup_t <= 0.0 and stagger_t <= 0.0 and d < ZombieTypes.SLAM_TRIGGER and dy < 1.6 \
					and not pl.is_downed and game.melee_clear(global_position, pl.global_position):
				_slam_start()
			elif windup_t > 0.0:
				# committed swing: keep facing, land it if still in reach
				windup_t -= dt; _face(pl.global_position); velocity = Vector3.ZERO
				if windup_t <= 0.0:
					windup_t = -1.0
					if d < (1.25 if crawler else 1.75) and dy < 1.6 and not pl.is_downed and game.melee_clear(global_position, pl.global_position):
						pl.take_damage((CRAWLER_DAMAGE if crawler else SWIPE_DAMAGE) * dmg_mult, global_position)
						if ZombieTypes.is_heavy(ztype): pl.add_trauma(0.5)
						game.sfx.play_at(_attack_sfx(), global_position + Vector3.UP, -2, voice_pitch)
					else:
						game.sfx.play_at("swipe_miss", global_position + Vector3.UP, -8, randf_range(0.9, 1.1))
			elif lunge_t > 0.0:
				# lunge: a short burst straight at the player, ending in a swing
				lunge_t -= dt
				var dir: Vector3 = pl.global_position - global_position; dir.y = 0; dir = dir.normalized()
				velocity.x = dir.x * LUNGE_SPEED; velocity.z = dir.z * LUNGE_SPEED; velocity.y = -0.5
				move_and_slide(); _face(pl.global_position)
				if lunge_t <= 0.0 or d < 1.2: lunge_t = 0.0; _start_swing()
			elif d < (1.0 if crawler else 1.35) and dy < 1.6 and not pl.is_downed:
				velocity = Vector3.ZERO; _face(pl.global_position)
				attack_cd -= dt
				if attack_cd <= 0.0 and stagger_t <= 0.0:
					attack_cd = 0.95
					_start_swing()
			elif ztype == "bloater" and d < ZombieTypes.BLOATER_TRIGGER and dy < 1.6:
				die(null, false, Vector3.ZERO, 0)
			elif not crawler and not ZombieTypes.is_heavy(ztype) and ztype != "bloater" and stagger_t <= 0.0 and lunge_cd <= 0.0 and d < LUNGE_RANGE and d > 1.5 and dy < 1.0 and not pl.is_downed:
				lunge_cd = randf_range(2.2, 3.5); lunge_t = 0.28
				cur_anim = ""; _play("Run_Attack" if anims.has("Run_Attack") else "Run", 0.05, 1.6)
				game.sfx.play_at("screech", global_position + Vector3.UP * 1.5, -5, voice_pitch * randf_range(0.95, 1.05))
			else:
				attack_cd = minf(attack_cd, 0.4)
				repath -= dt
				if repath <= 0.0:
					repath = 0.3; agent.target_position = pl.global_position
				_nav_move(pl.global_position, dt, false)
				_unstick(dt, pl.global_position)
	_after_tick(dt)

## The per-frame look and sound that follow the state above (shared with the co-op puppet).
func _after_tick(dt: float) -> void:
	stagger_t -= dt
	_tells(dt)
	if proc_crawl and state != State.DEAD and state != State.RISE: _crawl_pose(clampf(dt * 8.0, 0.0, 1.0))
	else: model.rotation.x = lerpf(model.rotation.x, lean if state == State.CHASE else 0.0, dt * 8.0) if state != State.RISE else model.rotation.x
	react_yaw = lerpf(react_yaw, 0.0, dt * 7.0); react_roll = lerpf(react_roll, 0.0, dt * 7.0)
	model.rotation.y = PI + react_yaw; model.rotation.z = react_roll
	groan_cd -= dt
	if groan_cd <= 0.0:
		groan_cd = randf_range(3.5, 9) if not runner else randf_range(2.5, 6)
		var low := crawler   # v10.32: crawlers rasp from the floor, not from head height
		game.sfx.play_at(UndeadEntry.idle_sound(ztype, crawler, voice, randi()), global_position + Vector3.UP * (0.4 if low else 1.5), -4, voice_pitch * randf_range(0.96, 1.04))

## v10.7 rise: the claw-out (or the drop from the yard wall) as it looks; true once it is up.
func _rise_visual(dt: float) -> bool:
	t -= dt
	if drop_in:
		drop_v -= 18.0 * dt
		model.position.y = maxf(0.0, model.position.y + drop_v * dt)
		if model.position.y <= 0.0 and drop_v < -1.0:
			drop_v = 0.0
			if ztype != "wisp":   # a wisp floats down; nothing hits the ground
				game.fx.dirt_burst(global_position)
				game.sfx.play_at("land_thud", global_position, -6, randf_range(0.8, 1.0))
			_play("Idle", 0.1)
	else:
		# v7.10: staged claw-out — lurches up in jolts, kicking dirt each heave
		var k := clampf(1.0 - t / RISE_TIME, 0.0, 1.0)
		model.position.y = rise_offset(k)
		if zpose: zpose.reach_target = UndeadEntry.rise_reach(k); zpose.lift = UndeadEntry.rise_lift(k)
		model.rotation.x = sin(t * 9.0) * 0.18 * (1.0 - k) - 0.25 * (1.0 - k)
		rise_kick -= dt
		if rise_kick <= 0.0 and k < 0.9 and game and game.fx:
			rise_kick = 0.32; game.fx.dirt_burst(global_position + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)))
	return t <= 0.0

## v10.34 co-op M2 puppet (joining phone): drawn where the host's snapshots say, a little behind the newest
## one, with the clip the host's state calls for. Health and every decision stay on the host.
func _puppet_tick(dt: float) -> void:
	var sm := interp.sample(game.net.clock.render_time()) if game and game.net else {}
	if not sm.is_empty():
		var before := global_position
		global_position = sm.pos; rotation.y = sm.yaw
		velocity = (global_position - before) / maxf(dt, 0.0001)
	if (net_flags & NetCodec.Z_CRAWLER) != 0 and not crawler and can_crawl(): _become_crawler()
	if net_state != State.RISE and state == State.RISE:
		model.rotation.x = 0.0; model.position.y = 0.0
		if zpose: zpose.reach_target = 0.35; zpose.lift = 0.0
	state = net_state
	match state:
		State.RISE:
			_rise_visual(dt)
		State.TEAR:
			_play("Punch", 0.2, 0.8)
			if zpose: zpose.reach_target = 1.0
		State.VAULT:
			_play("Run" if anims.has("Run") else "Walk", 0.1)
		_:
			var atk := (net_flags & NetCodec.Z_ATTACK) != 0
			if atk and not _net_attack_prev:
				cur_anim = ""; _play("Punch", 0.06, 1.7); attack_anim_t = 0.5
			elif attack_anim_t <= 0.0:
				_locomotion()
			_net_attack_prev = atk
	_after_tick(dt)

## Each special has an audible + visible tell so players can read it before it is on top of them.
func _tells(dt: float) -> void:
	if ztype == "walker" or state == State.DEAD or game == null or game.player == null: return
	tell_cd -= dt
	var d: float = global_position.distance_to(game.player.global_position)
	if ztype == "bloater":
		var k := 1.0 + 0.18 * sin(Time.get_ticks_msec() * (0.012 if d < 5.0 else 0.004))
		for p in pustules: (p as Node3D).scale = (p as Node3D).get_meta("base_scale", Vector3.ONE) * k
	if tell_cd > 0.0: return
	match ztype:
		"sprinter":
			tell_cd = randf_range(1.6, 2.6)
			if d < 18.0: game.sfx.play_at("sprinter_call", global_position + Vector3.UP * 1.4, -3, randf_range(0.95, 1.1))
		"brute", "warden":
			tell_cd = 0.75
			game.sfx.play_at("brute_step", global_position, -2, randf_range(0.9, 1.0))
			if randf() < 0.35: game.sfx.play_at("brute_rattle", global_position + Vector3.UP, -6)
			if d < 9.0: game.player.add_trauma(clampf(0.25 - d * 0.025, 0.0, 0.2))
		"bloater":
			tell_cd = 1.6 if d < 7.0 else 3.5
			game.sfx.play_at("bloater_gurgle", global_position + Vector3.UP, -4 if d < 7.0 else -10, randf_range(0.9, 1.05))

func _start_swing() -> void:
	stuck_in_row = 0; since_swing = 0.0
	var heavy := ZombieTypes.is_heavy(ztype)
	windup_t = ZombieTypes.HEAVY_SWING_WINDUP if heavy else WINDUP
	cur_anim = ""; _play("Punch", 0.06, 0.9 if heavy else 1.7); attack_anim_t = 0.8 if heavy else 0.5

# ---------------------------------------------------------------- v10 elite ground slam
func _slam_start() -> void:
	slam_t = ZombieTypes.SLAM_WINDUP; slam_cd = ZombieTypes.SLAM_COOLDOWN; lean = -0.45
	cur_anim = ""; _play("Idle", 0.1)
	if slam_ring == null:
		slam_ring = MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.9; tm.outer_radius = 1.0; tm.rings = 32; tm.ring_segments = 4
		slam_ring.mesh = tm
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1.0, 0.12, 0.05, 0.85); m.no_depth_test = false; slam_ring.material_override = m
		slam_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slam_ring.top_level = true; add_child(slam_ring)
	slam_ring.visible = true; slam_ring.global_position = global_position + Vector3.UP * 0.06
	slam_ring.global_rotation = Vector3.ZERO; _slam_ring_update()
	if game:
		game.sfx.play_at("brute_roar", global_position + Vector3.UP * 2, 4, 1.25)
		game.on_elite_slam_start(self)

func _slam_ring_update() -> void:
	if slam_ring == null: return
	var k := clampf(1.0 - slam_t / ZombieTypes.SLAM_WINDUP, 0.0, 1.0)
	# the ring is drawn at the full danger radius from the first frame and fills inward, so the
	# safe distance is readable immediately; it flashes faster as the hit approaches
	var s := ZombieTypes.SLAM_RADIUS
	slam_ring.scale = Vector3(s, 1.0 + k * 3.0, s)
	var m := slam_ring.material_override as StandardMaterial3D
	m.albedo_color.a = 0.45 + 0.5 * absf(sin(k * k * 22.0))

func _slam_land(pl) -> void:
	slam_t = -1.0; winded_t = ZombieTypes.SLAM_WINDED; exposed = true; lean = 0.55
	if slam_ring: slam_ring.visible = false
	if game == null: return
	var d := _flat_dist(pl.global_position)
	var hit: bool = d < ZombieTypes.SLAM_RADIUS and absf(pl.global_position.y - global_position.y) < 1.6 and not pl.is_downed \
		and game.melee_clear(global_position, pl.global_position)
	if hit: pl.take_damage(ZombieTypes.SLAM_DAMAGE * (1.0 if ztype == "brute" else 1.3), global_position)
	pl.add_trauma(clampf(0.9 - d * 0.08, 0.15, 0.8))
	game.sfx.play_at("land_thud", global_position, 6, 0.55); game.sfx.play_at("rumble", global_position, 0, 1.3)
	if game.fx:
		game.fx.shockwave(global_position, ZombieTypes.SLAM_RADIUS)   # v10.1
		for i in 10:
			var a := TAU * i / 10.0
			game.fx.dirt_burst(global_position + Vector3(cos(a), 0, sin(a)) * ZombieTypes.SLAM_RADIUS * 0.8)
	if weak_light: weak_light.light_energy = 3.0; weak_light.omni_range = 4.5
	game.on_elite_slam_land(self, hit)

func _slam_recover() -> void:
	winded_t = 0.0; exposed = false; lean = 0.0
	if weak_light: weak_light.light_energy = 1.1; weak_light.omni_range = 2.6

## Re-path when blocked: no progress toward the goal -> sidestep, then re-enter from the window nearest
## the closest player (out of sight if possible). Runs in TO_WINDOW and CHASE.
var watch := ProgressWatch.new()
## v10.42: the walking-counts-as-progress rule below let a chaser pace back and forth at the foot of the stairs
## for ten minutes without ever getting nearer (a CI round stalled on it). This slower watch has no such
## exemption: farther than CHASE_FAR and no metre and a half nearer in CHASE_GIVE_UP seconds, it re-enters
## from a window. Inside CHASE_FAR it stays quiet, so the back of a crowd queuing for you is left alone.
const CHASE_GIVE_UP := 20.0
const CHASE_FAR := 5.0
var chase_watch := ProgressWatch.make(1.5, 1e9, CHASE_GIVE_UP)
## v10.42: re-entries since this zombie last swung at someone. From the second one it comes back through a
## different window, so a spot it cannot get past does not catch it again and again (a CI stall: 30 re-entries
## through the same west window, stopped at the same stair corner each time).
var stuck_in_row := 0
const STACKED_GIVE_UP := 8.0
var stacked_t := 0.0
## v10.46: the last zombies of a round that chase for LAST_GIVE_UP s without one swing re-enter from a window.
## A CI round sat for ten minutes on one walker pacing at the foot of the stairs 4.8 m from its target: inside
## CHASE_FAR, walking all the time, so neither watch above ever fired. Only with LAST_FEW or fewer left, so a
## crowd queuing behind the front row is never touched.
const LAST_GIVE_UP := 25.0
const LAST_FEW := 3
var since_swing := 0.0
func _unstick(dt: float, goal: Vector3) -> void:
	if game and game.has_method("in_dome") and game.in_dome(goal):   # v10.46: waiting at a Haven Dome is not being stuck
		watch.reset(); chase_watch.reset(); last_pos = global_position; return
	# chasing a player who is moving around isn't "stuck" just because distance doesn't shrink:
	# measure progress toward the goal, but count actual movement as progress too.
	var moved := global_position.distance_to(last_pos)
	last_pos = global_position
	var d := _flat_dist(goal)
	if state == State.CHASE and moved > speed * dt * 0.6 and watch.since < ProgressWatch.SIDESTEP: watch.since = maxf(0.0, watch.since - dt)
	var verdict := watch.update(d, dt)
	# v10.46: right above or below its target (on the stairs over someone standing under them) it can neither
	# reach nor give up, because it is already "close": after STACKED_GIVE_UP s like that it re-enters too
	var dy := absf(goal.y - global_position.y)
	if state == State.CHASE and d < 1.2 and dy > 0.5 and dy < 2.8:
		stacked_t += dt
		if stacked_t > STACKED_GIVE_UP: verdict = "respawn"; stacked_t = 0.0
	else:
		stacked_t = 0.0
	if state == State.CHASE and d > 2.0 and game and game.get("zombies") != null and game.zombies.size() <= LAST_FEW:
		since_swing += dt
		if since_swing > LAST_GIVE_UP: verdict = "respawn"
	else:
		since_swing = 0.0
	if state == State.CHASE:
		var other_floor := absf(goal.y - global_position.y) > 1.6   # e.g. on the upper floor right above you
		if d < CHASE_FAR and not other_floor: chase_watch.reset()
		elif chase_watch.update(d + (8.0 if other_floor else 0.0), dt) == "respawn":
			verdict = "respawn"
	else:
		chase_watch.reset()
	match verdict:
		"sidestep":
			agent.target_position = global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
			repath = 1.0
		"respawn":
			if game.has_method("on_zombie_stuck"): game.on_zombie_stuck(self)
			stuck_in_row += 1
			window = game.respawn_window_for(self)
			global_position = window.spawn_point + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
			velocity = Vector3.ZERO; knock = Vector3.ZERO
			state = State.TO_WINDOW; agent.target_position = window.outside_point
			watch.reset(); chase_watch.reset(); since_swing = 0.0

func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()

func _face(p: Vector3) -> void:
	var dir := p - global_position; dir.y = 0
	if dir.length() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 0.2)

func _nav_move(target: Vector3, dt: float, set_target := true) -> void:
	if attack_anim_t <= 0.0: _locomotion()
	if set_target and agent.target_position.distance_to(target) > 0.5:
		agent.target_position = target
	var next := agent.get_next_path_position()
	var dir := next - global_position; dir.y = 0
	if dir.length() < 0.05:
		dir = target - global_position; dir.y = 0
	dir = dir.normalized()
	var sep := Vector3.ZERO
	for z in game.zombies:
		if z == self or not is_instance_valid(z): continue
		var off: Vector3 = global_position - z.global_position; off.y = 0
		var l := off.length()
		if l < 0.7 and l > 0.001: sep += off / l * (0.7 - l)
	var slow := 0.15 if stagger_t > 0.0 else (0.35 if attack_anim_t > 0.0 else 1.0)
	if slow_t > 0.0: slow *= AltAmmo.SLOW_MULT
	var v := (dir + sep * 1.5).normalized() * speed * slow + knock
	knock = knock.move_toward(Vector3.ZERO, dt * 12)
	velocity.x = v.x; velocity.z = v.z
	velocity.y = velocity.y - 18.0 * dt if not is_on_floor() else -0.5
	var before := global_position
	move_and_slide()
	_face(global_position + dir)
	_trail(before.distance_to(global_position))
	step_cd -= dt * speed
	if step_cd <= 0.0 and ztype != "wisp":
		step_cd = 0.55 if not crawler else 0.8
		if game.player and global_position.distance_to(game.player.global_position) < 14.0:
			game.sfx.play_at("drag" if crawler else "step%d" % (randi() % 3 + 1), global_position, -12, randf_range(0.8, 1.0))
