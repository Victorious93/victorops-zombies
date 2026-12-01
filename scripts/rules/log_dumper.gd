class_name LogDumper
extends RefCounted
## Writes a timestamped bug-report file: device / renderer info, FPS and frame-time
## samples, current settings, and the engine log if one is on disk.
## Primary path is user://logs/. A copy is also attempted in the shared Downloads
## or Documents folder when the OS allows it (no INTERNET permission is added).

const DIR := "user://logs"

static func filename(now: Dictionary = {}) -> String:
	if now.is_empty():
		now = Time.get_datetime_dict_from_system()
	return "victor-zombies-log-%04d%02d%02d-%02d%02d%02d.txt" % [
		int(now.get("year", 0)), int(now.get("month", 0)), int(now.get("day", 0)),
		int(now.get("hour", 0)), int(now.get("minute", 0)), int(now.get("second", 0)),
	]

static func report(settings: GameSettings = null, extra: Dictionary = {}) -> String:
	var lines: Array = []
	lines.append("VICTOR ZOMBIES bug report")
	lines.append("generated %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("version %s" % str(ProjectSettings.get_setting("application/config/version", "")))
	lines.append("package com.victorious.zombie")
	lines.append("")
	lines.append("== device / renderer ==")
	lines.append("os: %s %s" % [OS.get_name(), OS.get_version()])
	lines.append("model: %s" % OS.get_model_name())
	lines.append("processor: %s (%d threads)" % [OS.get_processor_name(), OS.get_processor_count()])
	var ver: Dictionary = Engine.get_version_info()
	lines.append("godot: %s" % str(ver.get("string", ver)))
	lines.append("renderer: %s" % RenderingServer.get_current_rendering_method())
	lines.append("adapter: %s / %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()])
	var drv := OS.get_video_adapter_driver_info()
	if drv.size() > 0:
		lines.append("driver info: %s" % ", ".join(drv))
	lines.append("window: %s   screen: %s" % [str(DisplayServer.window_get_size()), str(DisplayServer.screen_get_size())])
	lines.append("locale: %s" % OS.get_locale())
	lines.append("user data: %s" % OS.get_user_data_dir())
	lines.append("")
	lines.append("== fps / frame time ==")
	lines.append("fps (engine): %.1f" % Engine.get_frames_per_second())
	lines.append("time fps: %.1f" % Performance.get_monitor(Performance.TIME_FPS))
	lines.append("process frame: %.3f ms" % (Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0))
	lines.append("physics frame: %.3f ms" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0))
	lines.append("draw calls: %.0f" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	lines.append("static memory: %.2f MiB" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0))
	lines.append("max fps setting: %d" % Engine.max_fps)
	if extra.has("fps_notes"):
		lines.append(str(extra["fps_notes"]))
	lines.append("")
	lines.append("== settings ==")
	if settings != null:
		lines.append(JSON.stringify(settings.to_dict(), "  "))
	else:
		lines.append("(no settings object)")
	lines.append("")
	lines.append("== engine log ==")
	var log_text := _engine_log_text()
	lines.append(log_text if log_text != "" else "(no engine log file found)")
	return "\n".join(lines) + "\n"

## Writes the report. Returns {ok, path, alt_path, error}. path is the user:// file
## (globalized). alt_path is a shared Downloads/Documents copy when that write worked.
static func save(settings: GameSettings = null, extra: Dictionary = {}, now: Dictionary = {}) -> Dictionary:
	var name := filename(now)
	var body := report(settings, extra)
	var result := {ok = false, path = "", alt_path = "", error = ""}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var user_res := "%s/%s" % [DIR, name]
	var err := _write(user_res, body)
	if err != OK:
		result.error = "could not write %s (error %d)" % [user_res, err]
		return result
	result.ok = true
	result.path = ProjectSettings.globalize_path(user_res)
	var alt := _try_shared_copy(name, body)
	if alt != "":
		result.alt_path = alt
	return result

static func _write(path: String, body: String) -> int:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(body)
	return OK

static func _try_shared_copy(name: String, body: String) -> String:
	for kind in [OS.SYSTEM_DIR_DOWNLOADS, OS.SYSTEM_DIR_DOCUMENTS]:
		var dir := OS.get_system_dir(kind)
		if dir == "":
			continue
		var path := dir.rstrip("/").path_join(name)
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f == null:
			continue
		f.store_string(body)
		return path
	return ""

static func _engine_log_text() -> String:
	var candidates: Array = [
		"user://logs/godot.log",
		ProjectSettings.globalize_path("user://logs/godot.log"),
	]
	var hinted := str(ProjectSettings.get_setting("debug/file_logging/log_path", ""))
	if hinted != "":
		candidates.append(hinted)
		candidates.append(ProjectSettings.globalize_path(hinted))
	for p in candidates:
		if p == "" or not FileAccess.file_exists(p):
			continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var text := f.get_as_text()
		# Keep the file readable in a bug report; the tail is usually enough.
		if text.length() > 80000:
			text = "...(truncated)...\n" + text.substr(text.length() - 80000)
		return "source: %s\n%s" % [p, text]
	return ""
