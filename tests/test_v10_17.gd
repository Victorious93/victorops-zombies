extends GutTest
## v10.17: explicit banner kinds, touch banner confinement, info-line shortening, downed plate, version.

func test_version_is_10_17_or_later():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_explicit_kind_overrides_keyword_guess():
	assert_eq(BannerLook.resolve("Power restored", BannerLook.AUTO), BannerLook.Kind.GOOD)
	assert_eq(BannerLook.resolve("Power restored", BannerLook.Kind.DANGER), BannerLook.Kind.DANGER)
	assert_eq(BannerLook.resolve("Mystery text", BannerLook.AUTO), BannerLook.Kind.INFO)
	assert_eq(BannerLook.resolve("Mystery text", BannerLook.Kind.ROUND), BannerLook.Kind.ROUND)
	BannerLook.enabled = true
	assert_eq(BannerLook.color("Mystery text", BannerLook.Kind.GOOD), BannerLook.CYAN)
	assert_eq(BannerLook.color("Round 3", BannerLook.Kind.DANGER), BannerLook.DANGER)

func test_every_game_banner_call_passes_a_kind():
	for path in ["res://scripts/game/game.gd", "res://scripts/game/crate_node.gd"]:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if not line.contains("hud.banner("): continue
			if line.contains('banner("", 0)'): continue   # clearing the banner
			assert_true(line.contains("BannerLook.Kind.") or line.contains("banner_kind("), "banner call without a kind: " + line.strip_edges())

func test_round_banner_kind():
	for r in range(1, 41):
		var want := BannerLook.Kind.DANGER if (Rounds.is_boss(r) or ZombieTypes.brute_count(r) > 0) else BannerLook.Kind.ROUND
		assert_eq(WaveSequence.banner_kind(r), want, "round %d" % r)

func test_touch_banner_band_is_clear_of_both_clusters():
	assert_gte(BannerLook.TOUCH_BTN_X - BannerLook.TOUCH_X1, 20.0)
	assert_gte(BannerLook.TOUCH_X0 - BannerLook.TOUCH_LEFT_X, 10.0)
	assert_eq(BannerLook.band_width(5000.0, true), BannerLook.TOUCH_X1 - BannerLook.TOUCH_X0)
	assert_lt(BannerLook.band_width(100.0, true), BannerLook.band_width(100.0, false))

func test_touch_banner_text_shrinks_to_fit_the_band():
	var font := ThemeDB.fallback_font
	var w := BannerLook.TOUCH_X1 - BannerLook.TOUCH_X0 - BannerLook.TOUCH_PAD_X * 2.0
	var long_text := "LAST STAND · bleeding out"
	var fit := BannerLook.touch_fit(font, long_text, w)
	assert_true(fit.size < 64 or fit.lines > 1)
	if fit.lines == 1: assert_lte(font.get_string_size(long_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fit.size).x, w)
	assert_eq(BannerLook.fit_line(font, "Round 6", w, BannerLook.TOUCH_SIZES), 64)

func test_info_fit_text_keeps_short_text_and_shortens_long_text():
	var font := ThemeDB.fallback_font
	var avail := PromptLook.info_avail(true)
	var short := PromptLook.fit_text(font, "Power on", PromptLook.TOUCH_W, avail, PromptLook.TOUCH_INFO_SIZES)
	assert_eq(short.text, "Power on")
	assert_eq(short.size, PromptLook.TOUCH_INFO_SIZES[0])
	var long_text := "Overcharge Forge and tonic machines are online. Hold USE on a barricade to rebuild it, and keep moving: the horde always finds a slow target."
	var fit := PromptLook.fit_text(font, long_text, PromptLook.TOUCH_W, avail, PromptLook.TOUCH_INFO_SIZES)
	assert_gte(fit.size, PromptLook.TOUCH_INFO_SIZES.back())
	assert_lte(PromptLook.wrapped_h(font, fit.text, PromptLook.TOUCH_W, fit.size), avail)
	assert_true(fit.text.ends_with("…"))
	assert_true(long_text.begins_with(fit.text.trim_suffix("…")))

func test_info_fit_text_extreme_input_still_fits():
	var font := ThemeDB.fallback_font
	var t := ""
	for i in 60: t += "word%d " % i
	var avail := PromptLook.info_avail(true)
	var fit := PromptLook.fit_text(font, t, PromptLook.TOUCH_W, avail, PromptLook.TOUCH_INFO_SIZES)
	assert_lte(PromptLook.wrapped_h(font, fit.text, PromptLook.TOUCH_W, fit.size), avail)
	assert_gte(fit.size, 16)

func test_desktop_long_info_is_not_shortened():
	var font := ThemeDB.fallback_font
	var long_text := "Overcharge Forge and tonic machines are online. Hold USE on a barricade to rebuild it, and keep moving: the horde always finds a slow target."
	var fit := PromptLook.fit_text(font, long_text, PromptLook.INFO_W, PromptLook.info_avail(false), PromptLook.INFO_SIZES)
	assert_eq(fit.text, long_text)
	assert_gte(fit.size, 17)

func test_downed_fill_and_totals():
	assert_eq(LastStandLook.total(true), LastStand.SELF_REVIVE)
	assert_eq(LastStandLook.total(false), LastStand.BLEED_OUT)
	assert_eq(LastStandLook.fill(LastStand.BLEED_OUT, false), 1.0)
	assert_eq(LastStandLook.fill(0.0, false), 0.0)
	assert_between(LastStandLook.fill(LastStand.SELF_REVIVE * 0.5, true), 0.49, 0.51)
	assert_eq(LastStandLook.fill(99.0, true), 1.0)

func test_downed_colours_and_blink():
	LastStandLook.enabled = true
	assert_eq(LastStandLook.color(true), BannerLook.CYAN)
	assert_eq(LastStandLook.color(false), BannerLook.DANGER)
	assert_eq(LastStandLook.alpha(2.0, true, 0.3), 1.0)
	assert_eq(LastStandLook.alpha(8.0, false, 0.3), 1.0)
	for t in [0.0, 0.1, 0.2, 0.37, 0.5]:
		assert_between(LastStandLook.alpha(1.0, false, t), 0.35, 1.0)
	LastStandLook.enabled = false
	assert_eq(LastStandLook.color(false), LastStandLook.OLD_RED)
	LastStandLook.enabled = true

func test_downed_plate_sits_between_chips_and_info_line():
	var rect := LastStandLook.plate_rect(0.0, LastStandLook.LABEL_Y)
	assert_gt(rect.position.y, PowerBarLook.bars_bottom_y())
	assert_lte(rect.end.y, PromptLook.INFO_TOP_Y)
	var bar := LastStandLook.bar_rect(0.0, LastStandLook.LABEL_Y)
	assert_true(rect.encloses(bar.grow(2.0)))

func test_downed_touch_plate_fits_the_centre_band():
	var span := PromptLook.touch_plate_span()
	assert_lte(PromptLook.TOUCH_W + PromptLook.PAD.x * 2.0, span.y - span.x + 0.01)
	assert_lt(LastStandLook.TOUCH_BAR_W, PromptLook.TOUCH_W + PromptLook.PAD.x * 2.0)

func test_manual_mentions_downed_plate_and_touch_hints():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("a plate with a draining bar shows how long you have left"))
	assert_true(src.contains("shortened instead of shrunk"))
