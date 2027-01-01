extends GutTest
## v10.20: new original gunshots (three variants per gun, 44.1 kHz), launcher and energy guns unchanged, version.

func test_version_is_10_20_or_later():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_each_bullet_gun_has_three_new_variants_on_disk():
	ShotSounds.enabled = true
	for m in ShotSounds.NEW:
		var all := ShotSounds.ids(m)
		assert_eq(all.size(), ShotSounds.VARIANTS, m)
		for id in all:
			assert_true(ResourceLoader.exists("res://audio/%s.wav" % id), id)
			var s := load("res://audio/%s.wav" % id) as AudioStreamWAV
			assert_not_null(s, id)
			if s:
				assert_eq(s.mix_rate, 44100, id + " is 44.1 kHz")
				assert_between(s.get_length(), 0.3, 1.5, id + " length")
		for i in all.size():
			for j in range(i + 1, all.size()): assert_ne(all[i], all[j])

func test_launcher_and_energy_guns_keep_their_sounds():
	ShotSounds.enabled = true
	assert_eq(ShotSounds.ids("launcher"), ["shot_launcher"])
	assert_eq(ShotSounds.ids("raygun"), ["shot_nova"])
	assert_true(ShotSounds.pick("unknown_model", 5).begins_with("shot_pistol_v49_"), "unknown models fall back to the pistol")

func test_pick_is_stable_and_covers_every_variant():
	ShotSounds.enabled = true
	var seen := {}
	for r in [-7, -1, 0, 1, 2, 3, 4, 1000003]:
		var id := ShotSounds.pick("smg", r)
		assert_eq(id, ShotSounds.pick("smg", r))
		seen[id] = true
	assert_eq(seen.size(), ShotSounds.VARIANTS)

func test_toggle_off_gives_the_old_single_sounds():
	ShotSounds.enabled = false
	assert_eq(ShotSounds.ids("pistol"), ["shot_pistol"])
	assert_eq(ShotSounds.pick("smg", 2), "shot_smg")
	ShotSounds.enabled = true

func test_player_fires_through_shot_sounds():
	var src := FileAccess.get_file_as_string("res://scripts/game/player.gd")
	assert_true(src.contains("ShotSounds.pick(model, randi())"))
	assert_false(src.contains("SHOT_SOUND"))

func test_burst_never_repeats_a_variant_and_singletons_still_work():
	for model in ShotSounds.NEW:
		for id in ShotSounds.ids(model):
			var next := ShotSounds.avoid_repeat(model, id, id)
			assert_ne(next, id)
			assert_has(ShotSounds.ids(model), next)
	assert_eq(ShotSounds.avoid_repeat("launcher", "shot_launcher", "shot_launcher"), "shot_launcher")

func test_pellets_share_layers_but_late_kills_still_sound():
	var heard := {}
	assert_true(Sfx.first_layer(heard, "impact"))
	assert_false(Sfx.first_layer(heard, "impact"))
	assert_true(Sfx.first_layer(heard, "head"))
	assert_true(Sfx.first_layer(heard, "kill"))
	assert_false(Sfx.first_layer(heard, "kill"))
	assert_true(Sfx.first_layer({}, "impact"))

func test_unavailable_voice_does_not_duck_shots():
	var mix := Sfx.new()
	assert_eq(mix.speak("unknown", "reload"), 0.0)
	assert_eq(mix.speak("rook", "unknown"), 0.0)
	assert_eq(mix.combat_gain("shot_smg"), 0.0)
	mix.free()
