class_name Diag
extends RefCounted
## Diagnostics I/O: real frame-time sampling and the "Save log file" report (see DiagReport for the text).
## No permissions are needed: the report goes to the app's own storage and the clipboard, plus the shared
## Downloads folder when the OS lets the app write there.

static var stats := FrameStats.new()
static var _last_usec := 0

## Called once per rendered frame by Game. Uses wall-clock time so slow motion does not distort the numbers.
static func tick() -> void:
	var now := Time.get_ticks_usec()
	if _last_usec != 0: stats.record((now - _last_usec) / 1000000.0)
	_last_usec = now

static func device_info() -> Dictionary:
	var vp_scale := 1.0
	var ml := Engine.get_main_loop()
	if ml is SceneTree: vp_scale = (ml as SceneTree).root.scaling_3d_scale
	return {
		"game version": ProjectSettings.get_setting("application/config/version", "?"),
		"engine": Engine.get_version_info().get("string", "?"),
		"os": "%s %s" % [OS.get_name(), OS.get_version()],
		"device": OS.get_model_name(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"window": str(DisplayServer.window_get_size()),
		"3D render scale": "%.2f" % vp_scale,
		"max fps cap": Engine.max_fps,
		"screen refresh rate": "%.0f Hz" % DisplayServer.screen_get_refresh_rate(),
	}

static func _read_engine_log() -> String:
	var f := FileAccess.open("user://logs/godot.log", FileAccess.READ)
	return f.get_as_text() if f else ""

## Writes the report and copies it to the clipboard. Returns a one-line message for the settings screen.
static func save_report(st: GameSettings) -> String:
	var text := DiagReport.build(st.to_dict(), device_info(), stats.summary(), _read_engine_log())
	var name := "victor-zombies-diag-%s.txt" % Time.get_datetime_string_from_system().replace(":", "-")
	var where := ""
	for dir in [OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), "user://"]:
		if dir == "": continue
		var path: String = dir.path_join(name)
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f:
			f.store_string(text); f.close()
			where = path if not path.begins_with("user://") else ProjectSettings.globalize_path(path)
			break
	DisplayServer.clipboard_set(text)
	if where == "": return "Could not write a file. The report was copied to the clipboard instead."
	return "Saved to %s and copied to the clipboard." % where
