extends GutTest
## v10.37: redesigned title screen. Every menu action exists, fits on screen, and routes correctly.
## The game name is drawn as text from the single Main TITLE constant.

var main

func before_each():
	main = load("res://scenes/main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(3)

func _buttons() -> Array:
	return main.menu.find_children("*", "Button", true, false)

func test_title_comes_from_one_constant():
	assert_not_null(main.menu_title)
	assert_eq(main.menu_title.text, main.TITLE, "title label renders the TITLE constant")
	assert_eq(main.TITLE, "VICTOR ZOMBIES", "name unchanged until the owner renames it")

func test_every_menu_button_exists_and_fits():
	for id in ["play", "coop", "settings", "help", "armory", "char_rook", "char_hollis"]:
		assert_true(main.menu_buttons.has(id), id + " exists")
	var vp: Rect2 = main.get_viewport().get_visible_rect()
	for id in main.menu_buttons:
		var b: Button = main.menu_buttons[id]
		assert_true(vp.grow(1.0).encloses(b.get_global_rect()), "%s fits on screen: %s in %s" % [id, b.get_global_rect(), vp])
		assert_gte(b.size.y, 56.0, id + " is thumb friendly")
	var ids: Array = main.menu_buttons.keys()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: Rect2 = main.menu_buttons[ids[i]].get_global_rect()
			var c: Rect2 = main.menu_buttons[ids[j]].get_global_rect()
			assert_false(a.intersects(c), "%s overlaps %s" % [ids[i], ids[j]])

func test_menu_buttons_form_a_vertical_list():
	var order := ["play", "coop", "settings", "help", "armory"]
	for i in range(1, order.size()):
		var prev: Button = main.menu_buttons[order[i - 1]]
		var cur: Button = main.menu_buttons[order[i]]
		assert_gt(cur.position.y, prev.position.y, order[i] + " below " + order[i - 1])
		assert_almost_eq(cur.position.x, prev.position.x, 1.0, "same left edge")

func test_play_starts_a_match():
	(main.menu_buttons["play"] as Button).pressed.emit()
	await wait_process_frames(3)
	assert_not_null(main.game, "PLAY starts survival")

func test_coop_opens_the_wifi_lobby():
	(main.menu_buttons["coop"] as Button).pressed.emit()
	await wait_process_frames(2)
	assert_not_null(main.coop_panel)
	assert_true(main.coop_panel.is_inside_tree(), "co-op panel shown")
	var texts := _buttons().map(func(b): return (b as Button).text)
	assert_has(texts, "Host"); assert_has(texts, "Join"); assert_has(texts, "Back")

func test_settings_help_and_armory_open():
	for id in ["settings", "help", "armory"]:
		var before: int = main.menu.get_child_count()
		(main.menu_buttons[id] as Button).pressed.emit()
		await wait_process_frames(2)
		assert_gt(main.menu.get_child_count(), before, id + " opens its panel")
		var last: Node = main.menu.get_child(main.menu.get_child_count() - 1)
		last.queue_free()
		await wait_process_frames(2)

func test_character_pick_changes_selection():
	(main.menu_buttons["char_hollis"] as Button).pressed.emit()
	assert_eq(main.selected, "hollis")
	(main.menu_buttons["char_rook"] as Button).pressed.emit()
	assert_eq(main.selected, "rook")
