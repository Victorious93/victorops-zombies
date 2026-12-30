class_name NetInterp
extends RefCounted
## v10.34 co-op M2: smooth motion for things the host moves (zombies, the other players) on a joining phone.
## Samples arrive about 15 times a second with the host's game time; we draw them DELAY seconds behind the
## newest one and blend between the two samples around that moment, so Wi-Fi jitter does not show as stutter.
## Pure and testable: no nodes.

const DELAY := 0.1        ## seconds behind the newest sample (docs/coop_scope.md section 4)
const KEEP := 8           ## samples kept
const MAX_EXTRAPOLATE := 0.25

var times: Array = []     ## host game times, oldest first
var poses: Array = []     ## Vector3
var yaws: Array = []      ## radians

func push(t: float, pos: Vector3, yaw: float) -> void:
	if not times.is_empty() and t <= times[-1]: return   # late or duplicate packet: drop it
	times.append(t); poses.append(pos); yaws.append(yaw)
	while times.size() > KEEP:
		times.pop_front(); poses.pop_front(); yaws.pop_front()

func empty() -> bool: return times.is_empty()
func newest_time() -> float: return times[-1] if not times.is_empty() else 0.0
func newest_pos() -> Vector3: return poses[-1] if not poses.is_empty() else Vector3.ZERO

## {pos, yaw} at host time `at` (usually clock - DELAY). Holds the first sample before it, and carries the
## last two samples' motion on for at most MAX_EXTRAPOLATE seconds after the newest, then holds.
func sample(at: float) -> Dictionary:
	if times.is_empty(): return {}
	if times.size() == 1 or at <= times[0]: return {"pos": poses[0], "yaw": yaws[0]}
	for i in range(1, times.size()):
		if at <= times[i]:
			var k: float = (at - times[i - 1]) / maxf(times[i] - times[i - 1], 0.0001)
			return {"pos": (poses[i - 1] as Vector3).lerp(poses[i], k), "yaw": lerp_angle(yaws[i - 1], yaws[i], k)}
	var n := times.size()
	var span := maxf(times[n - 1] - times[n - 2], 0.0001)
	var over := minf(at - times[n - 1], MAX_EXTRAPOLATE)
	var vel: Vector3 = ((poses[n - 1] as Vector3) - (poses[n - 2] as Vector3)) / span
	return {"pos": (poses[n - 1] as Vector3) + vel * over, "yaw": yaws[n - 1]}

## The joining phone's estimate of the host's game clock: advanced by our own frame time, eased toward each
## new host time, and snapped to it when it drifts more than a quarter second.
class Clock:
	var t := 0.0
	var started := false
	func on_sample(host_t: float) -> void:
		if not started or absf(host_t - t) > 0.25: t = host_t; started = true
		else: t = lerpf(t, host_t, 0.1)   # small drifts are eased out, not jumped
	func advance(dt: float) -> void: if started: t += dt
	func render_time() -> float: return t - NetInterp.DELAY
