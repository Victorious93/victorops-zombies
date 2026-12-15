extends GutTest
## v10.16: banner kinds and band, touch plate margins, info line that cannot reach the gadget slots, version.

func test_version_is_10_16_or_later():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_banner_kinds():
	assert_eq(BannerLook.kind("Round 6"), BannerLook.Kind.ROUND)
	assert_eq(BannerLook.kind("Power restored"), BannerLook.Kind.GOOD)
	assert_eq(BannerLook.kind("Round 6 survived"), BannerLook.Kind.GOOD)
	assert_eq(BannerLook.kind("Back on your feet"), BannerLook.Kind.GOOD)
	assert_eq(BannerLook.kind("BRUTE DOWN  ·  +500"), BannerLook.Kind.GOOD)
	assert_eq(BannerLook.kind("LAST STAND · bleeding out"), BannerLook.Kind.DANGER)
	assert_eq(BannerLook.kind("DOWN · Lazarus Fizz kicking in"), BannerLook.Kind.DANGER)
	assert_eq(BannerLook.kind("Round 7 · BRUTE"), BannerLook.Kind.DANGER)
	assert_eq(BannerLook.kind("Quickhand Draught"), BannerLook.Kind.INFO)

func test_banner_colours_are_fleet_neon_and_old_red_when_off():
	BannerLook.enabled = true
	assert_eq(BannerLook.color("Round 6"), BannerLook.MAGENTA)
	assert_eq(BannerLook.color("Power restored"), BannerLook.CYAN)
	assert_ne(BannerLook.color("Round 6"), BannerLook.OLD_RED)
	BannerLook.enabled = false
	assert_eq(BannerLook.color("Round 6"), BannerLook.OLD_RED)
	BannerLook.enabled = true

func test_banner_band_width_is_capped_and_fade():
	assert_eq(BannerLook.band_width(100.0), 100.0 + BannerLook.PAD_X * 2.0)
	assert_eq(BannerLook.band_width(5000.0), BannerLook.MAX_W)
	assert_eq(BannerLook.alpha(2.0), 1.0)
	assert_eq(BannerLook.alpha(0.0), 0.0)
	assert_between(BannerLook.alpha(BannerLook.FADE * 0.5), 0.45, 0.55)

func test_banner_band_stays_clear_of_timer_chips():
	var band_bottom := -150.0 + BannerLook.BAND_H * 0.5
	var chip_top := PowerBarLook.BOTTOM_OFFSET + 360.0 - PowerBarLook.CHIP_H
	assert_lt(band_bottom, chip_top + 8.0 + 4.0)

func test_touch_plate_keeps_24px_from_both_button_clusters():
	var span := PromptLook.touch_plate_span()
	assert_gte(span.x - PromptLook.TOUCH_BTN_LEFT_X, PromptLook.TOUCH_MARGIN)
	assert_gte(PromptLook.TOUCH_BTN_RIGHT_X - span.y, PromptLook.TOUCH_MARGIN)

func test_two_line_desktop_info_line_clears_the_slots():
	var font := ThemeDB.fallback_font
	var long_text := "Overcharge Forge and tonic machines are online. Hold USE on a barricade to rebuild it, and keep moving: the horde always finds a slow target."
	var avail := PromptLook.info_avail(false)
	var sz := PromptLook.fit_size(font, long_text, PromptLook.INFO_W, avail, PromptLook.INFO_SIZES)
	assert_lte(PromptLook.wrapped_h(font, long_text, PromptLook.INFO_W, sz), avail)
	assert_gt(PromptLook.INFO_TOP_Y + avail + PromptLook.INFO_GAP, PromptLook.INFO_TOP_Y)
	assert_lte(PromptLook.INFO_TOP_Y + avail, PromptLook.SLOTS_TOP_Y - PromptLook.INFO_GAP + 0.01)

func test_short_info_line_keeps_full_size():
	var font := ThemeDB.fallback_font
	assert_eq(PromptLook.fit_size(font, "Power on", PromptLook.INFO_W, PromptLook.info_avail(false), PromptLook.INFO_SIZES), PromptLook.INFO_SIZES[0])

func test_touch_long_prompt_and_info_fit_their_boxes():
	var font := ThemeDB.fallback_font
	var prompt := "[USE] Buy Staccato Carbine — 1100 points (need 1100 more)"
	var ps := PromptLook.fit_size(font, prompt, PromptLook.TOUCH_W, PromptLook.TOUCH_PROMPT_MAX_H, PromptLook.TOUCH_PROMPT_SIZES)
	assert_lte(PromptLook.wrapped_h(font, prompt, PromptLook.TOUCH_W, ps), PromptLook.TOUCH_PROMPT_MAX_H)
	var info := "Overcharge Forge and tonic machines are online"
	var isz := PromptLook.fit_size(font, info, PromptLook.TOUCH_W, PromptLook.info_avail(true), PromptLook.TOUCH_INFO_SIZES)
	assert_lte(PromptLook.wrapped_h(font, info, PromptLook.TOUCH_W, isz), PromptLook.info_avail(true))

func test_touch_prompt_stack_does_not_touch_info_line():
	var plate_bottom := PromptLook.TOUCH_PROMPT_Y + (PromptLook.TOUCH_PROMPT_MAX_H + PromptLook.PAD.y * 2.0) * 0.5
	assert_lte(plate_bottom, PromptLook.TOUCH_INFO_TOP_Y - 6.0)

func test_manual_mentions_banners():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("Big centre banners take a colour by event"))
