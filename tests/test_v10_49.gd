extends GutTest
## v10.49: reworked gun sounds. Blast-wave gunshots from tools/gen_audio_v49.py replace the v10.19 ones, and the
## reload and action clicks are cut from the recorded Meta pack (tools/import_meta_sounds.py).

const RELOAD_KEYS := ["mag_release", "mag_out", "mag_out_v6", "mag_in", "mag_in_v6", "rack", "bolt", "bolt_v6"]

func test_every_gun_model_plays_the_new_shots():
	assert_eq(ShotSounds.GENERATION, 49)
	for model in ShotSounds.NEW:
		var ids := ShotSounds.ids(model)
		assert_eq(ids.size(), ShotSounds.VARIANTS, model)
		for id in ids:
			assert_true(id.begins_with("shot_%s_v49_" % model), id)
			assert_true(ResourceLoader.exists("res://audio/%s.wav" % id), id)

func test_old_shot_set_is_gone():
	for model in ShotSounds.NEW:
		assert_false(ResourceLoader.exists("res://audio/shot_%s_v19_1.wav" % model), model)

func test_shots_fit_the_fire_rate():
	# an automatic gun's shot rings out under its tail, so keep the tails in check
	for model in ShotSounds.NEW:
		for id in ShotSounds.ids(model):
			var s := load("res://audio/%s.wav" % id) as AudioStreamWAV
			assert_not_null(s, id)
			assert_lt(s.get_length(), 1.6, id)
			assert_gt(s.get_length(), 0.3, id)
	assert_lt((load("res://audio/shot_smg_v49_1.wav") as AudioStreamWAV).get_length(), 0.6, "SMG tail stays short")

func test_reload_clicks_are_short_and_present():
	for k in RELOAD_KEYS:
		var s := load("res://audio/%s.wav" % k) as AudioStreamWAV
		assert_not_null(s, k)
		assert_lt(s.get_length(), 0.5, k + " must end before the next reload beat")

func test_the_toggle_still_reaches_the_old_single_sounds():
	ShotSounds.enabled = false
	assert_eq(ShotSounds.pick("pistol", 0), "shot_pistol")
	ShotSounds.enabled = true
	assert_true(ShotSounds.pick("rifle", 7).begins_with("shot_rifle_v49_"))
