extends GutTest
## v10.31: touch pause button moved off the round tally; no keyboard hint on the touch ability line.

const TALLY := Rect2(24, 14, 230, 90)        ## painted tally + its frame strokes (720p HUD units)
const HP_PLATE := Rect2(28, 140, 392, 36)    ## health bar + the "100 HP" plate on touch

func test_version_is_10_31():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.43.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=53"))

func _circle_hits(c: Vector2, r: float, rect: Rect2) -> bool:
	var q := Vector2(clampf(c.x, rect.position.x, rect.end.x), clampf(c.y, rect.position.y, rect.end.y))
	return q.distance_to(c) < r

func test_pause_clear_of_tally_and_health_plate():
	for s in [Vector2(1280, 720), Vector2(1600, 720), Vector2(1560, 720)]:
		for scale in [0.8, 1.0, 1.25]:
			var b := TouchLayout.buttons(s, TouchLayout.phone_safe(s, 0, 0), scale)
			var p: Array = b["pause"]
			var r: float = p[1] * TouchLayout.HIT_PAD
			assert_false(_circle_hits(p[0], r, TALLY), "pause covers the tally at %s x%s" % [s, scale])
			assert_false(_circle_hits(p[0], r, HP_PLATE), "pause covers the health plate at %s x%s" % [s, scale])

func test_touch_ability_line_has_no_key_hint():
	var src := FileAccess.get_file_as_string("res://scripts/game/hud.gd")
	assert_true(src.contains('"READY" if touch_layout else "READY [Q]"'))
