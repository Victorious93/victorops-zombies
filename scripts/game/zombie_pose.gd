class_name ZombiePose
extends SkeletonModifier3D
## Procedural zombie layer on top of the keyframed clips: hunched spine, a jerky head twitch, an
## asymmetric limp/lurch that sways the torso with the gait, and an "arms-out" reach while chasing.
## Every zombie gets its own random gait parameters so a horde never moves in lockstep.

var hunch := 0.35          ## radians of forward bend spread over abdomen/torso/neck
var reach := 0.0           ## 0..1, arms raised toward the target (driven by the zombie while chasing)
var reach_target := 0.0
var lift := 0.0           ## v10.5 0..1 extra overhead raise (claw up out of the ground)
var lurch := 0.12          ## torso roll amplitude
var gait_hz := 1.6
var twitch_rate := 0.6     ## twitches per second (Poisson)
var _t := randf() * 10.0
var _tw := Quaternion.IDENTITY
var _tw_goal := Quaternion.IDENTITY
var _tw_cd := 0.0
var _limp_side := 1.0 if randf() < 0.5 else -1.0
var bones := {}
var head_twitch := 1.0     ## 0..1 scale on the head twitch (hatted zombies keep their heads steadier)
var crawl := false         ## procedural crawl (rigs without a Crawl clip): arms haul the prone body forward
var arms_baked := false    ## v10.28: the rig's own zombie clips already hold the arms out (human bodies): no reach layer
var head_scale := 1.0      ## v10.21: < 1 shrinks the oversized cartoon head toward adult proportions (UndeadLook.head_scale)
const HEAD_LIFT := 0.55    ## v10.29 radians the sharp look tilts the bowed cartoon head back up
## v10.30 human crawl claw (bone-local axis of the renamed UE-style upper arm, tuned from renders)
var CRAWL_ARM_AXIS := Vector3.RIGHT
var CRAWL_ARM_BASE := 0.0
var CRAWL_ARM_SWING := 0.45
var head_lift := true      ## v10.29: false for the human bodies, whose clips already hold the head up

func configure(type: String) -> void:
	match type:
		"sprinter": hunch = 0.7; lurch = UndeadLook.sprinter_lurch(); gait_hz = 2.35; twitch_rate = 1.35
		"courser": hunch = 0.85; lurch = 0.2; gait_hz = 3.2; twitch_rate = 0.8
		"brute", "warden": hunch = 0.2; lurch = 0.06; gait_hz = 1.2; twitch_rate = 0.3
		"bloater": hunch = 0.15; lurch = 0.18; gait_hz = 1.1; twitch_rate = 0.4
		_: hunch = UndeadLook.walker_hunch(randf()); lurch = randf_range(0.10, 0.22); gait_hz = randf_range(1.2, 1.8)

func _bone(n: String) -> int:
	if not bones.has(n): bones[n] = get_skeleton().find_bone(n) if get_skeleton() else -1
	return bones[n]

func _add(n: String, axis: Vector3, ang: float) -> void:
	var b := _bone(n)
	if b < 0 or absf(ang) < 0.0001: return
	var sk := get_skeleton()
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion(axis, ang))

func _process_modification_with_delta(dt: float) -> void:
	var sk := get_skeleton()
	if sk == null: return
	_t += dt
	reach = move_toward(reach, reach_target, dt * 2.5)
	# hunch: forward bend (bone-local +X pitches the Quaternius spine forward)
	_add("Abdomen", Vector3.RIGHT, hunch * 0.35); _add("Torso", Vector3.RIGHT, hunch * 0.45); _add("Neck", Vector3.RIGHT, -hunch * 0.3)
	if not crawl: _add("Body", Vector3.RIGHT, hunch * 0.6)   # simple rig (zombie_b)
	# lurch: torso rolls toward the bad leg on every other step
	var ph := sin(_t * gait_hz * TAU * 0.5)
	_add("Torso", Vector3.FORWARD, lurch * (ph * 0.6 + 0.4 * _limp_side)); _add("Body", Vector3.FORWARD, lurch * ph)
	# head twitch: hold a pose, then snap to a new random tilt
	_tw_cd -= dt
	if _tw_cd <= 0.0:
		_tw_cd = -log(maxf(randf(), 0.01)) / twitch_rate
		_tw_goal = Quaternion.from_euler(Vector3(randf_range(-0.35, 0.25), randf_range(-0.5, 0.5), randf_range(-0.6, 0.6)))
	_tw = _tw.slerp(Quaternion.IDENTITY.slerp(_tw_goal, head_twitch), clampf(dt * 22.0, 0, 1))
	var hb := _bone("Head")
	if hb >= 0: sk.set_bone_pose_rotation(hb, sk.get_bone_pose_rotation(hb) * _tw)
	# v10.28: lift the bowed head so the face (eyes, brow, jaw) turns toward the player and reads at distance.
	if hb >= 0 and head_lift and not crawl and HordeLook.enabled and HordeLook.sharp: _add("Head", Vector3.RIGHT, -HEAD_LIFT)
	if hb >= 0 and head_scale != 1.0: sk.set_bone_pose_scale(hb, sk.get_bone_pose_scale(hb) * head_scale)
	if crawl:
		# prone: head lifts to look ahead; arms reach overhead and claw back in alternation
		_add("Head", Vector3.RIGHT, -0.9)
		var cph := _t * gait_hz * TAU * 0.5
		_add("Arm.L", Vector3.RIGHT, -(2.3 + 0.55 * sin(cph))); _add("Arm.R", Vector3.RIGHT, -(2.3 - 0.55 * sin(cph)))
		_add("Body", Vector3.FORWARD, 0.12 * sin(cph))
		if arms_baked:   # v10.30 human rig: the walk clip already holds the arms forward; add the alternating claw
			_add("UpperArm.L", CRAWL_ARM_AXIS, CRAWL_ARM_BASE + CRAWL_ARM_SWING * sin(cph))
			_add("UpperArm.R", CRAWL_ARM_AXIS, CRAWL_ARM_BASE - CRAWL_ARM_SWING * sin(cph))
			_add("Torso", Vector3.FORWARD, 0.10 * sin(cph))
		return
	# reach: both arms swing forward/up toward the player, a little asymmetric
	if reach > 0.01 and not arms_baked:
		var sway := sin(_t * 3.0) * 0.12
		for s in [["L", 1.0], ["R", -1.0]]:
			_add("UpperArm.%s" % s[0], Vector3.RIGHT, -reach * (1.45 + sway * s[1]) - lift * 1.15)
			_add("LowerArm.%s" % s[0], Vector3.RIGHT, -reach * 0.25)
			_add("Arm.%s" % s[0], Vector3.RIGHT, -reach * 1.2 - lift * 1.0)
