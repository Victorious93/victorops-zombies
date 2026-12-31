extends GutTest
## v10.42 (owner, 2026-12-30): zombies come in through upstairs windows too, and the power is no longer next to the
## first room: you pull a main breaker lever in Hollis Auto Repair.

func test_upstairs_windows_are_open_from_the_start():
	var f := Facility.new()
	var w := f.active_windows()
	assert_true(w.has("w_up_n") and w.has("w_up_w"), "both upstairs windows are live in round 1")

func test_objective_points_to_the_breaker():
	var f := Facility.new(); var e := Economy.new(5000)
	assert_eq(f.buy_door("north", e), "")
	assert_string_contains(f.objective(), "Hollis Auto Repair")
	assert_eq(f.buy_door("cold", e), "")
	assert_string_contains(f.objective(), "pull the main breaker")

func test_breaker_prompt_gets_the_power_icon():
	assert_eq(PromptLook.kind("Hold to pull the main breaker  0/4"), "power")

func test_breaker_is_far_from_the_first_room():
	assert_gt(Vector2(FacilityMap.BREAKER_AT.x, FacilityMap.BREAKER_AT.z).length(), 20.0)

func test_version_is_10_42():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.42.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=52"))

func test_bot_buys_armour_once_health_heals_slowly():
	assert_eq(BotDriver.want_armor(0.0, 5000, 2), "", "not before round 3")
	assert_eq(BotDriver.want_armor(0.0, 5000, 3), "medium")
	assert_eq(BotDriver.want_armor(0.0, int(ArmorState.PACKS.light.cost) + BotDriver.ARMOR_SPARE, 5), "light")
	assert_eq(BotDriver.want_armor(0.0, 900, 5), "", "keeps points for ammo")
	assert_eq(BotDriver.want_armor(60.0, 5000, 5), "", "still has armour")
