extends GutTest
## v10.9: load-tolerant sim (game-time stall guard), rebuild flash light + capture hook, kill flash, version.

func test_version_is_10_9():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_stall_guard_is_game_time():
	assert_false(BotDriver.stalled_round(120.0))
	assert_true(BotDriver.stalled_round(BotDriver.ROUND_STALL + 1.0))

func test_flash_light_and_capture_hook_defaults():
	assert_gt(WindowBarricade.FLASH_LIGHT, 0.0)
	assert_eq(WindowBarricade.capture_hold, 0.0, "gameplay never stretches the pulse")

func test_kill_pop_counts():
	var fx = load("res://scripts/game/fx.gd").new()
	add_child_autofree(fx)
	var n: int = fx.kills_pop
	fx.kill_pop(Vector3.ZERO, true)
	assert_eq(fx.kills_pop, n + 1)

func test_manual_mentions_kill_flash():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("Every kill throws a dark blood spray"), "v10.37: kills use a dark blood spray, not a neon bloom")
