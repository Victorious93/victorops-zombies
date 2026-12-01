class_name GameSettings
extends RefCounted
## Player settings + graphics presets (pure data; saved to user://settings.cfg by the game).

const PRESETS := {
	"low": {"label": "Low (30 fps phones)", "scale": 0.6, "shadows": false, "glow": false, "fog": true, "particles": 0.4, "max_lights": 6, "msaa": 0, "dust": false, "ragdolls": 3},
	"medium": {"label": "Medium (60 fps mid-range)", "scale": 0.75, "shadows": false, "glow": true, "fog": true, "particles": 0.7, "max_lights": 10, "msaa": 0, "dust": true, "ragdolls": 5},
	"high": {"label": "High", "scale": 1.0, "shadows": true, "glow": true, "fog": true, "particles": 1.0, "max_lights": 16, "msaa": 2, "dust": true, "ragdolls": 8},
}
const ORDER := ["low", "medium", "high"]

var sensitivity := 1.0   ## 0.2 - 3.0 multiplier
var preset := "medium"
var aim_assist := true
var music := 0.7          ## 0 - 1
var sfx := 1.0
var beats := true         ## v7.12: original rap beats as in-round music (off = the old ambient loop)
var auto_fire := false     ## touch: fire automatically while the crosshair is on a zombie
var gyro := "off"          ## "off" | "ads" | "always": phone gyroscope adds to touch look
var look_curve := 1.3      ## 1.0 linear - 1.8 accelerated
var joystick := "floating" ## "floating" (appears under the thumb) | "fixed" (stays in the corner)
var fire_size := 1.3       ## fire button scale 1.0 - 1.8
var starter_gun := "smg"   ## Armory pick: which wall-buy is discounted at the spawn room
var tutorial_done := false
var button_scale := 1.0    ## touch HUD button size 0.7 - 1.4
var button_opacity := 0.6  ## touch HUD opacity 0.15 - 1.0
var left_fire := false     ## second FIRE button on the left
var shake := 1.0           ## camera shake strength 0 (off) - 1.5
var invert_y := false      ## v10: push up to look down
var show_fps := false      ## HUD performance readout (fps + draw calls)
var layout := {}           ## layout editor: button name -> Vector2 fraction of the safe area
## v10.3 feature settings
var extra_guns := false           ## Mystery Crate also rolls the Extra Guns pack
var wall_loadout := "classic"     ## WallBuys.CLASSIC or SWAPPED
var frame_limit := "unlimited"    ## "30" | "60" | "unlimited" (vsync on, uncapped)
var resolution_scale := "preset"   ## "preset" | "100" | "75" | "50" — Viewport.scaling_3d_scale
var audio_driver := "default"     ## stored; applied on next launch when the OS allows it
var audio_mix := "balanced"       ## "low_latency" | "balanced" | "stable"
var audio_device := ""            ## AudioServer output device; "" = default
const STARTER_GUNS := ["smg", "scatter", "rifle"]
const GYRO_MODES := ["off", "ads", "always"]
const FRAME_LIMITS := ["30", "60", "unlimited"]
const RES_SCALES := ["preset", "100", "75", "50"]
const AUDIO_DRIVERS := ["default", "aaudio", "opensl"]
const AUDIO_MIXES := ["low_latency", "balanced", "stable"]
const MIX_LATENCY_MS := {"low_latency": 10, "balanced": 25, "stable": 50}

static func default_preset(is_mobile: bool) -> String:
	return "low" if is_mobile else "high"

func set_sensitivity(v: float) -> void: sensitivity = clampf(v, 0.2, 3.0)
func set_preset(id: String) -> void: preset = id if PRESETS.has(id) else "medium"
func data() -> Dictionary: return PRESETS[preset]

func resolution_value(preset_scale: float = -1.0) -> float:
	match resolution_scale:
		"75": return 0.75
		"50": return 0.5
		"100": return 1.0
		_: return preset_scale if preset_scale > 0.0 else 1.0

func frame_limit_fps() -> int:
	match frame_limit:
		"30": return 30
		"60": return 60
		_: return 0

## Live engine knobs that work from the menu as well as in a match.
## Resolution scale overrides the 3D scale of the graphics preset. Audio *driver* cannot be
## switched at runtime (see apply_audio_startup); mix latency is stored for the next launch
## and the output device is switched now when the OS lists one.
func apply_engine(vp: Viewport = null) -> void:
	# Headless runs (--check, --sim, CI) use --fixed-fps. Do not override max_fps or vsync
	# there: it made the multi-touch fire check flaky (1 shot instead of >= 2).
	if not OS.has_feature("headless"):
		var cap := frame_limit_fps()
		Engine.max_fps = cap
		if cap == 0:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
		else:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if vp:
		var base := float(data().scale)
		vp.scaling_3d_scale = resolution_value(base)
	apply_audio_live()

func apply_audio_live() -> void:
	if audio_device != "":
		var devices := AudioServer.get_output_device_list()
		if audio_device in devices:
			AudioServer.output_device = audio_device
	# Honour a stored mix latency if the project setting is writable this session.
	var ms: int = int(MIX_LATENCY_MS.get(audio_mix, 25))
	ProjectSettings.set_setting("audio/driver/output_latency", ms)

## Called once at process start. Driver changes need a restart; we record the requested
## driver in ProjectSettings so a future launch can see it, but Android typically keeps
## the engine's built-in driver.
func apply_audio_startup() -> void:
	if audio_driver != "default":
		var name := "AAudio" if audio_driver == "aaudio" else "OpenSL"
		ProjectSettings.set_setting("audio/driver/driver", name)
	apply_audio_live()

func audio_driver_needs_restart() -> bool:
	return audio_driver != "default"

static func linear_to_db_safe(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)

func to_dict() -> Dictionary:
	return {shake = shake, sensitivity = sensitivity, preset = preset, aim_assist = aim_assist, music = music, beats = beats, sfx = sfx, auto_fire = auto_fire, gyro = gyro, look_curve = look_curve, joystick = joystick, fire_size = fire_size, starter_gun = starter_gun, tutorial_done = tutorial_done, button_scale = button_scale, button_opacity = button_opacity, left_fire = left_fire, show_fps = show_fps, invert_y = invert_y, layout = _layout_out(),
		extra_guns = extra_guns, wall_loadout = wall_loadout, frame_limit = frame_limit, resolution_scale = resolution_scale, audio_driver = audio_driver, audio_mix = audio_mix, audio_device = audio_device}

func from_dict(d: Dictionary) -> void:
	set_sensitivity(float(d.get("sensitivity", 1.0)))
	set_preset(str(d.get("preset", "medium")))
	aim_assist = bool(d.get("aim_assist", true))
	music = clampf(float(d.get("music", 0.7)), 0.0, 1.0)
	sfx = clampf(float(d.get("sfx", 1.0)), 0.0, 1.0)
	beats = bool(d.get("beats", true))
	auto_fire = bool(d.get("auto_fire", false))
	gyro = str(d.get("gyro", "off"))
	if not GYRO_MODES.has(gyro): gyro = "off"
	look_curve = clampf(float(d.get("look_curve", 1.3)), 1.0, 1.8)
	joystick = "fixed" if str(d.get("joystick", "floating")) == "fixed" else "floating"
	fire_size = clampf(float(d.get("fire_size", 1.3)), 1.0, 1.8)
	starter_gun = str(d.get("starter_gun", "smg"))
	if not WallBuys.is_wall_gun(starter_gun): starter_gun = "smg"
	tutorial_done = bool(d.get("tutorial_done", false))
	button_scale = clampf(float(d.get("button_scale", 1.0)), 0.7, 1.4)
	button_opacity = clampf(float(d.get("button_opacity", 0.6)), 0.15, 1.0)
	left_fire = bool(d.get("left_fire", false))
	show_fps = bool(d.get("show_fps", false))
	invert_y = bool(d.get("invert_y", false))
	shake = clampf(float(d.get("shake", 1.0)), 0.0, 1.5)
	extra_guns = bool(d.get("extra_guns", false))
	wall_loadout = WallBuys.normalize(str(d.get("wall_loadout", WallBuys.CLASSIC)))
	frame_limit = str(d.get("frame_limit", "unlimited"))
	if not FRAME_LIMITS.has(frame_limit): frame_limit = "unlimited"
	resolution_scale = str(d.get("resolution_scale", "preset"))
	if not RES_SCALES.has(resolution_scale): resolution_scale = "preset"
	audio_driver = str(d.get("audio_driver", "default"))
	if not AUDIO_DRIVERS.has(audio_driver): audio_driver = "default"
	audio_mix = str(d.get("audio_mix", "balanced"))
	if not AUDIO_MIXES.has(audio_mix): audio_mix = "balanced"
	audio_device = str(d.get("audio_device", ""))
	layout = {}
	var lo = d.get("layout", {})
	if lo is Dictionary:
		for k in lo:
			var v = lo[k]
			if v is Vector2: layout[str(k)] = v
			elif v is Array and v.size() == 2: layout[str(k)] = Vector2(clampf(float(v[0]), 0, 1), clampf(float(v[1]), 0, 1))

func _layout_out() -> Dictionary:
	var o := {}
	for k in layout: o[k] = [layout[k].x, layout[k].y]
	return o
