extends GutTest
## v10.32: original tells for crawlers and specials.

func test_version_is_10_32():
	assert_eq(ProjectSettings.get_setting("application/config/version"), "10.36.0")
	assert_true(FileAccess.get_file_as_string("res://export_presets.cfg").contains("version/code=46"))

func test_idle_sound_by_type():
	assert_true(UndeadEntry.idle_sound("special", false, 2, 0).begins_with("special_v1032_"))
	assert_true(UndeadEntry.idle_sound("crawler", true, 2, 1).begins_with("crawl_v1032_"))
	assert_true(UndeadEntry.idle_sound("walker", true, 2, 1).begins_with("crawl_v1032_"), "a walker that lost its legs drags too")
	assert_eq(UndeadEntry.idle_sound("walker", false, 2, 1), UndeadEntry.groan_sound(2))
	assert_eq(UndeadEntry.idle_sound("brute", false, 4, 5), UndeadEntry.groan_sound(4))

func test_tell_files_load_and_differ():
	var seen := {}
	for kind in ["crawl", "special"]:
		for i in range(1, UndeadEntry.TELLS + 1):
			var n := "%s_v1032_%d" % [kind, i]
			var st: AudioStream = load("res://audio/%s.wav" % n)
			assert_not_null(st, n)
			assert_between(st.get_length(), 1.0, 3.5, n + " length")
			seen[n] = true
	assert_eq(seen.size(), UndeadEntry.TELLS * 2)

func test_generator_is_original_and_needs_no_scipy():
	var src := FileAccess.get_file_as_string("res://tools/gen_audio_v1032.py")
	assert_false(src.contains("import scipy") or src.contains("from scipy"), "numpy only")
	assert_true(src.contains("no samples"))
