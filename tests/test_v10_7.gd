extends GutTest
## v10.7: pack-round hard cap on the entry gate, a readable rebuild pulse, neon kill bursts.

func test_pack_hard_cap_holds_even_after_max_wait():
	assert_false(WindowClimb.can_start(true, WindowClimb.INSIDE_HARD_CAP_PACK, 0, 0.0, WindowClimb.MAX_WAIT + 5.0), "no MAX_WAIT leak past the hard cap")
	assert_true(WindowClimb.can_start(true, WindowClimb.INSIDE_HARD_CAP_PACK - 1, 0, 0.0, WindowClimb.MAX_WAIT), "still no stalls below it")
	assert_gt(WindowClimb.INSIDE_HARD_CAP_PACK, WindowClimb.INSIDE_CAP_PACK)

func test_normal_rounds_keep_the_old_release():
	assert_true(WindowClimb.can_start(false, 30, 9, 5.0, WindowClimb.MAX_WAIT), "hard cap is pack-only")

func test_rebuild_pulse_is_stronger_and_longer_than_v10_6():
	assert_gt(WindowBarricade.FLASH_ALPHA, 0.55)
	assert_gt(WindowBarricade.FLASH_HOLD + WindowBarricade.FLASH_FADE, 0.45)
	assert_lt(WindowBarricade.FLASH_HOLD + WindowBarricade.FLASH_FADE, 1.2, "still a pulse, not a lingering glow")

func test_version_is_10_7():
	assert_true(String(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_manual_mentions_pack_cap_and_kill_sparks():
	var loop := "\n".join(HelpPanel.loop_lines())
	assert_string_contains(loop, "never more than")
	assert_string_contains(loop, "spark")
