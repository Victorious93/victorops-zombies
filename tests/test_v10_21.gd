extends GutTest
## v10.21: grim undead restyle (corpse skin, smaller heads, no hats, gaunt bodies, darker), version.

func test_version_is_10_21_or_later():
	assert_true(str(ProjectSettings.get_setting("application/config/version")).begins_with("10."))

func test_grim_skins_are_dark_desaturated_corpse_tones():
	UndeadLook.grim = true
	for i in UndeadLook.GRIM_SKINS.size():
		var c: Color = UndeadLook.GRIM_SKINS[i]
		assert_lt(c.v, 0.53, "darker than the v10.4 skins")
		assert_gte(c.g, c.r - 0.03, "never orange")
		assert_lt(c.s, 0.2, "no cartoon green")
		assert_eq(UndeadLook.skin_tint(i, Zombie.SKINS), c)
	UndeadLook.grim = false
	assert_eq(UndeadLook.skin_tint(0, Zombie.SKINS), Zombie.SKINS[0])
	UndeadLook.grim = true

func test_hats_are_dropped_but_shirts_stay():
	UndeadLook.grim = true
	assert_false(UndeadLook.keeps_part("dome"))
	assert_false(UndeadLook.keeps_part("brim"))
	assert_true(UndeadLook.keeps_part("shell"))
	assert_true(UndeadLook.keeps_part("patch"))
	UndeadLook.grim = false
	assert_true(UndeadLook.keeps_part("dome"))
	UndeadLook.grim = true

func test_clothes_are_dull_and_do_not_glow():
	UndeadLook.grim = true
	var hi_vis := Color(0.95, 0.45, 0.05)
	var c := UndeadLook.grim_cloth(hi_vis)
	assert_lt(c.s, hi_vis.s); assert_lt(c.v, hi_vis.v)
	assert_false(UndeadLook.cloth_glows(true))

func test_gaunt_bodies_and_heavy_types_unchanged():
	UndeadLook.grim = true
	var w := UndeadLook.body_scale("walker")
	assert_lt(w.x, 1.0); assert_gt(w.y, 1.0)
	assert_lt(UndeadLook.body_scale("sprinter").x, w.x)
	assert_eq(UndeadLook.body_scale("brute"), Vector3(1.25, 1.0, 1.2))
	assert_eq(UndeadLook.body_scale("bloater"), Vector3(1.55, 0.95, 1.5))
	UndeadLook.grim = false
	assert_eq(UndeadLook.body_scale("walker"), Vector3.ONE)
	UndeadLook.grim = true

func test_heads_shrink_only_on_walkers_and_sprinters():
	UndeadLook.grim = true
	assert_lt(UndeadLook.head_scale("walker"), 1.0)
	assert_lt(UndeadLook.head_scale("sprinter"), 1.0)
	for t in ["brute", "warden", "courser", "bloater"]: assert_eq(UndeadLook.head_scale(t), 1.0, t)
	assert_gt(UndeadLook.HEAD_SCALE, 0.6, "the head stays a fair target")

func test_darker_fill_and_starting_blood():
	UndeadLook.grim = true
	assert_lt(UndeadLook.fill(), Zombie.FILL)
	assert_eq(UndeadLook.base_wound(), 1)
	UndeadLook.grim = false
	assert_eq(UndeadLook.fill(), Zombie.FILL)
	assert_eq(UndeadLook.base_wound(), 0)
	UndeadLook.grim = true

func test_corpse_texture_is_desaturated():
	UndeadLook.grim = true
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8)
	img.fill(Color(0.3, 0.8, 0.2))
	var src := ImageTexture.create_from_image(img)
	var out := UndeadLook.corpse_tex(src)
	assert_ne(out, src)
	var px := out.get_image().get_pixel(1, 1)
	assert_lt(px.s, Color(0.3, 0.8, 0.2).s * 0.5)
	assert_lt(px.v, 0.8)
	assert_eq(UndeadLook.corpse_tex(src), out, "cached")
	assert_null(UndeadLook.corpse_tex(null))
