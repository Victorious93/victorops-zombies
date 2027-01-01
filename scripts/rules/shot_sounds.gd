class_name ShotSounds
## v10.20: which sound a gun fires. Pistol, SMG, rifle, shotgun and LMG models each have three original variants
## picked at random so automatic fire does not repeat one sample. v10.49: the variants are the blast-wave shots from
## tools/gen_audio_v49.py (the v10.19 ones are gone). The launcher and energy guns keep their own sounds. [member enabled] off = the v2 single sounds.

const VARIANTS := 3
const GENERATION := 49   ## the file set in use: audio/shot_<model>_v49_<n>.wav
const NEW := ["pistol", "smg", "rifle", "shotgun", "lmg"]
const OLD := {pistol = "shot_pistol", smg = "shot_smg", shotgun = "shot_shotgun", rifle = "shot_rifle", lmg = "shot_lmg", launcher = "shot_launcher", raygun = "shot_nova"}
static var enabled := true

## Every sound id a model can play.
static func ids(model: String) -> Array:
	if enabled and model in NEW:
		var out := []
		for v in VARIANTS: out.append("shot_%s_v%d_%d" % [model, GENERATION, v + 1])
		return out
	if enabled and not OLD.has(model): return ids("pistol")
	return [OLD.get(model, "shot_pistol")]

## The sound for one shot. [param roll] is any integer (a random draw); the same roll always gives the same id.
static func pick(model: String, roll: int) -> String:
	var all := ids(model)
	return all[posmod(roll, all.size())]

## Keep the same number of random draws even during sustained fire.
static func avoid_repeat(model: String, candidate: String, previous: String) -> String:
	if candidate != previous: return candidate
	var choices := ids(model)
	return choices[(choices.find(candidate) + 1) % choices.size()]

static func pitch_scale(model: String) -> float:
	match model:
		"smg": return 1.08
		"shotgun": return 0.90
		"lmg": return 0.94
		"rifle": return 0.98
	return 1.0
