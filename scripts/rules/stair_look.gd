class_name StairLook
## v10.24: the Victory Diner staircases were hard to read in the dusk light: dark treads on a dark floor and one small
## "UPSTAIRS" label. Each tread now gets a thin neon cyan nosing strip on its front lip, and each staircase gets a
## billboard UPSTAIRS sign at its foot and a DOWNSTAIRS sign at its head. Visual only: no collision, navigation,
## climb or balance change. Built once with the map; "enabled" is the capture toggle (off = v10.23 look).

static var enabled := true
static var marks: Array = []
const SIGN_SIZE := 64
const SIGN_COLOR := Color(0.0, 0.9, 1.0)      ## fleet #00E5FF
const NOSING := Color(0.0, 0.85, 1.0)
const NOSING_ENERGY := 1.6

static func nosing_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = NOSING
	m.emission_enabled = true; m.emission = NOSING; m.emission_energy_multiplier = NOSING_ENERGY
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
