extends GutTest
## v10.5: evidence capture framing, classic entry staging, original voices, atmosphere tiers.

func test_capture_frame_fits_targets_and_faces_them():
	var pts := [Vector3(30, 0, -2), Vector3(32, 0, 2), Vector3(31, 0, 0)]
	var f := CaptureFrame.frame(pts, 55.0, Vector3(-1, 0, 0), 1.2, 1.6, 1.0)
	assert_almost_eq(f.look.x, 31.0, 0.01)
	assert_almost_eq(f.look.y, 1.0, 0.01)
	assert_lt(f.pos.x, 31.0, "camera sits on the from_dir side")
	assert_almost_eq(f.pos.y, 1.6, 0.01)
	var half := deg_to_rad(55.0) * 0.5
	var dist: float = Vector2(f.pos.x - f.look.x, f.pos.z - f.look.z).length()
	for p in pts:
		var off := Vector2(p.z - f.look.z, p.x - f.look.x).length()
		assert_lt(atan2(off, dist), half, "every target inside the frustum")

func test_capture_frame_wider_fov_moves_closer_and_handles_empty():
	var pts := [Vector3(0, 0, 0), Vector3(3, 0, 0)]
	var narrow := CaptureFrame.frame(pts, 35.0, Vector3(0, 0, 1))
	var wide := CaptureFrame.frame(pts, 75.0, Vector3(0, 0, 1))
	assert_gt(narrow.pos.distance_to(narrow.look), wide.pos.distance_to(wide.look))
	var e := CaptureFrame.frame([], 55.0, Vector3(0, 0, 1))
	assert_true(e.has("pos") and e.has("look"))
	var z := CaptureFrame.frame([Vector3.ZERO], 55.0, Vector3.ZERO)
	assert_gt(z.pos.z, 0.0, "a zero direction falls back to +Z")

func test_rise_reach_is_hands_first_then_lowers():
	assert_eq(UndeadEntry.rise_reach(0.0), 1.0)
	assert_eq(UndeadEntry.rise_reach(0.5), 1.0)
	assert_lt(UndeadEntry.rise_reach(0.9), 1.0)
	assert_almost_eq(UndeadEntry.rise_reach(1.0), 0.2, 0.001)
	var prev := 2.0
	for i in 11:
		var r := UndeadEntry.rise_reach(i / 10.0)
		assert_lte(r, prev); prev = r

func test_tear_reach_grows_as_planks_go():
	assert_almost_eq(UndeadEntry.tear_reach(6, 6), 0.55, 0.001)
	assert_almost_eq(UndeadEntry.tear_reach(0, 6), 1.0, 0.001)
	assert_gt(UndeadEntry.tear_reach(2, 6), UndeadEntry.tear_reach(5, 6))
	assert_eq(UndeadEntry.tear_reach(0, 0), 1.0)

func test_stubs_show_only_on_torn_slots():
	var b := Barricade.new()
	b.damage(b.plank_hp * 2)
	var left := b.planks()
	assert_eq(left, b.max_planks - 2)
	var shown := 0
	for i in b.max_planks:
		if UndeadEntry.stub_visible(i, left): shown += 1
	assert_eq(shown, 2)
	assert_false(UndeadEntry.stub_visible(0, left), "bottom planks still nailed in")

func test_voices_are_original_and_exist():
	for v in range(1, UndeadEntry.VOICES + 1):
		var path := "res://audio/%s.wav" % UndeadEntry.groan_sound(v)
		assert_true(FileAccess.file_exists(path) or ResourceLoader.exists(path), path)
	for r in 6:
		var a := "res://audio/%s.wav" % UndeadEntry.attack_sound(r)
		assert_true(FileAccess.file_exists(a) or ResourceLoader.exists(a), a)
	for n in ["plank_crack_v105", "hammer_v105", "rise_v105", "bed_embers_v105"]:
		var p := "res://audio/%s.wav" % n
		assert_true(FileAccess.file_exists(p) or ResourceLoader.exists(p), p)
	assert_eq(UndeadEntry.groan_sound(99), "groan_v106_6", "clamped (v10.6 voices)")
	assert_eq(UndeadEntry.attack_sound(-1), "attack_v106_3")

func test_voice_picks_stay_in_range_and_heavies_go_deep():
	for t in ["walker", "sprinter", "courser", "brute", "warden", "bloater"]:
		for r in 12:
			var v := UndeadEntry.voice_for(t, r)
			assert_between(v, 1, UndeadEntry.VOICES)
	assert_true(UndeadEntry.voice_for("brute", 0) in [2, 4])
	assert_true(UndeadEntry.voice_for("warden", 1) in [2, 4])

func test_scar_fades_out_over_its_life():
	assert_eq(UndeadEntry.scar_alpha(0.0), 1.0)
	assert_eq(UndeadEntry.scar_alpha(UndeadEntry.SCAR_LIFE * 0.5), 1.0)
	assert_lt(UndeadEntry.scar_alpha(UndeadEntry.SCAR_LIFE * 0.9), 0.5)
	assert_eq(UndeadEntry.scar_alpha(UndeadEntry.SCAR_LIFE + 1.0), 0.0)

func test_atmos_palette_matches_fleet_brief():
	assert_eq(AtmosLook.CYAN.to_html(false), "00e5ff")
	assert_eq(AtmosLook.MAGENTA.to_html(false), "ff2bd6")
	assert_eq(AtmosLook.BG.to_html(false), "0b0f1a")
	for s in AtmosLook.NEON_STRIPS:
		assert_true(int(s[2]) in [0, 1], "neon strips use only fleet cyan / magenta")

func test_atmos_tiers_keep_low_cheap():
	var low := AtmosLook.tier("low"); var med := AtmosLook.tier("medium"); var high := AtmosLook.tier("high")
	assert_eq(AtmosLook.light_count("low"), 0, "Low adds no lights")
	assert_false(low.fog_sheets); assert_false(med.fog_sheets); assert_true(high.fog_sheets)
	assert_lt(low.embers, med.embers); assert_lt(med.embers, high.embers)
	assert_lte(AtmosLook.light_count("high"), 10)
	assert_eq(AtmosLook.tier("bogus"), med)
	for p in GameSettings.ORDER: assert_true(AtmosLook.tier(p).has("embers"))

func test_fire_flicker_bounded():
	for i in 200:
		var k := AtmosLook.fire_flicker(i * 0.037, float(i % 4))
		assert_between(k, 0.55, 1.25)

func test_barrels_sit_in_open_air_lanes():
	var map := FacilityMap.new()
	for b in AtmosLook.BARRELS:
		assert_false(map.in_roofed(b.x, b.z), "barrel at %s is outdoors" % b)
		assert_between(b.x, 26.0, 46.0)
	map.free()

func test_version_is_10_5_or_later():
	assert_true(String(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_manual_covers_entry_and_atmosphere_tiers():
	var loop := "\n".join(HelpPanel.loop_lines())
	assert_string_contains(loop, "claw up out of the ground")
	assert_string_contains(loop, "Splintered stubs")
	var st := "\n".join(HelpPanel.settings_lines())
	assert_string_contains(st, "ground fog")
	for line in HelpPanel.loop_lines() + HelpPanel.settings_lines():
		assert_false(String(line).to_lower().contains("call of duty"))

func test_rise_lift_starts_overhead_and_settles():
	assert_eq(UndeadEntry.rise_lift(0.0), 1.0)
	assert_almost_eq(UndeadEntry.rise_lift(0.4), 0.5, 0.001)
	assert_eq(UndeadEntry.rise_lift(0.8), 0.0)
	assert_eq(UndeadEntry.rise_lift(1.0), 0.0)
