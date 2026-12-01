class_name FrameStats
extends RefCounted
## Rolling frame-time statistics for the diagnostics report (pure data, unit tested).
## Feed it real frame times in seconds; it keeps the most recent MAX_SAMPLES.

const MAX_SAMPLES := 3600        ## about one minute at 60 fps
const IGNORE_ABOVE := 1.0        ## a pause/resume or load hitch is not a frame; do not let it skew the stats
const BUDGET_60 := 1.0 / 60.0 + 0.0005

var samples := PackedFloat32Array()
var total_frames := 0
var _head := 0

func record(dt: float) -> void:
	if dt <= 0.0 or dt > IGNORE_ABOVE: return
	total_frames += 1
	if samples.size() < MAX_SAMPLES:
		samples.append(dt)
	else:
		samples[_head] = dt
		_head = (_head + 1) % MAX_SAMPLES

func clear() -> void:
	samples = PackedFloat32Array(); total_frames = 0; _head = 0

## {frames, avg_fps, low1_fps (the slowest 1% of frames, as fps), worst_ms, over_60_pct}; {} with no samples.
func summary() -> Dictionary:
	var n := samples.size()
	if n == 0: return {}
	var sum := 0.0; var worst := 0.0; var over := 0
	for v in samples:
		sum += v; worst = maxf(worst, v)
		if v > BUDGET_60: over += 1
	var sorted := Array(samples); sorted.sort()
	var slow := sorted.slice(maxi(0, int(floor(n * 0.99))))
	var slow_avg := 0.0
	for v in slow: slow_avg += v
	slow_avg /= maxf(slow.size(), 1)
	return {frames = n, avg_fps = n / sum, low1_fps = 1.0 / slow_avg, worst_ms = worst * 1000.0, over_60_pct = 100.0 * over / n}
