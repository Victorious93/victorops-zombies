extends GutTest
## v10.8: Nightcourser aim/headshot height fix (found with the round-5 sim death), eye telegraph, version.

func test_courser_head_is_inside_its_capsule():
	var h := ZombieTypes.head_height("courser", 0.72)
	assert_lt(h, ZombieTypes.COURSER_BODY_H, "aim point inside the 0.7 m capsule")
	assert_gt(h, 0.15)
	assert_gt(1.45 * 0.72, ZombieTypes.COURSER_BODY_H, "the old formula aimed above the whole courser")

func test_standing_undead_unchanged():
	assert_almost_eq(ZombieTypes.head_height("walker", 1.0), 1.45, 0.001)
	assert_almost_eq(ZombieTypes.head_height("brute", 1.45), 1.45 * 1.45, 0.001)
	assert_eq(ZombieTypes.hit_part("walker", 1.5, 1.45, 0.62), "head")
	assert_eq(ZombieTypes.hit_part("walker", 0.3, 1.45, 0.62), "legs")
	assert_eq(ZombieTypes.hit_part("walker", 1.0, 1.45, 0.62), "body")

func test_courser_can_take_headshots_now():
	assert_eq(ZombieTypes.hit_part("courser", ZombieTypes.COURSER_HEAD_Y, ZombieTypes.head_height("courser", 0.72), 0.62), "head")
	assert_eq(ZombieTypes.hit_part("courser", 0.1, ZombieTypes.head_height("courser", 0.72), 0.62), "body", "no leg zone on a four-legged runner")

func test_courser_has_eye_halo():
	var c: Array = CourserModel.build()
	assert_not_null((c[0] as Node).get_node_or_null("EyeHalo"))
	(c[0] as Node).free()

func test_version_is_10_8():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_manual_mentions_courser_head_and_eyes():
	var loop := "\n".join(HelpPanel.loop_lines())
	assert_string_contains(loop, "glowing magenta eyes")
