class_name HumanModel
## v10.28 human undead: the CC0 Quaternius Universal Base Characters (male / female) in torn peasant clothes,
## with rot baked into their textures (tools/gen_human_rot.py) and zombie clips from the Universal Animation
## Libraries. tools/build_humans.gd merges each into one skeleton whose bones carry the game's rig names
## (Hips, Abdomen, Torso, Neck, Head, Shoulder/UpperArm/LowerArm.L/R, UpperLeg/LowerLeg/Foot.L/R), so the
## gib, ragdoll, gore and pose code works unchanged. Variants are "human_m" and "human_f".

const SCENES := {"human_m": "res://assets/models/humans/human_m.scn", "human_f": "res://assets/models/humans/human_f.scn"}
const ANIMS := "res://assets/models/humans/human_anims.res"
## Hair meshes per sex; an index past the end means bald (men only).
const HAIR := {"human_m": ["Hair_SimpleParted", "Hair_Buzzed", "Hair_Beard"], "human_f": ["Hair_Buns", "Hair_Long", "Hair_BuzzedFemale"]}
const BALD_M := true
## Height of the rest pose in model metres, measured from the body mesh (both bodies are about 1.8 m).
static var _height := {}
static var _scenes := {}
static var _lib: AnimationLibrary

static func is_human(variant: String) -> bool:
	return SCENES.has(variant)

static func library() -> AnimationLibrary:
	if _lib == null: _lib = load(ANIMS)
	return _lib

## Which hair mesh to show for a roll (-1 = none).
static func hair_index(variant: String, roll: int) -> int:
	var n: int = HAIR.get(variant, []).size()
	if n == 0: return -1
	var choices := n + (1 if variant == "human_m" and BALD_M else 0)
	var i := posmod(roll, choices)
	return -1 if i >= n else i

static func scene(variant: String) -> PackedScene:
	if not _scenes.has(variant): _scenes[variant] = load(SCENES[variant])
	return _scenes[variant]

## Returns [root, AnimationPlayer] like ModelLib.character: feet at y = 0, [param height] tall, facing +Z.
static func build(variant: String, height: float, hair_roll := 0) -> Array:
	var root := Node3D.new(); root.name = variant
	var m: Node3D = scene(variant).instantiate()
	root.add_child(m)
	var sk: Skeleton3D = m.get_node("Armature/Skeleton3D")
	var keep := hair_index(variant, hair_roll)
	var names: Array = HAIR.get(variant, [])
	for i in names.size():
		var h := sk.get_node_or_null(String(names[i]))
		if h and i != keep: h.free()
	if not _height.has(variant):
		var body := sk.get_node_or_null("Body") as MeshInstance3D
		var a: AABB = body.mesh.get_aabb() if body else AABB(Vector3.ZERO, Vector3(1, 1.8, 1))
		_height[variant] = Vector2(a.position.y, a.size.y)
	var hv: Vector2 = _height[variant]
	var s := height / maxf(hv.y, 0.001)
	m.scale = Vector3.ONE * s
	m.position.y = -hv.x * s
	var ap := AnimationPlayer.new(); ap.name = "AnimationPlayer"
	m.add_child(ap); ap.root_node = NodePath("..")
	ap.add_animation_library("", library())
	return [root, ap]
