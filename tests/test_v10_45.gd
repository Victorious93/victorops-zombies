extends GutTest
## v10.45 (owner, 2026-12-30: "I cannot stand the sound effects"): footsteps, hits, gore, knife, shell casings,
## reload cloth, zombie voices and the main breaker are recorded sounds now (CC BY 4.0, credited in the game).

const RECORDED := ["step1", "step2", "step3", "land_thud", "shell1", "shell2", "thwack", "headshot_pop", "gore",
	"knife_swing", "knife_hit", "reload_cloth", "groan_v106_1", "groan_v106_2", "groan_v106_3", "groan_v106_4",
	"groan_v106_5", "groan_v106_6", "attack_v106_1", "attack_v106_2", "attack_v106_3", "lever_pull"]

func test_every_recorded_sound_loads():
	for k in RECORDED:
		var s: AudioStream = load("res://audio/%s.wav" % k)
		assert_not_null(s, k)
		if s: assert_between(s.get_length(), 0.1, 2.5, k)

func test_the_credit_is_in_the_game_and_assets():
	assert_string_contains(HelpPanel.SOUND_CREDIT, "Oculus Audio Pack 01")
	assert_string_contains(HelpPanel.SOUND_CREDIT, "CC BY 4.0")
	assert_has(HelpPanel.credit_lines(), HelpPanel.SOUND_CREDIT)
	assert_string_contains(FileAccess.get_file_as_string("res://ASSETS.md"), "Oculus Audio Pack 01")

func test_version_is_10_45():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.49.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=59"))
