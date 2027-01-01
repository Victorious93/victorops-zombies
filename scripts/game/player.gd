class_name Player
extends CharacterBody3D
## First-person survivor: hitscan guns with a full viewmodel, ADS red-dot, sway/bob, recoil,
## camera shake, shell ejection, knife, grenades, touch aim assist, sprint, reload, use, ability.

const GRAVITY := 18.0
const WALK := 4.2
const MOUSE_SENS := 0.0022
const TOUCH_SENS := 0.006

var spin := 0.0   ## v7.12 spin-up state (0..1) for the Hive Reaper
var game
var touch  # TouchControls or null
var char_id := Characters.DEFAULT
var cdef: Dictionary
var economy := Economy.new()
var backpack := Backpack.new()   ## v7.13 gadgets
var armor := ArmorState.new()
var equipment := Equipment.new()
var loadout: Loadout
var perks := {}
var max_health := 100.0
var health := 100.0
var low_trigger := LowHealthTrigger.new()
var ability_cd := 0.0
var fire_cd := 0.0
var knife_cd := 0.0
var since_hit := 99.0
var is_downed := false
var ads := false
var sprinting := false
var yaw := 0.0
var pitch := 0.0
var recoil := 0.0
var trauma := 0.0
var shake_scale := 1.0   ## Settings > Camera shake (0 = off)
var shake_t := 0.0
var head: Node3D
var cam: Camera3D
var vm: Viewmodel
var fps_arms: FpsArms
var vm_overlay: ViewmodelOverlay
var gun: Node3D:  # kept for Game.hitscan (muzzle lookup)
	get: return vm.gun if vm else null
var prev_fire := false
var prev_use := false
var use_repeat := 0.0
const USE_REPEAT := 0.45   ## seconds between hold-to-use ticks (one board per tick)
var step_t := 0.0
var reload_beats := {}
var last_shot_id := ""
var sens := 1.0
var invert_y := false   ## Settings > Invert vertical look
var aim_assist := true
## Feel: stamina sprint, slide, per-gun recoil pattern, ADS ramp, knife lunge, last stand.
const STAMINA_MAX := 4.0       ## seconds of sprint
const STAMINA_REGEN := 1.2     ## seconds of rest before it refills
const SLIDE_TIME := 0.55
const SLIDE_SPEED := 8.5
const LUNGE_RANGE := 3.2
## v10.41 (owner: health should "gradually increase back up to normal" once you get away): it used to refill
## at 60 per second, in under two seconds, so it looked like a jump. Now it climbs back over several seconds.
const REGEN_DELAY := 3.5
const REGEN_RATE := 14.0
const SWAP_TIME := 0.35        ## seconds before the newly drawn gun can fire
const PUMP_DELAY := 0.3        ## pump-action: rack this long after the shot
## Seconds after taking a hit during which further hits are ignored, so a stacked pack cannot delete
## the health bar in a single frame (each zombie still has its own wind-up and cooldown).
const HIT_GRACE := 0.4
const PAD_DEADZONE := 0.22
const PAD_LOOK := 3.4          ## rad/s at full right-stick deflection (scaled by look sensitivity)
var stamina := STAMINA_MAX
var stamina_rest := 0.0
var slide_t := 0.0
var slide_dir := Vector3.ZERO
var ads01 := 0.0
var pattern_i := 0
var pattern_reset := 0.0
var lunge_t := 0.0
var lunge_vel := Vector3.ZERO
var last_stand := LastStand.new()
var stand_loadout: Loadout = null
var saved_loadout: Loadout = null
var crouch_key_prev := false
var crouched := false   ## v7 touch/keyboard crouch toggle: lower eye, slower, tighter spread
const JUMP_V := 4.6
## v4 feel
var auto_fire := false
var gyro_mode := "off"
var look_curve := 1.3
var since_shot := 9.0
var fov_kick := 0.0
var snap_rem := Vector2.ZERO  ## touch ADS snap still to apply
var touch_ads_prev := false
var land_bob := 0.0
var fall_speed := 0.0
var heartbeat_t := 0.0
var flashlight: SpotLight3D
## Bot/sim driver: when set, {mv: Vector2, fire, ads, use, sprint: bool} replaces device input.
var bot_input = null
## v11.0 co-op (M1, no network): a teammate is a second Player that is not `local`: it never takes the camera,
## device input, the HUD or the screen shake, and its sounds play where it stands.
var local := true
var spectating := false   ## bled out in co-op: out until the next round starts
var revive_t := 0.0       ## seconds a teammate has held USE on this downed player
var use_held := false     ## USE held this frame (a teammate revive reads it)
var body: MeshInstance3D  ## what the others see of a teammate (a simple original figure for M1)
## v10.34 co-op M2 (Wi-Fi): a player on another phone. The host's copy follows that phone's moves and keeps
## its health, downs and points; a joining phone's copy of anyone else follows the host's snapshots.
var net_driven := false
var net_id := 0
var net_interp := NetInterp.new()
var net_clock := NetInterp.Clock.new()   ## host only: that phone's clock, from its moves
var net_pitch := 0.0
var net_flags := 0
var net_aegis := Backpack.Aegis.new()   ## v10.38 host: the shield a player on another phone raised
var times := {"down": 0, "revived": 0, "bled_out": 0}   ## v10.35 sim report: what happened to this player

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 8
	cdef = Characters.by_id(char_id)
	max_health = cdef.max_health; health = max_health
	loadout = Loadout.new(Weapons.make(Weapons.STARTER))
	loadout.give(Weapons.make(cdef.start_weapon))
	loadout.current = 0
	if game and game.settings:
		sens = game.settings.sensitivity; aim_assist = game.settings.aim_assist
	var cs := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.35; cap.height = 1.8
	cs.shape = cap; cs.position.y = 0.9; add_child(cs)
	head = Node3D.new(); head.position.y = 1.62; add_child(head)
	cam = Camera3D.new(); cam.fov = 75; cam.near = 0.03; cam.far = 240; head.add_child(cam)
	cam.current = local
	vm = Viewmodel.new(); vm.setup(cdef.get("color", Color(0.4, 0.4, 0.45))); cam.add_child(vm)
	# gun-mounted flashlight: rides the viewmodel so the beam sways, kicks and dips on reload
	flashlight = SpotLight3D.new(); flashlight.light_energy = 1.5; flashlight.spot_range = 22; flashlight.spot_angle = 31
	flashlight.spot_attenuation = 1.9; flashlight.light_specular = 0.25  # softer, wider pool: no blown-out disk on walls
	flashlight.light_color = Color(1.0, 0.93, 0.8)
	flashlight.position = Vector3(0.0, 0.02, -0.25); vm.add_child(flashlight)
	flashlight.shadow_enabled = game != null and game.flashlight_shadows()
	cam.add_child(vm.knife); cam.add_child(vm.grenade_hand); cam.add_child(vm.bottle)
	fps_arms = FpsArms.new(); cam.add_child(fps_arms); vm.fps_arms = fps_arms
	vm.set_weapon(weapon())
	if not local:
		vm.visible = false; flashlight.visible = false; fps_arms.visible = false
		body = MeshInstance3D.new(); var cm := CapsuleMesh.new(); cm.radius = 0.32; cm.height = 1.75; body.mesh = cm
		var bm := StandardMaterial3D.new(); bm.albedo_color = cdef.get("color", Color(0.4, 0.4, 0.45)); bm.emission_enabled = true
		bm.emission = HordeLook.EYE_CYAN * 0.25; body.material_override = bm; body.position.y = 0.9; add_child(body)
	if game and local and DisplayServer.get_name() != "headless":
		ViewmodelOverlay.to_layer(fps_arms); ViewmodelOverlay.to_layer(vm.knife); ViewmodelOverlay.to_layer(vm.grenade_hand); ViewmodelOverlay.to_layer(vm.bottle)
		vm_overlay = ViewmodelOverlay.new(); add_child(vm_overlay); vm_overlay.setup(cam, game.env)
		vm.overlay = true; ViewmodelOverlay.to_layer(vm)

func weapon() -> WeaponDef: return loadout.weapon()
func ammo() -> Ammo: return loadout.ammo()

func _look(d: Vector2, base: float) -> void:
	var k := base * sens * lerpf(1.0, GunFeel.ads_sens(weapon().id, weapon().is_upgraded()), ads01)
	yaw -= d.x * k
	var dy := -d.y if invert_y else d.y
	pitch = clampf(pitch - dy * k, -1.45, 1.45)
	vm.add_sway(Vector2(d.x, -dy) * k)

func _unhandled_input(e: InputEvent) -> void:
	if not local: return
	if touch and touch.visible: return
	if game.paused:
		if e is InputEventKey and e.pressed and e.physical_keycode == KEY_ESCAPE: game.toggle_pause()
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(e.relative, MOUSE_SENS)
	elif e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not game.over and not game.paused:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			swap()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE: game.toggle_pause()
			KEY_R: reload()
			KEY_Q: use_ability()
			KEY_V: melee()
			KEY_G: throw_grenade()
			KEY_F: game.use_gadget(self)
			KEY_Z: backpack.selected = (backpack.selected + 1) % Backpack.SLOTS
			KEY_1, KEY_2, KEY_X: swap()

## Weapon switch: blocked mid knife/grenade/drink; abandons the reload of the gun being put away.
func swap() -> void:
	if loadout.slots.size() < 2 or vm.knife_t > 0.0 or vm.throw_t > 0.0 or vm.drinking(): return
	loadout.cycle(); fire_cd = SWAP_TIME; reload_beats = {}; spin = 0.0
	_sfx("bolt", -10)

func reload() -> void:
	if is_downed and ammo().is_empty(): return
	if ammo().reload(): _start_reload_sfx()

func _start_reload_sfx() -> void:
	reload_beats = {out = false, ins = false, bolt = false, shell = ammo().by_shell(), rounds = ammo().rounds}
	_sfx("mag_release", -8)
	if weapon().id == Weapons.ALIEN: _sfx("reload_reaper_v12", -3)
	_sfx("mag_out", -6)
	_sfx("mag_out_v6", -3, randf_range(0.95, 1.05))
	reload_beats.out = true

func reload01() -> float:
	var a := ammo()
	if not a.reloading(): return -1.0
	if a.locked: return -1.0
	return clampf(1.0 - a.reload_left / maxf(a.reload_step(), 0.01), 0.0, 1.0)

func _key(k: Key) -> bool: return Input.is_physical_key_pressed(k)

## v11.0: the local player hears its own sounds in the head; a teammate's come from where it stands.
func _sfx(sound: String, db := 0.0, pitch := 1.0) -> void:
	if local: game.sfx.play(sound, db, pitch)
	else: game.sfx.play_at(sound, global_position + Vector3.UP * 1.2, db, pitch)

func add_trauma(a: float) -> void:
	if not local: return
	trauma = clampf(trauma + a, 0.0, 1.0)

## Gamepad (first connected pad): left stick move, right stick look, RT fire, LT aim, A jump, B crouch,
## X use/buy (hold to repair), RB reload, Y switch weapon, LB grenade, R3 knife, L3 sprint,
## D-pad up ability, D-pad right gadget, Start pause. Returns {} when no pad is connected.
var _pad_prev := {}
var _pad_sprint := false
static func pad_axis(v: float, dead := PAD_DEADZONE) -> float:
	return 0.0 if absf(v) < dead else signf(v) * (absf(v) - dead) / (1.0 - dead)
func _pad_edge(dev: int, b: JoyButton) -> bool:
	var now := Input.is_joy_button_pressed(dev, b); var was: bool = _pad_prev.get(b, false)
	_pad_prev[b] = now
	return now and not was
func _read_pad(dt: float) -> Dictionary:
	var pads := Input.get_connected_joypads()
	if pads.is_empty(): return {}
	var dev: int = pads[0]
	if _pad_edge(dev, JOY_BUTTON_START): game.toggle_pause()
	if game.paused or game.over: return {}
	var mv := Vector2(pad_axis(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)), pad_axis(Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)))
	var lk := Vector2(pad_axis(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X)), pad_axis(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y)))
	if lk != Vector2.ZERO: _look(lk * lk.length() * dt, PAD_LOOK)
	if _pad_edge(dev, JOY_BUTTON_LEFT_STICK): _pad_sprint = not _pad_sprint
	if mv.y > -0.3: _pad_sprint = false
	if _pad_edge(dev, JOY_BUTTON_RIGHT_SHOULDER): reload()
	if _pad_edge(dev, JOY_BUTTON_Y): swap()
	if _pad_edge(dev, JOY_BUTTON_LEFT_SHOULDER): throw_grenade()
	if _pad_edge(dev, JOY_BUTTON_RIGHT_STICK): melee()
	if _pad_edge(dev, JOY_BUTTON_DPAD_UP): use_ability()
	if _pad_edge(dev, JOY_BUTTON_DPAD_RIGHT): game.use_gadget(self)
	return {mv = mv, fire = Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > 0.4, ads = Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT) > 0.4,
		use = Input.is_joy_button_pressed(dev, JOY_BUTTON_X), sprint = _pad_sprint,
		jump = Input.is_joy_button_pressed(dev, JOY_BUTTON_A), crouch = Input.is_joy_button_pressed(dev, JOY_BUTTON_B)}

func _physics_process(dt: float) -> void:
	if net_driven:
		if not game.over: _net_tick(dt)
		return
	if game.paused and touch and touch.visible and touch.take("pause"): game.toggle_pause()
	if game.paused or game.over: _read_pad(dt)   # Start still toggles the pause menu
	if game.over or game.paused: return
	if spectating:
		_spectate(dt); return
	if is_downed: _downed_tick(dt)
	since_hit += dt
	var mv := Vector2.ZERO
	if _key(KEY_W): mv.y -= 1
	if _key(KEY_S): mv.y += 1
	if _key(KEY_A): mv.x -= 1
	if _key(KEY_D): mv.x += 1
	var fire := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var want_ads := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var use := _key(KEY_E) or _key(KEY_F)
	var sprint_key := _key(KEY_SHIFT)
	var crouch := _key(KEY_C) or _key(KEY_CTRL)
	var jump := _key(KEY_SPACE)
	var on_touch: bool = touch != null and touch.visible
	var pad := _read_pad(dt)
	if not pad.is_empty() and bot_input == null:
		mv += pad.mv; fire = fire or pad.fire; want_ads = want_ads or pad.ads; use = use or pad.use
		sprint_key = sprint_key or pad.sprint; jump = jump or pad.jump; crouch = crouch or pad.crouch
	if bot_input != null:
		mv = bot_input.mv; fire = bot_input.fire; want_ads = bot_input.ads; use = bot_input.use; sprint_key = bot_input.sprint
	use_held = use
	if not local:   # a teammate takes no keyboard (jump and crouch are read straight from the keys above)
		crouch = false; jump = false
	elif on_touch:
		mv += touch.move
		var targets := _assist_targets()
		var fwd := -cam.global_basis.z
		var slow := AimAssist.slowdown(cam.global_position, fwd, targets) if aim_assist else 1.0
		_look(AimAssist.look_curve(touch.consume_look(), look_curve) * slow, TOUCH_SENS)
		if gyro_mode == "always" or (gyro_mode == "ads" and ads):
			var g := Input.get_gyroscope()  # rad/s, device axes (landscape)
			yaw += g.y * dt * sens * 0.9; pitch = clampf(pitch + g.x * dt * sens * 0.9, -1.45, 1.45)
		fire = fire or touch.fire
		if auto_fire and not fire and AimAssist.on_target(cam.global_position, fwd, targets):
			fire = true
		want_ads = want_ads or touch.ads
		if touch.ads and not touch_ads_prev and aim_assist:
			snap_rem = AimAssist.ads_snap(cam.global_position, fwd, targets)
		touch_ads_prev = touch.ads
		use = use or touch.use
		sprint_key = sprint_key or touch.sprint or touch.stick_sprint
		if touch.take("reload"): reload()
		if touch.take("swap"): swap()
		if touch.take("skill"): use_ability()
		if touch.take("knife"): melee()
		if touch.take("grenade"): throw_grenade()
		if touch.take("gadget"): game.use_gadget(self)
		if touch.take("jump"): jump = true
		if touch.take("crouch"):
			crouch = true
			if not sprinting: crouched = not crouched
		if touch.take("pause"): game.toggle_pause(); return
	mv = mv.limit_length(1.0)
	if is_downed:
		sprint_key = false; crouch = false; jump = false; crouched = false
	ads = want_ads and not sprinting
	ads01 = move_toward(ads01, 1.0 if ads else 0.0, dt / maxf(weapon().ads_time, 0.05))
	var stam_max := stamina_max()
	sprinting = sprint_key and mv.y < -0.3 and not ads and stamina > 0.0
	if sprinting:
		stamina = maxf(0.0, stamina - dt); stamina_rest = STAMINA_REGEN
	else:
		stamina_rest -= dt
		if stamina_rest <= 0.0: stamina = minf(stam_max, stamina + dt * 1.5)
	# slide: crouch while sprinting
	if crouch and not crouch_key_prev and sprinting and slide_t <= 0.0 and is_on_floor():
		slide_t = SLIDE_TIME; slide_dir = (transform.basis * Vector3(mv.x, 0, mv.y)).normalized()
		_sfx("slide", -6, randf_range(0.95, 1.05)); add_trauma(0.1)
	elif crouch and not crouch_key_prev and not sprinting and not on_touch:
		crouched = not crouched
	crouch_key_prev = crouch
	var spd: float = WALK * cdef.speed_mult * (Perks.SPEED_MULT if perks.get("fleetfoot", false) else 1.0)
	if is_downed: spd *= 0.25
	if crouched:
		spd *= 0.55
		if sprinting: crouched = false
	if sprinting: spd *= Perks.SPRINT_MULT if perks.get("fleetfoot", false) else 1.5
	spd *= weapon().move_mult()
	spd *= lerpf(1.0, 0.6, ads01)
	spd *= game.paks.speed_mult()
	var dir := (transform.basis * Vector3(mv.x, 0, mv.y)) * spd
	if slide_t > 0.0:
		slide_t -= dt
		dir = slide_dir * SLIDE_SPEED * clampf(slide_t / SLIDE_TIME + 0.3, 0.0, 1.0) + dir * 0.3
	if lunge_t > 0.0:
		lunge_t -= dt; dir = lunge_vel
	velocity.x = dir.x; velocity.z = dir.z
	var was_air := not is_on_floor()
	velocity.y = -0.5 if is_on_floor() else velocity.y - GRAVITY * dt
	if jump and is_on_floor() and not is_downed and slide_t <= 0.0:
		velocity.y = JUMP_V; crouched = false
	if was_air: fall_speed = maxf(fall_speed, -velocity.y)
	move_and_slide()
	if was_air and is_on_floor():
		# landing: camera dips and springs back, harder the further you fell
		if fall_speed > 2.0:
			land_bob = clampf(fall_speed * 0.025, 0.04, 0.22); add_trauma(clampf(fall_speed * 0.02, 0.0, 0.25))
			_sfx("step1", -8, 0.7)
		fall_speed = 0.0
	# footsteps
	if is_on_floor() and mv.length() > 0.2:
		step_t -= dt * spd / WALK
		if step_t <= 0.0:
			step_t = 0.42
			_sfx("step%d" % (randi() % 3 + 1), -16 if not sprinting else -12, randf_range(1.1, 1.3))
	# aim assist (touch, or when enabled): slow pull toward the nearest zombie in a small cone
	# magnetism: full pull while aiming/firing, a gentle one while just looking around
	if aim_assist and on_touch:
		var targets := _assist_targets()
		var fwd := -cam.global_basis.z
		var i := AimAssist.pick(cam.global_position, fwd, targets)
		if i >= 0:
			var n := AimAssist.nudge(cam.global_position, fwd, targets[i], dt) * (1.0 if (ads or fire) else 0.4)
			yaw += n.x; pitch = clampf(pitch + n.y, -1.45, 1.45)
	if snap_rem.length() > 0.0005:
		var sd := snap_rem * clampf(dt / AimAssist.SNAP_TIME, 0, 1)
		yaw += sd.x; pitch = clampf(pitch + sd.y, -1.45, 1.45); snap_rem -= sd
	# look + recoil recovery + shake
	recoil = lerpf(recoil, 0.0, clampf(dt * GunFeel.recovery_rate(weapon().weight), 0, 1))
	trauma = move_toward(trauma, 0.0, dt * 1.6)
	shake_t += dt * 30.0
	var sh := trauma * trauma * shake_scale
	rotation.y = yaw
	head.rotation.x = clampf(pitch + recoil, -1.5, 1.5) + sin(shake_t * 1.3) * sh * 0.05
	head.rotation.z = sin(shake_t * 0.9 + 1.7) * sh * 0.06
	var base_fov := 86.0 if sprinting or slide_t > 0.0 else 75.0
	fov_kick = move_toward(fov_kick, 0.0, dt * 30.0)
	cam.fov = lerpf(cam.fov, lerpf(base_fov, GunFeel.ads_fov(weapon().id, weapon().is_upgraded()), ads01) + fov_kick * lerpf(1.0, 0.3, ads01), clampf(dt * 12.0, 0, 1))
	var head_y := 0.55 if is_downed else (1.0 if slide_t > 0.0 else (1.15 if crouched else 1.62))
	land_bob = move_toward(land_bob, 0.0, dt * 0.9)
	head.position.y = lerpf(head.position.y, head_y - land_bob, clampf(dt * 10.0, 0, 1))
	since_shot += dt
	if since_shot > 0.25: spin = maxf(0.0, spin - dt * 1.2)
	if vm: vm.heat = spin
	_heartbeat(dt)
	pattern_reset -= dt
	if pattern_reset <= 0.0: pattern_i = 0
	# weapon
	loadout.update(dt)
	fire_cd -= dt
	knife_cd -= dt
	ability_cd -= dt
	vm.set_weapon(weapon())
	var r01 := reload01()
	if r01 >= 0.0 and ammo().by_shell():
		# pump-action: one shell per beat; the pump is racked when the tube is full (or the reload is cut short)
		if not reload_beats.get("out", false): _start_reload_sfx()
		if ammo().rounds != int(reload_beats.get("rounds", -1)):
			reload_beats.rounds = ammo().rounds
			_sfx("mag_in", -5, randf_range(1.25, 1.4)); vm.kick += 0.18
	elif r01 >= 0.0:
		if not reload_beats.get("out", false): _start_reload_sfx()
		# layered reload: release click -> mag out -> handling -> mag seat -> rack
		if r01 > 0.08 and not reload_beats.get("cloth", false): reload_beats.cloth = true; _sfx("reload_cloth", -12, randf_range(0.9, 1.1))
		if r01 > 0.55 and not reload_beats.ins: reload_beats.ins = true; _sfx("mag_in", -4); _sfx("mag_in_v6", -1); vm.kick += 0.25
		if r01 > 0.85 and not reload_beats.bolt:
			reload_beats.bolt = true; _sfx("rack", -4, 1.15 - weapon().weight * 0.15); _sfx("bolt_v6", -2, 1.1 - weapon().weight * 0.12); vm.kick += 0.35; add_trauma(0.04)
	else:
		if reload_beats.get("shell", false): _pump()
		reload_beats = {}
		# dry gun in hand with rounds in reserve: start the reload without waiting for a trigger pull
		if ammo().rounds == 0 and ammo().reserve > 0 and not ammo().reloading() and fire_cd <= 0.0 and not vm.drinking(): reload()
	if fire and not sprinting and vm.knife_t <= 0.0 and vm.throw_t <= 0.0 and not vm.drinking():
		if weapon().automatic or not prev_fire:
			try_fire(mv.length() > 0.1)
	prev_fire = fire
	# use / hold-to-repair
	use_repeat -= dt
	if use:
		game.player_use(self, not prev_use, use_repeat <= 0.0)
		if use_repeat <= 0.0: use_repeat = USE_REPEAT
	else:
		use_repeat = 0.0
	prev_use = use
	if since_hit > REGEN_DELAY and health < max_health and not is_downed:
		health = minf(max_health, health + REGEN_RATE * dt)
	vm.tick(dt, ads, mv.length(), sprinting, r01)

## Racks the pump: after each shot and when a shell reload ends.
func _pump() -> void:
	_sfx("rack", -3, 0.92); _sfx("bolt_v6", -5, 0.85); vm.kick += 0.4; add_trauma(0.03)

func try_fire(moving: bool) -> void:
	var a := ammo()
	if fire_cd > 0.0: return
	if a.can_interrupt():   # pump-action: fire what is already in the tube
		a.cancel_reload(); reload_beats = {}
	if not a.can_fire():
		if not a.reloading(): reload()
		else: return
		_sfx("deny", -18, 2.0)
		return
	var w := weapon()
	fire_cd = w.fire_interval * cdef.fire_interval_mult * game.paks.fire_mult()
	if w.spin_up > 0.0:   # v7.12 Hive Reaper: barrels spin up while the trigger is held
		fire_cd *= w.spin_mult(spin)
		spin = minf(1.0, spin + fire_cd / w.spin_up)
	var spread := deg_to_rad(w.spread_deg) * lerpf(1.0, 0.3 * (Perks.MARKSMAN_ADS_SPREAD if perks.get("marksman", false) else 1.0), ads01) * (1.4 if moving else 1.0) * (1.6 if slide_t > 0.0 else 1.0)
	var origin := cam.global_position
	var fwd := -cam.global_basis.z
	var heard := {}  # one set of impacts across pellets and penetrations
	for i in w.pellets:
		var d := fwd.rotated(cam.global_basis.x, randf_range(-spread, spread)).rotated(cam.global_basis.y, randf_range(-spread, spread))
		game.hitscan(self, origin, d.normalized(), w, heard)
	if not game.paks.infinite_ammo() and a.fire():
		if local: game.bark(Barks.RELOAD)
		_start_reload_sfx()
	elif a.by_shell() and a.rounds > 0:
		get_tree().create_timer(PUMP_DELAY, true, true).timeout.connect(func(): if is_instance_valid(self) and weapon() == w: _pump())
	# learnable per-gun recoil pattern (resets after a short pause in fire), plus a little noise
	var kick: Vector2 = w.recoil_pattern[pattern_i % w.recoil_pattern.size()]
	pattern_i += 1; pattern_reset = w.fire_interval * 2.5 + 0.15
	# weight + first-shot punch: the first round after a pause hits harder; heavy guns shove more
	var first := w.first_shot_mult(since_shot)
	since_shot = 0.0
	var k := lerpf(1.0, 0.6, ads01) * w.kick_mult()
	recoil += deg_to_rad(w.recoil * kick.x) * k * first + GunFeel.camera_kick(w.recoil, w.weight, ads) * first * 0.5
	yaw -= deg_to_rad(w.recoil * kick.y * 0.35 + randf_range(-0.05, 0.05) * w.recoil) * k
	vm.fire((0.5 + w.recoil * 0.15) * w.kick_mult() * first)
	add_trauma((0.06 + w.recoil * 0.025 * (0.5 if ads else 1.0)) * w.kick_mult() * first)
	fov_kick = minf(fov_kick + (0.8 + w.weight * 1.2) * first, 5.0)
	if (first > 1.2 or w.weight >= 1.2) and w.id != Weapons.ALIEN: _sfx("shot_punch", -11.0 + minf(w.weight, 1.5) * 2.0, randf_range(0.9, 1.05) / sqrt(w.weight))
	var model: String = vm.model_name
	if w.id == Weapons.ALIEN: _sfx("shot_reaper_v12", -6.0, randf_range(0.92, 1.08) * lerpf(0.85, 1.05, spin))
	else:
		last_shot_id = ShotSounds.avoid_repeat(model, ShotSounds.pick(model, randi()), last_shot_id)
		var pitch := ShotSounds.pitch_scale(model) * randf_range(0.98, 1.02)
		_sfx(last_shot_id, -9.0 if w.automatic else -5.0, pitch * (0.88 if w.tier > 0 else 1.0))
	if w.tier > 0: _sfx("shot_energy", -16, 1.6)
	if w.id == Weapons.QUEST_WONDER: _sfx("gloam_fire_v7", -2, randf_range(0.95, 1.05))
	if model != "raygun" and model != "launcher":
		var b := cam.global_basis
		game.fx.shell(vm.gun.global_position + b.x * 0.03 + b.y * 0.03, b.x, b.y, model == "shotgun")

func melee() -> void:
	if knife_cd > 0.0 or game.over: return
	knife_cd = Equipment.KNIFE_COOLDOWN
	vm.knife_t = 1.0
	_sfx("knife_swing", -4, randf_range(0.9, 1.1))
	# lunge: snap toward a zombie in front within LUNGE_RANGE before the stab lands
	var tgt = game.knife_target(self, LUNGE_RANGE)
	if tgt and not is_downed:
		var off: Vector3 = tgt.global_position - global_position; off.y = 0
		if off.length() > Equipment.KNIFE_RANGE_M * 0.7:
			lunge_t = 0.12; lunge_vel = off.normalized() * (off.length() - 0.8) / 0.12
			get_tree().create_timer(0.12, true, true).timeout.connect(func(): game.melee(self))
			return
	game.melee(self)

func throw_grenade() -> void:
	if vm.throw_t > 0.0 or game.over: return
	if not equipment.throw_one():
		if local: game.hud.info("No grenades")
		return
	vm.throw_t = 1.0
	var dir := (-cam.global_basis.z + Vector3.UP * 0.25).normalized()
	game.throw_grenade(self, cam.global_position + dir * 0.5, dir * 14.0 + velocity * 0.5)

func use_ability() -> void:
	if ability_cd > 0.0 or game.over: return
	game.use_ability(self)

func _assist_targets() -> Array:
	var targets: Array = []
	for z in game.zombies:
		if is_instance_valid(z) and z.state != Zombie.State.DEAD:
			targets.append(z.global_position + Vector3.UP * (0.5 if z.crawler else 1.25))
	return targets

## Low health: heartbeat speeds up as health drops (HUD drains colour in step).
func _heartbeat(dt: float) -> void:
	var frac := health / maxf(max_health, 1.0)
	if is_downed or frac > 0.45: heartbeat_t = 0.0; return
	heartbeat_t -= dt
	if heartbeat_t <= 0.0:
		heartbeat_t = lerpf(0.55, 1.1, frac / 0.45)
		_sfx("heartbeat", lerpf(-2.0, -12.0, frac / 0.45))

func take_damage(d: float, from := Vector3.INF) -> void:
	if is_downed or game.over: return
	if game.has_method("net_client") and game.net_client(): return   # v10.34: the host owns everyone's health
	if game.god_mode: d = 0.0
	if d > 0.0 and since_hit < HIT_GRACE: return
	d = game.aegis_filter(d, self)
	if d <= 0.0: return
	var had := armor.value
	health -= armor.absorb(d)
	if had > 0.0:   # v7.12 armor hit / break sounds
		if armor.value <= 0.0:
			_sfx("armor_break_v12", -2)
			if local: game.hud.info("Armor broken")
		else: _sfx("armor_hit_v12", -6, randf_range(0.9, 1.1))
	since_hit = 0.0
	add_trauma(0.35)
	if local: game.hud.damage_flash(_dir_angle(from), from)
	_sfx("hurt", -3)
	if local and low_trigger.check(health, max_health): game.bark(Barks.DANGER)
	if health <= 0.0:
		health = 0.0
		go_down()

## Last stand: drop to the floor with a sidearm; Lazarus Fizz gets you back up, otherwise bleed out.
func go_down() -> void:
	is_downed = true; slide_t = 0.0; ads = false; times.down += 1
	var has_laz: bool = perks.get("lazarus", false)
	last_stand.start(has_laz, Coop.bleed_out(game.standing_teammates(self)))
	saved_loadout = loadout
	var i := loadout.has("sidearm")
	var pistol: WeaponDef = loadout.slots[i].weapon if i >= 0 else Weapons.make("sidearm")
	stand_loadout = Loadout.new(pistol); loadout = stand_loadout
	apply_reload_perk()
	game.on_player_downed(self)

func _downed_tick(dt: float) -> void:
	if game.has_method("net_client") and game.net_client():   # the host decides revive and bleed-out
		last_stand.update(dt); return
	match last_stand.update(dt):
		"revive": revive()
		"dead": game.on_player_bled_out(self)

func revive() -> void:
	is_downed = false
	loadout = saved_loadout
	var keep_buys = perks.get("_lazarus_buys", 0)
	perks = {"_lazarus_buys": keep_buys}  # self-revive costs every perk
	set_max_health_from_perks(); apply_reload_perk()
	health = max_health; since_hit = 99.0
	game.on_player_revived(self)

## v11.0 co-op: a teammate held USE on you for Coop.REVIVE_TIME. You keep your perks and guns.
func revive_by_teammate() -> void:
	is_downed = false; last_stand.active = false; revive_t = 0.0; times.revived += 1
	if saved_loadout: loadout = saved_loadout
	apply_reload_perk()
	health = max_health; since_hit = 99.0
	game.on_player_revived(self)

## v11.0 co-op: bled out. Out of play (no body, no collision) until the next round, then back with a pistol.
func start_spectating() -> void:
	spectating = true; is_downed = false; last_stand.active = false; revive_t = 0.0; times.bled_out += 1
	visible = false; collision_layer = 0
	perks = {}; set_max_health_from_perks(); apply_reload_perk()
	saved_loadout = null; loadout = Loadout.new(Weapons.make(Weapons.STARTER))

func respawn(at: Vector3) -> void:
	spectating = false; visible = true; collision_layer = 4
	if net_driven: net_interp = NetInterp.new()   # v10.34: start over from the respawn spot
	global_position = at; velocity = Vector3.ZERO
	health = max_health; since_hit = 99.0
	if vm: vm.set_weapon(weapon())

## A local spectator watches through a standing teammate's eyes.
func _spectate(_dt: float) -> void:
	if not local: return
	var t: Player = game.spectate_target(self)
	if t == null: return
	cam.global_transform = t.cam.global_transform

## v10.34 co-op M2: a player driven over Wi-Fi. Drawn a little behind the newest sample; on the host it
## also ticks the last stand, regenerates and reads USE (for revives) from that phone's moves.
func _net_tick(dt: float) -> void:
	var host: bool = game.net_host()
	var rt: float = net_clock.render_time() if host else game.net.clock.render_time()
	if host: net_clock.advance(dt)
	var sm := net_interp.sample(rt)
	if not sm.is_empty():
		global_position = sm.pos; yaw = sm.yaw; rotation.y = yaw
	pitch = lerpf(pitch, net_pitch, clampf(dt * 12.0, 0.0, 1.0)); head.rotation.x = pitch
	crouched = (net_flags & NetCodec.P_CROUCHED) != 0
	if body:
		body.rotation.x = lerpf(body.rotation.x, -1.3 if is_downed else 0.0, clampf(dt * 8.0, 0.0, 1.0))
		body.position.y = lerpf(body.position.y, 0.35 if is_downed else (0.7 if crouched else 0.9), clampf(dt * 8.0, 0.0, 1.0))
	if not host:
		is_downed = (net_flags & NetCodec.P_DOWNED) != 0
		var out := (net_flags & NetCodec.P_SPECTATING) != 0
		if out != spectating: spectating = out; visible = not out
		return
	use_held = (net_flags & NetCodec.P_USE) != 0 and not spectating
	if spectating: return
	since_hit += dt
	if is_downed: _downed_tick(dt)
	if since_hit > REGEN_DELAY and health < max_health and not is_downed:
		health = minf(max_health, health + REGEN_RATE * dt)

## Screen-space angle (radians, 0 = ahead, +right) of a world position, or NAN.
func _dir_angle(from: Vector3) -> float:
	if from == Vector3.INF: return NAN
	var off := to_local(from); off.y = 0
	if off.length() < 0.01: return NAN
	return atan2(off.x, -off.z)

func set_max_health_from_perks() -> void:
	max_health = cdef.max_health * (Perks.HEALTH_MULT if perks.get("ironhide", false) else 1.0)
	health = max_health

## Applies the perks that change the guns: Quickhand's reload speed and (v10.47) Holster Brew's third slot.
## Called whenever the perks or the loadout change, so losing Holster Brew drops the extra gun not in hand.
func apply_reload_perk() -> void:
	var n := Perks.HOLSTER_SLOTS if perks.get("holster", false) else Loadout.MAX_SLOTS
	if loadout != stand_loadout or stand_loadout == null:
		var gone: Array = loadout.set_max_slots(n)
		if not gone.is_empty() and game and game.player == self and game.hud:
			game.hud.info("Holster Brew is gone: you dropped the %s" % (gone[0] as WeaponDef).display_name(), 4.0)
	if saved_loadout and saved_loadout != loadout: saved_loadout.set_max_slots(n)
	for s in loadout.slots: s.reload_mult = Perks.RELOAD_MULT if perks.get("quickhand", false) else 1.0

## Seconds of sprint available (Fleetfoot Phial: 60% more).
func stamina_max() -> float:
	return STAMINA_MAX * (Perks.STAMINA_MULT if perks.get("fleetfoot", false) else 1.0)
