extends GutTest
## v10.2 combat graphics pass: CombatLook curves and promises (muzzle, impacts, lamps, stations, Low).

func _lum(c: Color) -> float: return 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b

func test_muzzle_flash_is_a_short_burst() -> void:
	assert_gt(CombatLook.FLASH_SIZE.x, CombatLook.FLASH_SIZE.y, "elongated, not a flat coin")
	assert_gt(CombatLook.FLASH_STREAK.x, CombatLook.FLASH_CORE.x)
	assert_lt(CombatLook.FLASH_TIME, 0.12, "gone before the next pistol shot at 0.12 s")
	assert_gt(CombatLook.FLASH_TIME, CombatLook.FLASH_FLICKER)
	assert_lt(CombatLook.FLASH_FLICKER_KEEP, 0.55)
	assert_gte(CombatLook.flash_energy(0.0), CombatLook.FLASH_ENERGY_MIN)
	assert_lte(CombatLook.flash_energy(9.0), CombatLook.FLASH_ENERGY_MAX)
	assert_gt(CombatLook.flash_energy(1.0), CombatLook.flash_energy(0.0))

func test_impact_budget_scales_and_has_a_floor() -> void:
	assert_gt(CombatLook.spark_count(true, 1.0), CombatLook.spark_count(false, 1.0))
	assert_gt(CombatLook.dust_count(true, 1.0), CombatLook.dust_count(false, 1.0))
	assert_gte(CombatLook.spark_count(false, 0.4), 3, "Low still shows sparks")
	assert_gte(CombatLook.dust_count(false, 0.4), 2, "Low still shows dust")
	assert_eq(CombatLook.spark_count(false, 0.0), CombatLook.spark_count(false, 0.25), "clamped floor")
	assert_lt(CombatLook.IMPACT_FLASH_TIME, 0.15)
	assert_gt(CombatLook.HOLE_SIZE_MIN, 0.06)
	assert_gt(CombatLook.HOLE_HEAVY, 1.0)

func test_lamps_are_warm_amber() -> void:
	var o := CombatLook.LAMP_WARM
	var i := CombatLook.LAMP_WARM_INDOOR
	assert_gt(o.r, o.g)
	assert_gt(o.g, o.b + 0.2, "outdoor sodium, not white or cool")
	assert_gt(i.g, i.b)
	assert_gt(_lum(i), _lum(o) * 0.9, "indoor stays readable")
	assert_gt(CombatLook.LAMP_ENERGY_MAIN, CombatLook.LAMP_ENERGY_EXTRA)
	assert_gt(CombatLook.POOL_FRACTION, FacilityMap.POOL_FRACTION, "v10.2 pools reach further than v10.1")
	assert_gt(FacilityMap.POOL_STRENGTH, 0.8)
	assert_lt(FacilityMap.POOL_STRENGTH, 1.0, "the pinned strength is unchanged; Low uses a separate boost")

func test_pool_tint_is_warmer_and_boosts_when_glow_is_off() -> void:
	var src := Color(1.0, 0.86, 0.66)
	var hi := CombatLook.pool_tint(src, true)
	var lo := CombatLook.pool_tint(src, false)
	assert_gt(hi.r, hi.b, "warm pool, not a blue disc")
	assert_gt(lo.r, hi.r, "Low (no glow) lifts the card so the pool still reads")
	assert_gt(CombatLook.POOL_BOOST_LOW, 1.2)
	assert_lt(CombatLook.POOL_BOOST_LOW, 1.6, "not blown out")

func test_flicker_is_mostly_steady_with_a_rare_dip() -> void:
	assert_lt(CombatLook.FLICKER_DIP_CHANCE, 0.2, "not a strobe")
	assert_gt(CombatLook.flicker_mul(false, 0.0), 0.9)
	assert_lt(CombatLook.flicker_mul(false, 1.0), 1.08)
	assert_lt(CombatLook.flicker_mul(true, 1.0), 0.9)
	assert_gt(CombatLook.flicker_mul(true, 0.0), 0.5, "a dip dims, it does not black out")
	assert_gt(CombatLook.FLICKER_STEADY_WAIT.x, CombatLook.FLICKER_DIP_WAIT.y)

func test_crate_idle_glow_breathes() -> void:
	assert_gt(CombatLook.crate_idle_energy(0.0), 1.0)
	var lo := 99.0; var hi := -1.0
	for i in 40:
		var v := CombatLook.crate_idle_energy(i / 20.0)
		lo = minf(lo, v); hi = maxf(hi, v)
	assert_gt(hi - lo, 0.5, "a visible pulse")
	assert_lt(hi, 3.0, "idle stays calmer than the reveal flash")
	assert_gt(CombatLook.crate_emblem(0.25), CombatLook.CRATE_EMBLEM_BASE - 0.01)
	assert_almost_eq(CombatLook.crate_idle_energy(0.0), CombatLook.crate_idle_energy(1.0 / CombatLook.CRATE_IDLE_RATE), 0.001)

func test_forge_pulse_is_calmer_idle_and_livelier_while_working() -> void:
	var idle := CombatLook.forge_pulse(0.4, false)
	var work := CombatLook.forge_pulse(0.4, true)
	assert_gt(idle, 0.9)
	assert_lt(idle, 1.4)
	assert_gt(work, idle)
	assert_lt(work, 2.0)
	assert_gt(CombatLook.FORGE_LIGHT_ENERGY, 1.0)
	assert_gt(CombatLook.FORGE_LIGHT_RANGE, 5.0)

func test_hit_flash_is_brief_and_does_not_replace_stagger_rules() -> void:
	assert_gt(CombatLook.HIT_FLASH_TIME, 0.06)
	assert_lt(CombatLook.HIT_FLASH_TIME, 0.2, "visual only, not a long freeze")
	# HitReact stagger times are unchanged — this pass must not retune gameplay.
	assert_eq(HitReact.stagger_time(HitReact.Kind.FLINCH), 0.12)
	assert_eq(HitReact.stagger_time(HitReact.Kind.STUMBLE), 0.55)

func test_skins_gain_variety_without_going_orange() -> void:
	assert_gte(Zombie.SKINS.size(), 6)
	var src := StandardMaterial3D.new()
	for i in Zombie.SKINS.size():
		var c: Color = Zombie.SKINS[i]
		assert_true(c.g >= c.r - 0.03, "skin %d stays grey-green (g %.2f r %.2f)" % [i, c.g, c.r])
		var m := Zombie._skin_mat(src, "walker", i)
		assert_gt(m.albedo_color.get_luminance(), 0.42, "skin %d still readable" % i)
		assert_false(m.rim_enabled)
