class_name ProgressWatch
extends RefCounted
## Stuck detector for zombie pathing. Feed it the remaining distance to the current goal each tick.
## No real progress (best distance not improved by PROGRESS m) for SIDESTEP s -> "sidestep" (re-path via a
## random nearby point); still none after RESPAWN s -> "respawn" (re-enter from the nearest window).
## Works whether the zombie is pinned against a wall, jittering in place or orbiting a corner.

const PROGRESS := 0.75
const SIDESTEP := 2.5
const RESPAWN := 6.0

var best := INF
var since := 0.0
var sidestepped := false
## v10.42: per-watch thresholds (default to the constants above), so a second, slower watch can use the same logic.
var progress := PROGRESS
var sidestep_after := SIDESTEP
var respawn_after := RESPAWN

static func make(p: float, side: float, resp: float) -> ProgressWatch:
	var w := ProgressWatch.new(); w.progress = p; w.sidestep_after = side; w.respawn_after = resp
	return w

func reset() -> void:
	best = INF; since = 0.0; sidestepped = false

func update(dist: float, dt: float) -> String:
	if dist < best - progress:
		best = dist; since = 0.0; sidestepped = false
		return ""
	if best == INF: best = dist
	since += dt
	if since >= respawn_after:
		reset(); return "respawn"
	if since >= sidestep_after and not sidestepped:
		sidestepped = true; return "sidestep"
	return ""
