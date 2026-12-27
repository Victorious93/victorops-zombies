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

## v10.25: the DOWNSTAIRS signs at the stair heads face the upper floor, but they are billboards, so from the diner
## floor they show through the gap above the stairs as tiny distant text. Each stair head now also gets a larger
## DOWNSTAIRS sign on its diner-floor side (not a billboard, so it is only drawn for players on the floor).
static var far_readable := true   ## capture toggle (off = v10.24: no floor-side signs)
const DOWN_SIZE := 110
## v10.26: height of the floor-side DOWNSTAIRS sign above the upper floor. v10.25 used 1.2, which at mid distance
## put the right sign across the right UPSTAIRS sign. 1.45 lifts it clear; higher values push it into the objective plate at spawn.
const DOWN_FLOOR_Y := 1.45
## v10.26: UPSTAIRS sign height. v10.25 used 2.75. Lowering it opens a vertical gap under the floor-side DOWNSTAIRS signs at mid distance.
const UP_Y := 2.05

## Show or hide the floor-side DOWNSTAIRS signs already built (used by the capture toggle).
static func apply_far() -> void:
	for m in marks:
		if m is Label3D and (m as Label3D).text == "DOWNSTAIRS" and is_instance_valid(m):
			var l := m as Label3D
			if l.rotation.y == 0.0: l.visible = far_readable
			else: l.billboard = BaseMaterial3D.BILLBOARD_DISABLED if far_readable else BaseMaterial3D.BILLBOARD_ENABLED
