extends GutTest
## v10.35: the right-hand touch cluster stays clear of the objective banner and the points counter.

const SCREENS := [
	[Vector2(1920, 1080), 0.0, 0.0],
	[Vector2(2400, 1080), 0.0, 0.0],
	[Vector2(2400, 1080), 110.0, 48.0],
	[Vector2(1456, 819), 0.0, 0.0],
	[Vector2(2532, 1170), 0.0, 0.0],
	[Vector2(2532, 1170), 132.0, 63.0],
	[Vector2(1774, 819), 1774.0 * 0.052, 819.0 * 0.054],
	[Vector2(1600, 720), 0.0, 0.0],
	[Vector2(1820, 819), 1820.0 * 0.046, 819.0 * 0.044],
	[Vector2(1280, 720), 0.0, 0.0],
]

func _hits(c: Vector2, r: float, rect: Rect2) -> bool:
	var q := Vector2(clampf(c.x, rect.position.x, rect.end.x), clampf(c.y, rect.position.y, rect.end.y))
	return q.distance_to(c) < r

func test_version_is_10_35():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.35.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=45"))
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains('version/name="10.35.0"'))

func test_right_cluster_clear_of_objective_and_points():
	for sc in SCREENS:
		# The game draws its HUD and touch controls in the expanded 720-high viewport.
		var px: Vector2 = sc[0]
		var ratio := 720.0 / px.y
		var s := Vector2(px.x * ratio, 720.0)
		var safe := TouchLayout.phone_safe(s, float(sc[1]) * ratio, float(sc[2]) * ratio)
		var hud := TouchLayout.top_hud_rects(s)
		for scale in [0.7, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.4]:
			for fs in [1.0, 1.2, 1.3, 1.5, 1.8]:
				var b := TouchLayout.buttons(s, safe, scale, fs)
				var tag := "%s safe=%s scale=%s fire=%s" % [px, safe, scale, fs]
				var covered := []
				for n in TouchLayout.RIGHT:
					for h in hud:
						if _hits(b[n][0], b[n][1] * TouchLayout.HIT_PAD, hud[h]):
							covered.append("%s/%s" % [n, h])
				assert_eq(covered, [], "buttons cover HUD text: " + tag)
				assert_eq(TouchLayout.overlaps(b), [], "overlap " + tag)
				assert_eq(TouchLayout.stick_overlaps(b, s, safe), [], "stick overlap " + tag)
				assert_eq(TouchLayout.outside_safe(b, safe), [], "outside " + tag)

func test_top_hud_rects_contain_actual_hud():
	var h := Hud.new()
	add_child_autofree(h)
	h.set_process(false)
	h.touch_layout = true
	h.obj_lbl.text = "▸ Restore power  ·  open the Back Alley (750) behind the diner"
	h._apply_objective_look()
	var s := h.get_viewport().get_visible_rect().size
	var rects := TouchLayout.top_hud_rects(s)
	var font := h.obj_lbl.get_theme_font("font")
	var fs := h.obj_lbl.get_theme_font_size("font_size")
	var tw := font.get_string_size(h.obj_lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var plate := ObjectiveLook.plate_rect(h.obj_lbl.size, tw, font.get_height(fs))
	plate.position += h.obj_lbl.position
	assert_true((rects["objective"] as Rect2).encloses(plate), "objective plate %s inside %s" % [plate, rects["objective"]])
	assert_true((rects["points"] as Rect2).has_point(Vector2(s.x - 250.0, 73.5)), "left end of the points underline")
	assert_true((rects["points"] as Rect2).has_point(Vector2(s.x - 30.0, 73.5)), "right end of the points underline")
	assert_true((rects["points"] as Rect2).has_point(Vector2(s.x - 31.0, 40.0)), "points counter")
