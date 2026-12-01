class_name DiagReport
extends RefCounted
## Builds the plain-text bug-report file (settings, device, frame-time stats, recent engine log).
## Pure text assembly lives here so it can be unit tested; the file/clipboard I/O is in Game.save_diag().

const LOG_TAIL_LINES := 200

## Last [n] lines of [text]. Keeps the end of the log, where a crash or error shows up.
static func tail_lines(text: String, n := LOG_TAIL_LINES) -> String:
	var lines := text.split("\n")
	if lines.size() <= n: return text
	return "\n".join(lines.slice(lines.size() - n))

static func stats_text(s: Dictionary) -> String:
	if s.is_empty(): return "no frames recorded yet (play a few seconds of a match first)"
	return "%d frames · avg %.1f fps · 1%% low %.1f fps · worst %.1f ms · %.1f%% of frames over the 60 fps budget" % [s.frames, s.avg_fps, s.low1_fps, s.worst_ms, s.over_60_pct]

## [info] is an ordered set of label -> value pairs about the device and build.
static func build(settings: Dictionary, info: Dictionary, stats: Dictionary, log_text: String) -> String:
	var out := PackedStringArray(["VICTOR ZOMBIES diagnostic report", ""])
	out.append("== Device and build")
	for k in info: out.append("%s: %s" % [k, str(info[k])])
	out.append(""); out.append("== Frame times (recent)"); out.append(stats_text(stats))
	out.append(""); out.append("== Settings")
	for k in settings:
		if k == "layout": continue   # touch layout offsets add noise, not signal
		out.append("%s: %s" % [k, str(settings[k])])
	out.append(""); out.append("== Engine log (last %d lines)" % LOG_TAIL_LINES)
	out.append(tail_lines(log_text) if log_text != "" else "(no log file available)")
	return "\n".join(out) + "\n"
