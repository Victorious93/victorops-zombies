class_name CaptureFrame
## v10.5 evidence cameras: frame a group of targets from a chosen direction so the subject fills the
## shot and nothing (gun, arms, HUD) sits in front of it. Pure maths for the review-capture modes.

## Returns {"pos": Vector3, "look": Vector3}: a camera placed along `from_dir` (horizontal, pointing from
## the targets toward the camera), far enough that every target fits inside `fov_deg` with `margin`.
static func frame(targets: Array, fov_deg: float, from_dir: Vector3, margin := 1.25, height := 1.6, aim_y := 1.0) -> Dictionary:
	if targets.is_empty(): return {"pos": Vector3(0, height, 0), "look": Vector3(0, aim_y, -1)}
	var c := Vector3.ZERO
	for p in targets: c += p
	c /= float(targets.size())
	var r := 0.6
	for p in targets: r = maxf(r, Vector2(p.x - c.x, p.z - c.z).length() + 0.6)
	var dir := Vector3(from_dir.x, 0.0, from_dir.z)
	dir = Vector3(0, 0, 1) if dir.length() < 0.001 else dir.normalized()
	var half := deg_to_rad(clampf(fov_deg, 10.0, 120.0)) * 0.5
	var dist := maxf(1.2, r * margin / tan(half))
	var look := Vector3(c.x, aim_y, c.z)
	return {"pos": look + dir * dist + Vector3(0, height - aim_y, 0), "look": look}
