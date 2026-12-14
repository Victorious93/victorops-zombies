extends GutTest
## v10.10: power-up pillar numbers, generic neon pop, capture isolation, toggles, version.

func test_version_is_10_10():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_beam_alpha_ramps_and_holds():
	assert_eq(DropLook.beam_alpha(0.0), 0.0)
	assert_almost_eq(DropLook.beam_alpha(DropLook.BEAM_FADE_IN * 0.5), DropLook.BEAM_ALPHA * 0.5, 0.001)
	assert_eq(DropLook.beam_alpha(30.0), DropLook.BEAM_ALPHA)

func test_beam_height_rises_and_caps():
	assert_eq(DropLook.beam_height(0.0), 0.0)
	assert_gt(DropLook.beam_height(0.2), 0.0)
	assert_lt(DropLook.beam_height(0.2), DropLook.beam_height(0.4))
	assert_eq(DropLook.beam_height(5.0), DropLook.BEAM_HEIGHT)

func test_toggles_default_on():
	assert_true(DropLook.enabled)
	assert_true(Fx.kill_flash_on)
	assert_true(WindowBarricade.light_pop_on)

func test_kill_flash_toggle_skips_pop():
	var fx := Fx.new(); add_child_autofree(fx)
	Fx.kill_flash_on = false
	var n: int = fx.kills_pop
	fx.kill_pop(Vector3.ZERO, true)
	Fx.kill_flash_on = true
	assert_eq(fx.kills_pop, n)

func test_clear_transients_removes_pops():
	var fx := Fx.new(); add_child_autofree(fx)
	fx.pop(Vector3.ZERO, Color.CYAN, 2.0); fx.pop(Vector3.ONE, Color.MAGENTA, 2.0)
	assert_gte(fx.clear_transients(), 2)

func test_pickup_burst_adds_a_pop():
	var fx := Fx.new(); add_child_autofree(fx)
	fx.pickup_burst(Vector3.ZERO, Color(0.2, 0.8, 1.0))
	assert_gte(get_tree().get_nodes_in_group("fx_pop").size(), 1)

func test_manual_mentions_pillar():
	var src := FileAccess.get_file_as_string("res://scripts/game/help_panel.gd")
	assert_true(src.contains("pillar of light"))
