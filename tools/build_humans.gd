extends SceneTree
## v10.28 builder for the human undead (run once after changing the source files; outputs are committed).
##   godot --headless -s tools/build_humans.gd -- <dir with UAL1.glb and UAL2.glb>
## Sources (all CC0 1.0, Quaternius, free "Standard" packs; see ASSETS.md):
##   assets/models/humans/Superhero_{Male,Female}_FullBody.gltf  Universal Base Characters
##   assets/models/humans/{Male,Female}_Peasant.gltf             Modular Character Outfits - Fantasy
##   assets/models/humans/Hair_*.gltf                            Universal Base Characters hairstyles
##   UAL1.glb / UAL2.glb (not committed: only the clips below are kept) Universal Animation Library 1 and 2
## Writes assets/models/humans/human_m.scn, human_f.scn (one skeleton, bones renamed to the game's rig names,
## body skin hidden under the clothes removed, rot textures from tools/gen_human_rot.py) and human_anims.res.

const DIR := "res://assets/models/humans/"
const RENAME := {
	"pelvis": "Hips", "spine_01": "Abdomen", "spine_03": "Torso", "neck_01": "Neck",
	"clavicle_l": "Shoulder.L", "upperarm_l": "UpperArm.L", "lowerarm_l": "LowerArm.L",
	"clavicle_r": "Shoulder.R", "upperarm_r": "UpperArm.R", "lowerarm_r": "LowerArm.R",
	"thigh_l": "UpperLeg.L", "calf_l": "LowerLeg.L", "foot_l": "Foot.L",
	"thigh_r": "UpperLeg.R", "calf_r": "LowerLeg.R", "foot_r": "Foot.R",
}
## game clip key -> [library file, source clip]
const CLIPS := {
	"Walk": ["UAL2.glb", "Zombie_Walk_Fwd_Loop"], "Idle": ["UAL2.glb", "Zombie_Idle_Loop"],
	"Punch": ["UAL2.glb", "Zombie_Scratch"], "Idle_Attack": ["UAL2.glb", "Zombie_Scratch"],
	"Rise": ["UAL2.glb", "LayToIdle"], "HitReact": ["UAL1.glb", "Hit_Chest"],
	"Death": ["UAL1.glb", "Death01"], "Run": ["UAL1.glb", "Jog_Fwd_Loop"],
	"Run_Arms": ["UAL1.glb", "Sprint_Loop"], "Run_Attack": ["UAL1.glb", "Punch_Cross"],
}
const LOOPS := ["Walk", "Idle", "Run", "Run_Arms"]
const SEXES := {
	"m": {"base": "Superhero_Male_FullBody.gltf", "outfit": "Male_Peasant.gltf",
		"hair": ["Hair_SimpleParted.gltf", "Hair_Buzzed.gltf", "Hair_Beard.gltf"]},
	"f": {"base": "Superhero_Female_FullBody.gltf", "outfit": "Female_Peasant.gltf",
		"hair": ["Hair_Buns.gltf", "Hair_Long.gltf", "Hair_BuzzedFemale.gltf"]},
}
const ROT := {"T_Superhero_Male_Dark": "T_Superhero_Male_Rot", "T_Superhero_Female_Dark_BaseColor": "T_Superhero_Female_Rot",
	"T_Regular_Male_Dark_BaseColor": "T_Regular_Male_Rot", "T_Peasant_BaseColor": "T_Peasant_Rot",
	"T_Hair_1_BaseColor": "T_Hair_1_Rot", "T_Hair_2_BaseColor": "T_Hair_2_Rot"}

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty(): push_error("usage: -- <dir with UAL1.glb and UAL2.glb>"); quit(1); return
	call_deferred("_run", args[0])

func _run(ual_dir: String) -> void:
	var ok := _anims(ual_dir)
	for s in SEXES: ok = ok and await _character(s)
	quit(0 if ok else 1)

func _anims(ual_dir: String) -> bool:
	var lib := AnimationLibrary.new()
	var srcs := {}
	for key in CLIPS:
		var file: String = CLIPS[key][0]
		if not srcs.has(file):
			var doc := GLTFDocument.new(); var st := GLTFState.new()
			if doc.append_from_file(ual_dir.path_join(file), st) != OK: push_error("cannot read " + file); return false
			srcs[file] = doc.generate_scene(st)
		var ap: AnimationPlayer = (srcs[file] as Node).find_children("*", "AnimationPlayer", true, false)[0]
		if not ap.has_animation(CLIPS[key][1]): push_error("missing clip " + CLIPS[key][1]); return false
		var a: Animation = ap.get_animation(CLIPS[key][1]).duplicate(true)
		for i in range(a.get_track_count() - 1, -1, -1):
			var p := str(a.track_get_path(i))
			var bone := p.get_slice(":", 1)
			# keep each body's own proportions: only the pelvis moves, everything else rotates
			if a.track_get_type(i) != Animation.TYPE_ROTATION_3D and bone != "pelvis": a.remove_track(i); continue
			a.track_set_path(i, NodePath("Armature/Skeleton3D:" + RENAME.get(bone, bone)))
		a.loop_mode = Animation.LOOP_LINEAR if key in LOOPS else Animation.LOOP_NONE
		lib.add_animation(key, a)
		print("clip ", key, " <- ", CLIPS[key][1], " tracks ", a.get_track_count(), " len ", a.length)
	for n in srcs.values(): (n as Node).free()
	return ResourceSaver.save(lib, DIR + "human_anims.res") == OK

func _rot_mat(m: Material) -> Material:
	if not (m is StandardMaterial3D): return m
	var sm := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
	var tex := sm.albedo_texture
	if tex:
		var base := tex.resource_path.get_file().get_basename()
		if ROT.has(base): sm.albedo_texture = load(DIR + ROT[base] + ".png")
	sm.resource_name = (m as StandardMaterial3D).resource_name
	return sm

func _skel(n: Node) -> Skeleton3D:
	return n.find_children("*", "Skeleton3D", true, false)[0]

## Rest-space positions of a skinned mesh's vertices when driven by skeleton [sk] (its own binds).
func _rest_points(mi: MeshInstance3D, sk: Skeleton3D, surf: int) -> PackedVector3Array:
	var arr := mi.mesh.surface_get_arrays(surf)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones = arr[Mesh.ARRAY_BONES]; var wts = arr[Mesh.ARRAY_WEIGHTS]
	var skin := mi.skin
	var per := 4 if bones.size() == v.size() * 4 else 8
	var xf := []
	for b in skin.get_bind_count():
		var bi := sk.find_bone(skin.get_bind_name(b))
		xf.append(sk.get_bone_global_rest(bi) * skin.get_bind_pose(b) if bi >= 0 else Transform3D())
	var out := PackedVector3Array(); out.resize(v.size())
	for i in v.size():
		var p := Vector3.ZERO; var tw := 0.0
		for k in per:
			var w: float = wts[i * per + k]
			if w <= 0.0: continue
			p += (xf[bones[i * per + k]] as Transform3D) * v[i] * w; tw += w
		out[i] = p / tw if tw > 0.0 else v[i]
	return out

func _character(s: String) -> bool:
	var spec: Dictionary = SEXES[s]
	var base: Node3D = (load(DIR + spec.base) as PackedScene).instantiate()
	var root := Node3D.new(); root.name = "HumanZombie_" + s
	get_root().add_child(root)
	root.add_child(base); base.owner = null
	var sk := _skel(base)
	# --- collision copy of the outfit at rest (for the hidden-skin test)
	var outfit: Node3D = (load(DIR + spec.outfit) as PackedScene).instantiate(); root.add_child(outfit)
	var osk := _skel(outfit)
	var faces := PackedVector3Array()
	for mi in outfit.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		for si in m3.mesh.get_surface_count():
			var pts := _rest_points(m3, sk, si)
			var idx: PackedInt32Array = m3.mesh.surface_get_arrays(si)[Mesh.ARRAY_INDEX]
			for i in idx: faces.append(pts[i])
	var body_sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cps := ConcavePolygonShape3D.new()
	cps.backface_collision = true; cps.set_faces(faces); cs.shape = cps; body_sb.add_child(cs); get_root().add_child(body_sb)
	await physics_frame; await physics_frame
	var space := body_sb.get_world_3d().direct_space_state
	# --- body: drop triangles whose three corners sit under the clothes; tuck partly covered ones in
	var kept_tris := 0; var all_tris := 0
	for mi in base.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		var mat0 := m3.mesh.surface_get_material(0)
		if mat0 == null or not String(mat0.resource_name).contains("Superhero"): continue
		var im := ImporterMesh.new()
		for si in m3.mesh.get_surface_count():
			var arr := m3.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var pts := _rest_points(m3, sk, si)
			var covered := PackedByteArray(); covered.resize(v.size())
			for i in v.size():
				# covered when cloth lies over the skin (outward ray) or the skin bulges through tight cloth
				# (the outfits were cut for slimmer bodies, so the cloth can sit just inside the skin)
				var q := PhysicsRayQueryParameters3D.create(pts[i] - nr[i] * 0.004, pts[i] + nr[i] * 0.09)
				q.hit_back_faces = true
				var hit := not space.intersect_ray(q).is_empty()
				if not hit:
					var q2 := PhysicsRayQueryParameters3D.create(pts[i] + nr[i] * 0.004, pts[i] - nr[i] * 0.05)
					q2.hit_back_faces = true
					hit = not space.intersect_ray(q2).is_empty()
				covered[i] = 1 if hit else 0
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var nidx := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				all_tris += 1
				if covered[idx[t]] and covered[idx[t + 1]] and covered[idx[t + 2]]: continue
				nidx.append(idx[t]); nidx.append(idx[t + 1]); nidx.append(idx[t + 2]); kept_tris += 1
			for i in v.size():
				if covered[i]: v[i] -= nr[i] * 0.03
			arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_INDEX] = nidx
			for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]: arr[c] = null
			im.add_surface(m3.mesh.surface_get_primitive_type(si), arr, [], {}, _rot_mat(m3.mesh.surface_get_material(si)), "Body")
		im.generate_lods(25.0, 60.0, [])
		m3.mesh = im.get_mesh(); m3.name = "Body"
	print(s, " body triangles kept ", kept_tris, " of ", all_tris)
	body_sb.free()
	# --- merge outfit + hair onto the base skeleton
	var parts: Array = [outfit]
	for h in spec.hair:
		var hn: Node3D = (load(DIR + h) as PackedScene).instantiate(); hn.name = h.get_basename(); root.add_child(hn); parts.append(hn)
	for p in parts:
		for mi in (p as Node).find_children("*", "MeshInstance3D", true, false):
			var m3 := mi as MeshInstance3D
			var nm := (p as Node).name if p != outfit else m3.name
			m3.get_parent().remove_child(m3); sk.add_child(m3); m3.name = nm; m3.skeleton = NodePath("..")
			m3.skin = m3.skin.duplicate()
		(p as Node).free()
	# --- rename bones (skeleton + every skin) and swap in the rot textures
	for b in sk.get_bone_count():
		var bn := sk.get_bone_name(b)
		if RENAME.has(bn): sk.set_bone_name(b, RENAME[bn])
	for mi in sk.get_children():
		if not (mi is MeshInstance3D): continue
		var m3 := mi as MeshInstance3D
		if m3.skin == null: continue
		var sn := m3.skin.duplicate() as Skin
		for b in sn.get_bind_count():
			var bn := sn.get_bind_name(b)
			if RENAME.has(bn): sn.set_bind_name(b, RENAME[bn])
		m3.skin = sn
		for si in m3.mesh.get_surface_count():
			m3.set_surface_override_material(si, _rot_mat(m3.get_active_material(si)))
	# --- own everything and save
	root.remove_child(base)
	return _save(root, base, s)

func _save(root: Node3D, base: Node3D, s: String) -> bool:
	var out := Node3D.new(); out.name = "HumanZombie_" + s
	var arm := base.get_node("Armature")
	_unown(arm); base.remove_child(arm); out.add_child(arm)
	arm.owner = out; _own(arm, out)
	var ps := PackedScene.new()
	if ps.pack(out) != OK: return false
	var err := ResourceSaver.save(ps, DIR + "human_%s.scn" % s)
	print("saved human_", s, " ", err)
	out.free(); base.free(); root.free()
	return err == OK

func _unown(n: Node) -> void:
	n.owner = null
	for c in n.get_children(): _unown(c)

func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		c.scene_file_path = ""
		_own(c, owner_node)
