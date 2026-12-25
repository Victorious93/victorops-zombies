extends GutTest
## v10.18: neon hit markers with a kill ring, damage arcs, compact downed plate, wrapped touch banners, version.

func test_version_is_10_18_or_later():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_hit_colours_are_distinct_neon_and_old_when_off():
	HitLook.enabled = true
	var marks := [GunFeel.Mark.BODY, GunFeel.Mark.HEAD, GunFeel.Mark.ARMOR, GunFeel.Mark.KILL, GunFeel.Mark.HEAD_KILL]
	for i in marks.size():
		var c := HitLook.color(marks[i])
		assert_gte(maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)), 0.35, "saturated, not white")
		for j in range(i + 1, marks.size()):
			assert_ne(c, HitLook.color(marks[j]))
	assert_eq(HitLook.color(GunFeel.Mark.BODY), HitLook.BODY)
	assert_eq(HitLook.color(GunFeel.Mark.KILL), HitLook.KILL)
	HitLook.enabled = false
	assert_eq(HitLook.color(GunFeel.Mark.BODY), GunFeel.hitmarker_color(GunFeel.Mark.BODY))
	assert_eq(HitLook.duration(true), HitLook.DUR)
	HitLook.enabled = true

func test_kill_marker_lingers_and_is_thicker():
	assert_gt(HitLook.duration(true), HitLook.duration(false))
	assert_gt(HitLook.line_width(true, false), HitLook.line_width(false, true))
	assert_gt(HitLook.line_width(false, true), HitLook.line_width(false, false))

func test_kill_ring_grows_and_fades():
	assert_eq(HitLook.ring_radius(0.0), HitLook.RING_FROM)
	assert_eq(HitLook.ring_radius(1.0), HitLook.RING_TO)
	assert_lt(HitLook.ring_radius(0.3), HitLook.ring_radius(0.6))
	assert_gt(HitLook.ring_alpha(0.1), HitLook.ring_alpha(0.8))
	assert_eq(HitLook.ring_alpha(1.0), 0.0)

func test_damage_arc_snaps_in_then_settles():
	DamageLook.enabled = true
	assert_almost_eq(DamageLook.radius(100.0, DamageLook.LIFE), 100.0 + 18.0, 0.01)
	assert_almost_eq(DamageLook.radius(100.0, DamageLook.LIFE - DamageLook.SNAP), 100.0, 0.01)
	assert_eq(DamageLook.radius(100.0, 0.5), 100.0)
	assert_eq(DamageLook.width(DamageLook.LIFE), DamageLook.WIDTH_START)
	assert_eq(DamageLook.width(0.5), DamageLook.WIDTH)
	assert_eq(DamageLook.alpha(1.0), 1.0)
	assert_eq(DamageLook.alpha(0.0), 0.0)

func test_damage_arc_colour_is_danger_and_old_when_off():
	DamageLook.enabled = true
	var c := DamageLook.color(0.5)
	assert_eq(c, Color(BannerLook.DANGER.r, BannerLook.DANGER.g, BannerLook.DANGER.b, 0.5))
	DamageLook.enabled = false
	assert_eq(DamageLook.color(0.5), Color(1.0, 0.08, 0.04, 0.5))
	assert_eq(DamageLook.radius(100.0, DamageLook.LIFE), 100.0)
	DamageLook.enabled = true

func test_downed_plate_clears_the_info_line_by_8px():
	var rect := LastStandLook.plate_rect(0.0, LastStandLook.LABEL_Y)
	assert_lte(rect.end.y + 8.0, PromptLook.INFO_TOP_Y)
	assert_gt(rect.position.y, PowerBarLook.bars_bottom_y() + 20.0)
	assert_true(rect.encloses(LastStandLook.bar_rect(0.0, LastStandLook.LABEL_Y).grow(2.0)))

func test_downed_banners_are_short():
	var src := FileAccess.get_file_as_string("res://scripts/game/game.gd")
	assert_true(src.contains('hud.banner("LAST STAND", 1.8, BannerLook.Kind.DANGER)'))
	assert_true(src.contains('hud.banner("DOWN", 1.8, BannerLook.Kind.DANGER)'))

func test_short_touch_banner_stays_one_big_line():
	var font := ThemeDB.fallback_font
	var w := BannerLook.TOUCH_X1 - BannerLook.TOUCH_X0 - BannerLook.TOUCH_PAD_X * 2.0
	var fit := BannerLook.touch_fit(font, "Round 6", w)
	assert_eq(fit.size, 64)
	assert_eq(fit.lines, 1)
	assert_eq(BannerLook.band_height(fit.size, fit.lines, font), BannerLook.BAND_H)

func test_long_touch_banner_wraps_instead_of_shrinking():
	var font := ThemeDB.fallback_font
	var w := BannerLook.TOUCH_X1 - BannerLook.TOUCH_X0 - BannerLook.TOUCH_PAD_X * 2.0
	var text := "Pact Stone: Endure one round unbroken"
	var fit := BannerLook.touch_fit(font, text, w)
	assert_gte(fit.size, 40)
	assert_lte(fit.lines, 2)
	assert_gt(BannerLook.band_height(fit.size, fit.lines, font), BannerLook.BAND_H)
	BannerLook.touch_wrap = false
	var old := BannerLook.touch_fit(font, text, w)
	BannerLook.touch_wrap = true
	assert_lt(old.size, fit.size)
	assert_eq(old.lines, 1)

func test_wrapped_banner_band_stays_clear_of_timer_chips():
	var font := ThemeDB.fallback_font
	var w := BannerLook.TOUCH_X1 - BannerLook.TOUCH_X0 - BannerLook.TOUCH_PAD_X * 2.0
	for text in ["Round 6", "LAST STAND", "Pact Stone: Endure one round unbroken", "The Gloam Harp is assembled"]:
		var fit := BannerLook.touch_fit(font, text, w)
		var bh := BannerLook.band_height(fit.size, fit.lines, font)
		var bottom := BannerLook.centre_y(bh) + bh * 0.5
		var chip_text_top := PowerBarLook.BOTTOM_OFFSET + 360.0 - PowerBarLook.CHIP_H + 8.0
		assert_lte(bottom + 8.0, chip_text_top, text)

func test_one_line_banner_keeps_its_centre():
	assert_eq(BannerLook.centre_y(BannerLook.BAND_H), -150.0)

func test_manual_mentions_hits_and_arcs():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("Hit markers use the neon palette"))
	assert_true(src.contains("Damage arcs around the crosshair"))
