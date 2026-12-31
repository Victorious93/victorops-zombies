extends GutTest
## v10.41: a health bar you can see, and health that climbs back slowly once you are clear of zombies.

func test_health_comes_back_over_several_seconds():
	var full := 100.0 / Player.REGEN_RATE
	assert_between(full, 5.0, 10.0, "0 to 100 takes a few seconds, not a jump")
	assert_lte(Player.REGEN_DELAY, 4.0)

func test_bar_colour_says_healing_and_low():
	var normal := Hud.health_colour(0.9, false, 0.0)
	assert_eq(normal, Hud.HEALTH_COL)
	assert_true(Hud.health_colour(0.5, true, 0.0).g > normal.g + 0.2, "green while healing")
	assert_ne(Hud.health_colour(0.2, false, 0.3), normal, "low health pulses")

func test_bar_is_bigger_than_v10_40():
	var h := Hud.new()
	add_child_autofree(h)
	h.set_process(false)
	assert_gte(h.health_bar.size.x, 300.0); assert_gte(h.health_bar.size.y, 24.0)

func test_version_is_10_41():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.42.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=52"))

func test_prompt_splits_into_action_and_price():
	assert_eq(PromptLook.split("Buy Rifle — 1400 points"), PackedStringArray(["Buy Rifle", "1400 points"]))
	assert_eq(PromptLook.split("Open General Store — 1000 points (need 600 more)"), PackedStringArray(["Open General Store", "1000 points (need 600 more)"]))
	assert_eq(PromptLook.split("Hold to crank the generator  2/4"), PackedStringArray(["Hold to crank the generator", "2/4"]))
	assert_eq(PromptLook.split("Pick up Ray Gun"), PackedStringArray(["Pick up Ray Gun", ""]))

func test_each_action_gets_its_icon():
	assert_eq(PromptLook.kind("Hold to rebuild barricade (+10 points)"), "board")
	assert_eq(PromptLook.kind("Open General Store — 1000 points"), "door")
	assert_eq(PromptLook.kind("Hold to crank the generator  0/4"), "power")
	assert_eq(PromptLook.kind("Buy Rifle — 1400 points"), "buy")
	assert_eq(PromptLook.kind("Pick up Ray Gun"), "pick")
	for k in ActionIcons.KINDS: assert_true(k in ["board", "door", "buy", "power", "revive", "pick", "use"])
