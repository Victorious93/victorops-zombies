extends GutTest
## v11: boz-inspired pass. Extra guns (crate + wall), frame limit / resolution settings, diagnostics report.

# ---- extra guns
func test_extra_guns_exist_and_are_wired_everywhere() -> void:
	for id in Weapons.EXTRA_IDS:
		var w := Weapons.make(id)
		assert_not_null(w, id)
		assert_true(Weapons.ALL_IDS.has(id), id + " in ALL_IDS")
		assert_true(Weapons.WALL_PRICES.has(id), id + " has a wall price")
		assert_true(Weapons.MODELS.has(id), id + " has a model")
		assert_true(GunFeel.ADS_FOV.has(id), id + " has an ADS zoom")
		assert_gt(MysteryCrate.new().probability_of(id), 0.0, id + " rolls from the crate")

func test_extra_guns_have_distinct_names_and_ids() -> void:
	var names := {}
	for id in Weapons.ALL_IDS:
		var w := Weapons.make(id)
		assert_eq(w.id, id)
		assert_false(names.has(w.name), "duplicate name " + w.name)
		names[w.name] = true

func test_nova_is_still_the_rarest_crate_roll() -> void:
	var c := MysteryCrate.new()
	for e in c.table:
		if e[0] != "nova": assert_gt(e[1], c.table.filter(func(x): return x[0] == "nova")[0][1], e[0])

func test_crate_never_rolls_a_gun_that_is_not_a_weapon() -> void:
	var c := MysteryCrate.new(); var rng := RandomNumberGenerator.new(); rng.seed = 11
	for i in 2000: assert_not_null(Weapons.make(c.roll(rng)))

func test_crate_never_rolls_a_carried_extra_gun() -> void:
	var c := MysteryCrate.new(); var rng := RandomNumberGenerator.new(); rng.seed = 5
	for i in 500: assert_false(c.roll(rng, ["wasp", "brace", "hammer"]) in ["wasp", "brace", "hammer"])

func test_wall_prices_in_the_documented_band() -> void:
	for id in Weapons.WALL_PRICES:
		assert_between(Weapons.WALL_PRICES[id], 500, 1500, id)

func test_damage_per_second_stays_in_a_sane_band() -> void:
	# nothing new may out-DPS the Hive Reaper (annex) or be worse than the starter pistol
	var pistol := Weapons.make("sidearm"); var pistol_dps := pistol.damage * pistol.pellets / pistol.fire_interval
	var reaper := Weapons.make(Weapons.ALIEN); var reaper_dps := reaper.damage * reaper.pellets / reaper.fire_interval
	for id in Weapons.EXTRA_IDS:
		var w := Weapons.make(id); var dps := w.damage * w.pellets / w.fire_interval
		assert_gt(dps, pistol_dps, id + " beats the pistol"); assert_lt(dps, reaper_dps * 1.5, id + " stays below the annex gun")

# ---- armory / wall order
func test_wall_order_default_keeps_the_original_layout() -> void:
	assert_eq(GameSettings.wall_order("smg"), ["smg", "scatter", "rifle"])

func test_wall_order_puts_the_starter_first_with_no_duplicates() -> void:
	for id in GameSettings.STARTER_GUNS:
		var o := GameSettings.wall_order(id)
		assert_eq(o.size(), GameSettings.WALL_SPOTS); assert_eq(o[0], id)
		assert_eq(o.size(), o.duplicate().filter(func(x): return o.count(x) == 1).size(), "no duplicates for " + id)
	assert_eq(GameSettings.wall_order("nonsense")[0], "smg", "unknown starter falls back")

func test_every_armory_gun_is_sellable() -> void:
	for id in GameSettings.STARTER_GUNS:
		assert_true(Weapons.WALL_PRICES.has(id), id); assert_not_null(Weapons.make(id), id)

# ---- frame limit / resolution
func test_frame_limit_mapping() -> void:
	assert_eq(GameSettings.frame_limit_fps("60"), 60); assert_eq(GameSettings.frame_limit_fps("30"), 30)
	assert_eq(GameSettings.frame_limit_fps("auto"), 0); assert_eq(GameSettings.frame_limit_fps("garbage"), 0)

func test_render_scale_override() -> void:
	assert_almost_eq(GameSettings.render_scale(0.6, "preset"), 0.6, 1e-6)
	assert_almost_eq(GameSettings.render_scale(0.6, "100"), 1.0, 1e-6)
	assert_almost_eq(GameSettings.render_scale(1.0, "75"), 0.75, 1e-6)
	assert_almost_eq(GameSettings.render_scale(1.0, "60"), 0.6, 1e-6)
	assert_almost_eq(GameSettings.render_scale(0.75, "bogus"), 0.75, 1e-6)

func test_new_settings_round_trip_and_reject_bad_values() -> void:
	var s := GameSettings.new(); s.frame_limit = "30"; s.resolution = "75"
	var t := GameSettings.new(); t.from_dict(s.to_dict())
	assert_eq(t.frame_limit, "30"); assert_eq(t.resolution, "75")
	var u := GameSettings.new(); u.from_dict({"frame_limit": "144", "resolution": "9000"})
	assert_eq(u.frame_limit, "auto"); assert_eq(u.resolution, "preset")
	var old := GameSettings.new(); old.from_dict({})
	assert_eq(old.frame_limit, "auto", "settings saved before v11 load with the old behaviour")

# ---- frame stats + report
func test_frame_stats_empty_and_basic() -> void:
	var f := FrameStats.new()
	assert_true(f.summary().is_empty())
	for i in 100: f.record(1.0 / 60.0)
	var s := f.summary()
	assert_almost_eq(s.avg_fps, 60.0, 0.05); assert_almost_eq(s.low1_fps, 60.0, 0.05); assert_almost_eq(s.worst_ms, 16.67, 0.05)

func test_frame_stats_one_percent_low_sees_a_hitch() -> void:
	var f := FrameStats.new()
	for i in 99: f.record(1.0 / 60.0)
	f.record(0.1)
	var s := f.summary()
	assert_almost_eq(s.worst_ms, 100.0, 0.1); assert_lt(s.low1_fps, 12.0); assert_gt(s.avg_fps, 50.0)
	assert_almost_eq(s.over_60_pct, 1.0, 0.01)

func test_frame_stats_ignores_pause_gaps_and_bad_input() -> void:
	var f := FrameStats.new()
	f.record(5.0); f.record(0.0); f.record(-1.0)
	assert_eq(f.total_frames, 0); assert_true(f.summary().is_empty())

func test_frame_stats_ring_buffer_is_bounded_and_keeps_recent() -> void:
	var f := FrameStats.new()
	for i in FrameStats.MAX_SAMPLES: f.record(0.05)
	for i in FrameStats.MAX_SAMPLES: f.record(1.0 / 60.0)
	assert_eq(f.samples.size(), FrameStats.MAX_SAMPLES)
	assert_almost_eq(f.summary().avg_fps, 60.0, 0.05, "old slow frames were overwritten")

func test_report_contains_sections_and_skips_layout() -> void:
	var st := {"preset": "low", "layout": {"fire": [0.1, 0.2]}, "frame_limit": "60"}
	var r := DiagReport.build(st, {"device": "Test Phone"}, {}, "line1\nline2")
	for part in ["VICTOR ZOMBIES diagnostic report", "device: Test Phone", "preset: low", "frame_limit: 60", "no frames recorded", "line2"]:
		assert_true(r.contains(part), part)
	assert_false(r.contains("layout:"), "touch layout offsets are left out")

func test_report_log_tail_keeps_the_end() -> void:
	var lines := PackedStringArray()
	for i in 500: lines.append("l%d" % i)
	var t := DiagReport.tail_lines("\n".join(lines))
	assert_true(t.contains("l499")); assert_false(t.contains("l0\n")); assert_eq(t.split("\n").size(), DiagReport.LOG_TAIL_LINES)
	assert_eq(DiagReport.tail_lines("short"), "short")

func test_report_handles_a_missing_log() -> void:
	assert_true(DiagReport.build({}, {}, {}, "").contains("no log file available"))

func test_save_report_writes_a_file_or_reports_failure() -> void:
	var msg := Diag.save_report(GameSettings.new())
	assert_true(msg.begins_with("Saved to ") or msg.begins_with("Could not write"), msg)
