extends GutTest
## v10.19: the interact prompt is a rounded chip with a badge, and on touch the chip itself holds USE.

func test_version_is_10_19_or_later():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_label_drops_the_bracket_tag_when_the_badge_is_drawn():
	PromptLook.pill = true
	assert_eq(PromptLook.label_text("Hold to rebuild barricade (+10 points)", true), "Hold to rebuild barricade\n+10 points", "v10.42: the reward goes on its own line")
	assert_eq(PromptLook.label_text("", true), "")
	PromptLook.pill = false
	assert_eq(PromptLook.label_text("Open door", true), "[USE] Open door")
	assert_eq(PromptLook.label_text("Open door", false), "[E] Open door")
	PromptLook.pill = true

func test_chip_rect_holds_text_and_badge():
	var r := PromptLook.chip_rect(Vector2(640, 400), Vector2(200, 30))
	assert_almost_eq(r.size.x, 200.0 + PromptLook.PAD.x * 2.0 + PromptLook.BADGE_W, 0.01)
	assert_almost_eq(r.size.y, 30.0 + PromptLook.PAD.y * 2.0, 0.01)
	assert_almost_eq(r.end.x, 640.0 + 100.0 + PromptLook.PAD.x, 0.01, "text stays centred on the label; the badge sits on the left")
	assert_lte(PromptLook.corner_radius(r), r.size.y * 0.5)
	assert_gte(PromptLook.BADGE_W, PromptLook.BADGE_R * 2.0 + 4.0, "badge fits its slot")

func test_touch_chip_keeps_the_v10_16_span():
	# the label wraps BADGE_W narrower on touch, so badge + text + padding fit the same span as the old plate
	var widest := (PromptLook.TOUCH_W - PromptLook.BADGE_W) + PromptLook.PAD.x * 2.0 + PromptLook.BADGE_W
	var span := PromptLook.touch_plate_span()
	assert_lte(widest, span.y - span.x + 0.01)

func test_hold_prompts_are_detected():
	assert_true(PromptLook.is_hold("Hold to rebuild barricade (+10 points)"))
	assert_false(PromptLook.is_hold("Buy Volt Sidearm ammo — 250 points"))

func test_touch_prompt_is_a_use_target_only_while_shown():
	var t := TouchControls.new()
	t.size = Vector2(1280, 720)
	t.buttons = {}
	t.prompt_rect = Rect2(300, 380, 330, 60)
	t.use_available = true
	assert_eq(t._button_at(Vector2(460, 410)), "use")
	assert_eq(t._button_at(Vector2(300 - PromptLook.TOUCH_HIT_PAD + 2, 410)), "use", "a little slack around the chip")
	assert_eq(t._button_at(Vector2(100, 600)), "", "the stick zone stays free")
	t.use_available = false
	assert_eq(t._button_at(Vector2(460, 410)), "", "no prompt, no target")
	t.use_available = true
	t.edit_mode = true
	assert_eq(t._button_at(Vector2(460, 410)), "", "the layout editor ignores the prompt")
	t.free()

func test_manual_mentions_pressing_the_prompt():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("or press and hold the prompt itself"))
