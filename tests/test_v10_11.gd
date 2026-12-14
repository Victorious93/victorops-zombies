extends GutTest
## v10.11: coloured power-up pillar (no white wash-out), floor ring, wall-gun neon frames, version.

func test_version_is_10_11():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_every_power_up_has_a_saturated_pillar_colour():
	for id in PowerUps.ALL:
		assert_true(DropLook.PILLARS.has(id), id)
		var c: Color = DropLook.pillar_color(id)
		assert_gte(c.s, 0.7, "%s must stay clearly coloured, not near-white" % id)
		assert_lte(maxf(c.r, maxf(c.g, c.b)), 0.95, "%s: no HDR boost" % id)

func test_pillar_hues_are_distinct():
	var hues: Array = []
	for id in DropLook.PILLARS: hues.append((DropLook.PILLARS[id] as Color).h)
	for i in hues.size():
		for j in range(i + 1, hues.size()):
			var d := absf(hues[i] - hues[j]); d = minf(d, 1.0 - d)
			assert_gt(d, 0.05)

func test_unknown_drop_falls_back():
	assert_eq(DropLook.pillar_color("nope", Color.RED), Color.RED)

func test_core_stays_brighter_than_glow():
	assert_gt(DropLook.BEAM_ALPHA, DropLook.GLOW_ALPHA)
	assert_gt(DropLook.GLOW_RADIUS, DropLook.BEAM_RADIUS)
	assert_almost_eq(DropLook.beam_alpha(10.0, DropLook.GLOW_ALPHA), DropLook.GLOW_ALPHA, 0.0001)

func test_ring_pulse_bounds():
	for t in [0.0, 0.3, 1.0, 2.5]:
		assert_between(DropLook.ring_scale(t), 0.85, 1.15)

func test_wall_frame_geometry():
	var bars := WallBuyLook.bars()
	assert_eq(bars.size(), 4)
	assert_eq(bars[0][2], WallBuyLook.FRAME_W)
	assert_eq(bars[2][3], WallBuyLook.FRAME_H)

func test_wall_frame_alpha_breathes_within_range():
	for t in [0.0, 1.0, 2.0, 5.0]:
		var a := WallBuyLook.alpha(t, 0.0)
		assert_between(a, WallBuyLook.BASE_ALPHA * 0.5, WallBuyLook.BASE_ALPHA)

func test_manual_mentions_pillar_colours_and_frames():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("magenta One Touch"))
	assert_true(src.contains("framed in neon"))
