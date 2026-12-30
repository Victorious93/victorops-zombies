extends Node
## Main menu + match host. Cmdline (after --): --shots=<dir> renders screenshots then quits; --touch forces touch UI.

const LOGO := "res://assets/victorops-zombies-logo.jpg"
const TITLE := "VICTOR ZOMBIES"
const BYLINE := "By Victorious Framework"

## Android back on the main menu leaves the game (in a match it opens the pause menu, see Game).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and menu != null and game == null: get_tree().quit()
var game: Game
var menu: CanvasLayer
var selected := Characters.DEFAULT
var args := {}

## v10.34 co-op M2: the Wi-Fi session lives here, so it survives the menu -> match switch.
var net: NetSession
var coop_panel: Control
var _net_msg := ""

func _ready() -> void:
	net = NetSession.new(); add_child(net)
	net.start_match.connect(func(): call_deferred("start_game"))
	net.closed.connect(_on_net_closed)
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	show_menu()
	if args.has("shots"): _shots(args["shots"])
	elif args.has("sim"): _sim(int(args["sim"]))
	elif args.has("probe"): _probe(args["probe"])
	elif args.has("clip"): _clip(args["clip"])
	elif args.has("views"): _views(args["views"])
	elif args.has("hud"): _hud(args["hud"], args.get("prefix", ""))
	elif args.has("check"): _check()
	elif args.has("v8shots"): _v8shots(args["v8shots"])
	elif args.has("town"): _town(args["town"])
	elif args.has("v10shots"): _v10shots(args["v10shots"])
	elif args.has("v103shots"): _v103shots(args["v103shots"])
	elif args.has("v104shots"): _v104shots(args["v104shots"])
	elif args.has("v105shots"): _v105shots(args["v105shots"])
	elif args.has("v106shots"): _v106shots(args["v106shots"])
	elif args.has("v109shots"): _v109shots(args["v109shots"])
	elif args.has("v1010shots"): _v1010shots(args["v1010shots"])
	elif args.has("v1011shots"): _v1011shots(args["v1011shots"])
	elif args.has("v1012shots"): _v1012shots(args["v1012shots"])
	elif args.has("v1013shots"): _v1013shots(args["v1013shots"])
	elif args.has("v1014shots"): _v1014shots(args["v1014shots"])
	elif args.has("v1015shots"): _v1015shots(args["v1015shots"])
	elif args.has("v1016shots"): _v1016shots(args["v1016shots"])
	elif args.has("v1017shots"): _v1017shots(args["v1017shots"])
	elif args.has("v1018shots"): _v1018shots(args["v1018shots"])
	elif args.has("v1024shots"): _v1024shots(args["v1024shots"])
	elif args.has("v1025shots"): _v1025shots(args["v1025shots"])
	elif args.has("v1027shots"): _v1027shots(args["v1027shots"])
	elif args.has("v1028shots"): human_shots = true; _v1027shots(args["v1028shots"])
	elif args.has("v1029shots"): _v1029shots(args["v1029shots"])
	elif args.has("v1030shots"): _v1030shots(args["v1030shots"])

var diorama: Node3D
var settings := GameSettings.new()

## 3D menu backdrop: a foggy loading bay with shambling zombies, the crate glow and a slow camera drift.
func _build_diorama() -> void:
	diorama = Node3D.new(); add_child(diorama)
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.01, 0.012, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.25, 0.28, 0.4); env.ambient_light_energy = 0.4
	env.fog_enabled = true; env.fog_density = 0.07; env.fog_light_color = Color(0.12, 0.05, 0.06)
	env.glow_enabled = true; env.glow_intensity = 0.8; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env; diorama.add_child(we)
	var floor := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); floor.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_texture = load("res://assets/textures/concrete034_albedo.jpg")
	fm.normal_enabled = true; fm.normal_texture = load("res://assets/textures/concrete034_normal.jpg")
	fm.uv1_scale = Vector3(14, 14, 1); fm.albedo_color = Color(0.5, 0.5, 0.5); floor.material_override = fm; diorama.add_child(floor)
	for i in 5:
		var v := ("human_f" if i % 2 == 1 else "human_m") if UndeadLook.humans else ("zombie_b" if i % 2 == 1 else "zombie_a")
		var c := ModelLib.character(v, 1.8)
		var z: Node3D = c[0]; var ap: AnimationPlayer = c[1]
		z.position = Vector3(-3.2 + i * 1.6 + randf_range(-0.3, 0.3), 0, -4.0 - (i % 3) * 1.4)
		z.rotation.y = randf_range(-0.3, 0.3)
		diorama.add_child(z)
		var an := ModelLib.anim_name(ap, ["Walk", "Idle"])
		if an != "":
			ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
			ap.play(an); ap.seek(randf() * 1.5, true); ap.speed_scale = randf_range(0.5, 0.75)
	var crate := ModelLib.prop("chest", 1.0); crate.position = Vector3(3.2, 0, -2.2); crate.rotation.y = -0.6; diorama.add_child(crate)
	var cl := OmniLight3D.new(); cl.light_color = Color(0.3, 0.8, 1.0); cl.light_energy = 3.0; cl.omni_range = 4.0; cl.position = Vector3(3.2, 1.2, -2.0); diorama.add_child(cl)
	var car := ModelLib.prop("police_car", 4.5); car.position = Vector3(-4.5, 0, -8.5); car.rotation.y = 0.9; diorama.add_child(car)
	var rl := OmniLight3D.new(); rl.light_color = Color(1.0, 0.1, 0.05); rl.light_energy = 3.0; rl.omni_range = 8.0; rl.position = Vector3(-4.5, 2.0, -7.5); diorama.add_child(rl)
	rl.set_script(load("res://scripts/game/flicker_light.gd"))
	var key := SpotLight3D.new(); key.light_color = Color(0.7, 0.8, 1.0); key.light_energy = 4.0; key.spot_range = 20; key.spot_angle = 35
	key.position = Vector3(2, 6, 2); key.look_at_from_position(key.position, Vector3(0, 0.5, -5)); diorama.add_child(key)
	var cam := Camera3D.new(); cam.name = "Cam"; cam.position = Vector3(0, 1.5, 3.2); cam.fov = 60; diorama.add_child(cam)
	cam.look_at(Vector3(0, 1.2, -4)); cam.current = true

func _process(dt: float) -> void:
	if diorama and is_instance_valid(diorama):
		var cam: Camera3D = diorama.get_node("Cam")
		var t := Time.get_ticks_msec() / 1000.0
		cam.position = Vector3(sin(t * 0.15) * 0.8, 1.5 + sin(t * 0.3) * 0.08, 3.2)
		cam.look_at(Vector3(0, 1.2, -4))
	if menu_title and is_instance_valid(menu_title) and menu_title.material is ShaderMaterial:
		var t := Time.get_ticks_msec() / 1000.0
		var fl := 1.0 - 0.06 * (0.5 + 0.5 * sin(t * 9.0)) - (0.18 if fmod(t, 3.7) < 0.06 else 0.0)
		(menu_title.material as ShaderMaterial).set_shader_parameter("flicker", fl)

func _menu_btn(text: String, size: int, w: float, h: float) -> Button:
	var b := Button.new(); b.text = text; b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", size); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return b

## v10.37 title screen: full-bleed foggy diorama with a slow camera drift, a dark neon wash, the emblem,
## the game name drawn as text from the single TITLE constant (a rename is a one-line change), and a
## vertical list of large thumb-friendly buttons on the left. Every earlier menu action stays reachable.
var menu_buttons := {}   ## action id -> Button (tests read this)
var menu_title: Label

func _safe_margins() -> Vector4:
	var vp := get_viewport().get_visible_rect().size
	var ws := Vector2(DisplayServer.window_get_size())
	var sa := Rect2(DisplayServer.get_display_safe_area())
	if ws.x <= 0 or sa.size.x <= 0: return Vector4(24, 16, 24, 16)
	var k := vp / ws
	var l := maxf(24.0, sa.position.x * k.x + 12.0)
	var t := maxf(16.0, sa.position.y * k.y + 8.0)
	var rr := maxf(24.0, (ws.x - sa.end.x) * k.x + 12.0)
	var b := maxf(16.0, (ws.y - sa.end.y) * k.y + 8.0)
	return Vector4(l, t, rr, b)

func _menu_label(text: String, size: int, col: Color, font_path := MenuLook.BODY_FONT) -> Label:
	var l := Label.new(); l.text = text
	l.add_theme_font_override("font", MenuLook.font(font_path))
	l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.02, 0.85)); l.add_theme_constant_override("outline_size", 6)
	return l

func show_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false; Engine.time_scale = 1.0
	if game: game.queue_free(); game = null
	if menu: menu.queue_free(); menu = null
	Game.load_settings(settings)
	settings.apply_audio_startup()
	settings.apply_engine(get_viewport())
	_build_diorama()
	menu = CanvasLayer.new(); add_child(menu)
	menu_buttons.clear()
	var wash := ColorRect.new(); wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/menu_vignette.gdshader"); wash.material = wm
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE; menu.add_child(wash)
	var m := _safe_margins()
	var root := MarginContainer.new(); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", int(m.x)); root.add_theme_constant_override("margin_top", int(m.y))
	root.add_theme_constant_override("margin_right", int(m.z)); root.add_theme_constant_override("margin_bottom", int(m.w))
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(root)
	var cols := HBoxContainer.new(); cols.add_theme_constant_override("separation", 30); root.add_child(cols)
	cols.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# ---- left column: emblem, title, buttons
	var left := VBoxContainer.new(); left.add_theme_constant_override("separation", 6)
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER; left.custom_minimum_size = Vector2(440, 0)
	cols.add_child(left)
	var head := HBoxContainer.new(); head.add_theme_constant_override("separation", 16); left.add_child(head)
	var logo := TextureRect.new(); logo.texture = load(LOGO)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(92, 92); head.add_child(logo)
	var tcol := VBoxContainer.new(); tcol.add_theme_constant_override("separation", 0)
	tcol.size_flags_vertical = Control.SIZE_SHRINK_CENTER; head.add_child(tcol)
	var title := _menu_label(TITLE, 54, Color.WHITE, MenuLook.TITLE_FONT)
	var tm := ShaderMaterial.new(); tm.shader = load("res://shaders/title_gradient.gdshader"); title.material = tm
	title.add_theme_constant_override("outline_size", 10)
	menu_title = title
	tcol.add_child(title)
	var rule := ColorRect.new(); rule.custom_minimum_size = Vector2(0, 3); rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rg := Gradient.new(); rg.set_color(0, MenuLook.CYAN); rg.set_color(1, MenuLook.MAGENTA)
	var rgt := GradientTexture2D.new(); rgt.gradient = rg; rgt.fill_from = Vector2(0, 0); rgt.fill_to = Vector2(1, 0)
	var rule_tex := TextureRect.new(); rule_tex.texture = rgt; rule_tex.custom_minimum_size = Vector2(0, 3)
	rule_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; rule_tex.stretch_mode = TextureRect.STRETCH_SCALE
	rule_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tcol.add_child(rule_tex); rule.queue_free()
	var by := _menu_label(BYLINE.to_upper(), 18, Color(0.75, 0.9, 1.0), MenuLook.UI_FONT)
	tcol.add_child(by)
	var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 10); left.add_child(gap)

	var entries := [
		["play", "PLAY   ·   SURVIVAL", start_game],
		["coop", "CO-OP   ·   WI-FI", _show_coop],
		["settings", "SETTINGS", Callable()],
		["help", "HOW TO PLAY", Callable()],
		["armory", "ARMORY", _show_armory],
	]
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		entries.append(["quit", "QUIT", get_tree().quit])
	var i := 0
	for e in entries:
		var primary: bool = e[0] == "play"
		var b := Button.new(); b.text = e[1]
		b.custom_minimum_size = Vector2(420, 70 if primary else 58)
		MenuLook.style_button(b, primary, 32 if primary else 27)
		var id: String = e[0]
		match id:
			"settings":
				b.pressed.connect(func():
					var panel := SettingsPanel.make(settings, func(): settings.apply_engine(get_viewport()); Game.save_settings(settings), [])
					var close := _menu_btn("Back", 28, 320, 64)
					panel.get_child(0).add_child(close)
					close.pressed.connect(panel.queue_free)
					menu.add_child(panel))
			"help":
				b.pressed.connect(func(): menu.add_child(HelpPanel.make(args.has("touch") or DisplayServer.is_touchscreen_available() or OS.has_feature("mobile"))))
			_:
				b.pressed.connect(e[2])
		left.add_child(b)
		menu_buttons[id] = b
		# subtle entrance: slide in from the left and fade, staggered
		b.modulate.a = 0.0
		var tw := b.create_tween(); tw.tween_interval(0.08 * i + 0.15)
		tw.tween_property(b, "modulate:a", 1.0, 0.28)
		i += 1
	if menu_buttons.has("play"): (menu_buttons["play"] as Button).call_deferred("grab_focus")

	# ---- right column: survivor pick, records, version
	var spacer := Control.new(); spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE; cols.add_child(spacer)
	var right := VBoxContainer.new(); right.add_theme_constant_override("separation", 8)
	right.size_flags_vertical = Control.SIZE_SHRINK_END; right.custom_minimum_size = Vector2(420, 0)
	cols.add_child(right)
	var pick_lbl := _menu_label("CHOOSE YOUR SURVIVOR", 18, MenuLook.CYAN, MenuLook.UI_FONT)
	pick_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; right.add_child(pick_lbl)
	var pick := HBoxContainer.new(); pick.alignment = BoxContainer.ALIGNMENT_END; pick.add_theme_constant_override("separation", 12)
	right.add_child(pick)
	var desc := _menu_label("", 19, Color(0.85, 0.9, 0.95))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(420, 52)
	var group := ButtonGroup.new()
	for id in Characters.ALL:
		var c: Dictionary = Characters.ALL[id]
		var b := Button.new(); b.text = "%s\n%s" % [c.name, c.role]; b.custom_minimum_size = Vector2(204, 70)
		b.toggle_mode = true; b.button_group = group; b.button_pressed = id == selected
		MenuLook.style_button(b, false, 20); b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_stylebox_override("pressed", MenuLook.box(Color(MenuLook.MAGENTA.darkened(0.7), 0.9), MenuLook.MAGENTA, 2, 0.4))
		var cid: String = id
		b.pressed.connect(func(): selected = cid; desc.text = c.tagline)
		pick.add_child(b)
		menu_buttons["char_" + cid] = b
	desc.text = Characters.ALL[selected].tagline
	right.add_child(desc)
	var hs := HighScore.new(); var r := hs.load_records()
	var rec := _menu_label(Hud.records_text(r) if int(r.round) > 0 or int(r.score) > 0 else "No record yet — survive your first round", 20, Color(1.0, 0.85, 0.3))
	rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; right.add_child(rec)
	var tot := hs.load_totals()
	if int(tot.matches) > 0:
		var tl := _menu_label(HighScore.totals_text(tot), 17, Color(0.75, 0.9, 1.0))
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; right.add_child(tl)
	var note := _menu_label("v%s  ·  touch, keyboard + mouse or gamepad" % ProjectSettings.get_setting("application/config/version", ""), 16, Color(0.62, 0.68, 0.78))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; right.add_child(note)
	if _net_msg != "":
		var nm := _menu_label(_net_msg, 20, Color(1.0, 0.6, 0.4))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; right.add_child(nm); _net_msg = ""
	# title entrance
	head.modulate.a = 0.0
	var ht := head.create_tween(); ht.tween_property(head, "modulate:a", 1.0, 0.6)

## v10.34 co-op M2: host a game on this phone, or join a friend's by typing their address. Both phones must
## be on the same Wi-Fi and run the same version. Nothing here reaches the internet: the host opens one UDP
## port on the local network only while this screen or its match is open.
func _show_coop() -> void:
	if coop_panel and is_instance_valid(coop_panel): coop_panel.queue_free()
	var panel := PanelContainer.new(); panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.01, 0.01, 0.04, 0.93); panel.add_theme_stylebox_override("panel", sb)
	coop_panel = panel
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 14); panel.add_child(v)
	var t := Label.new(); t.text = "WI-FI CO-OP  ·  test"; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 38); t.add_theme_color_override("font_color", Color(0.3, 0.95, 1.0)); v.add_child(t)
	var how := Label.new(); how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size = Vector2(900, 0); how.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	how.text = "Two phones on the same Wi-Fi. One taps Host and shows its code; the other taps Scan code (or types the address and taps Join). Both phones need the same version. The host phone runs the match."
	how.add_theme_font_size_override("font_size", 21); v.add_child(how)
	var status := Label.new(); status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(900, 0); status.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	status.add_theme_font_size_override("font_size", 24); status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3)); v.add_child(status)
	var addr_lbl := Label.new(); addr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	addr_lbl.add_theme_font_size_override("font_size", 44); addr_lbl.add_theme_color_override("font_color", Color.WHITE); v.add_child(addr_lbl)
	var code := TextureRect.new(); code.custom_minimum_size = Vector2(280, 280); code.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	code.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; code.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	code.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; code.visible = false; v.add_child(code)   # v10.39: the host's address as a QR code
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 16); v.add_child(row)
	var host_b := _menu_btn("Host", 28, 220, 64); row.add_child(host_b)
	var ip := LineEdit.new(); ip.placeholder_text = "Host's address, like 192.168.1.20"; ip.custom_minimum_size = Vector2(420, 64)
	ip.add_theme_font_size_override("font_size", 26); ip.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	row.add_child(ip)
	var join_b := _menu_btn("Join", 28, 200, 64); row.add_child(join_b)
	var scan_b := _menu_btn("Scan code", 28, 240, 64); row.add_child(scan_b)
	var start_b := _menu_btn("Start", 32, 320, 70); v.add_child(start_b)
	var back := _menu_btn("Back", 26, 260, 58); v.add_child(back)
	var refresh := func():
		status.text = net.status if net.active() else "Pick Host or Join"
		addr_lbl.text = ""
		code.visible = false
		how.visible = not net.is_host(); row.visible = not net.is_host()   # room for the code on a phone screen
		if net.is_host():
			var lan := NetCodec.lan_ipv4(IP.get_local_addresses())
			if lan.is_empty() and OS.has_environment("VOZ_FAKE_LAN"): lan = [OS.get_environment("VOZ_FAKE_LAN")]   # screen captures on a box with no Wi-Fi
			addr_lbl.text = "This phone: " + ("  or  ".join(lan) if not lan.is_empty() else "no Wi-Fi address found")
			if not lan.is_empty() and net.lobby.size() < 2:
				code.texture = ImageTexture.create_from_image(QrCode.to_image(QrCode.encode(QrScanner.payload(lan[0])), 6))
				code.visible = true
		start_b.visible = net.is_host(); start_b.disabled = not (net.is_host() and net.lobby.size() >= 2)
		host_b.disabled = net.active(); join_b.disabled = net.active(); scan_b.disabled = net.active(); ip.editable = not net.active()
	net.lobby_changed.connect(refresh)
	host_b.pressed.connect(func(): net.host(selected); refresh.call())
	join_b.pressed.connect(func(): net.join(ip.text, selected); refresh.call())
	ip.text_submitted.connect(func(_t): net.join(ip.text, selected); refresh.call())
	scan_b.pressed.connect(func():
		var sc := QrScanner.new()
		sc.found.connect(func(a: String):
			ip.text = a; sc.queue_free(); net.join(a, selected); refresh.call())
		sc.closed.connect(sc.queue_free)
		panel.add_child(sc))
	start_b.pressed.connect(func(): net.begin())
	back.pressed.connect(func():
		net.close()
		if net.lobby_changed.is_connected(refresh): net.lobby_changed.disconnect(refresh)
		panel.queue_free())
	panel.tree_exiting.connect(func(): if net.lobby_changed.is_connected(refresh): net.lobby_changed.disconnect(refresh))
	refresh.call()
	menu.add_child(panel)

func _on_net_closed(reason: String) -> void:
	if args.has("sim"):
		print("[net] closed: ", reason); get_tree().quit(5); return
	if game and is_instance_valid(game) and game.net != null:
		if not game.over: game.net_host_left(reason)
		game.net = null
		return
	_net_msg = reason
	if menu: call_deferred("show_menu")

## Armory: pick which wall gun hangs in the spawn room (price unchanged; the others move deeper in).
func _show_armory() -> void:
	var panel := PanelContainer.new(); panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.01, 0.01, 0.04, 0.9); panel.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 18); panel.add_child(v)
	var t := Label.new(); t.text = "ARMORY  ·  choose your spawn-room wall gun"; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 34); t.add_theme_color_override("font_color", Color(0.3, 0.95, 1.0)); v.add_child(t)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 20); v.add_child(row)
	var group := ButtonGroup.new()
	var armory_guns: Array = WallBuys.guns(settings.wall_loadout)
	for id in armory_guns:
		var w := Weapons.make(id)
		var b := _menu_btn("%s\n%d pts · %d dmg · %d mag" % [w.name, WallBuys.price(id), w.damage, w.mag_size], 22, 300, 96)
		b.toggle_mode = true; b.button_group = group; b.button_pressed = settings.starter_gun == id
		var gid: String = id
		b.pressed.connect(func(): settings.starter_gun = gid; Game.save_settings(settings))
		row.add_child(b)
	var close := _menu_btn("Back", 28, 320, 64); close.pressed.connect(panel.queue_free); v.add_child(close)
	var tut := _menu_btn("Replay tutorial", 22, 320, 56); v.add_child(tut)
	tut.pressed.connect(func(): settings.tutorial_done = false; Game.save_settings(settings); tut.text = "Tutorial on next run")
	menu.add_child(panel)

func start_game() -> void:
	if menu: menu.queue_free(); menu = null
	if diorama: diorama.queue_free(); diorama = null
	get_tree().paused = false; Engine.time_scale = 1.0   # nothing from the last match leaks into the next
	if game: game.queue_free()
	if net.active() and not net.started: net.close()   # a solo match closes a half-made lobby
	game = Game.new(); game.character_id = selected; game.force_touch = args.has("touch")
	if net.active() and net.started:
		game.net = net
		game.character_id = _net_char()
	game.auto_pause = not _scripted()
	game.exit_to_menu.connect(func(): net.close(); call_deferred("show_menu"))
	game.restart_requested.connect(func():
		if game.net != null or net.active(): net.close(); call_deferred("show_menu")   # a Wi-Fi match restarts from the lobby
		else: call_deferred("start_game"))
	add_child(game)

func _net_char() -> String:
	for e in net.lobby:
		if e.id == net.my_id: return e.char
	return selected

## True for capture / bot runs started from the command line: those must never auto-pause.
func _scripted() -> bool:
	for k in ["shots", "sim", "probe", "clip", "views", "hud", "check", "v8shots", "town", "v10shots", "v103shots", "v104shots", "v105shots", "v106shots", "v109shots", "v1010shots", "v1011shots", "v1012shots", "v1013shots", "v1014shots", "v1015shots", "v1016shots", "v1017shots", "v1018shots", "v1024shots", "v1025shots", "v1027shots", "v1028shots", "v1029shots", "v1030shots"]:
		if args.has(k): return true
	return false

## --v10shots=<dir>: review captures for v10 — menu, How to play, the power objective (before / after),
## the crate sign, a Brute mid-slam and winded, the pause status screen and the results screen.
func _v10shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	if OS.get_environment("VOZ_TOUCH") != "": args["touch"] = "1"
	var brute_only := OS.get_environment("VOZ_BRUTE_ONLY") != ""
	if not brute_only:
		await _wait(30); await _snap(dir, "v10_01_menu.png")
		var help := HelpPanel.make(args.has("touch")); menu.add_child(help)
		await _wait(6); await _snap(dir, "v10_02_how_to_play.png")
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	await _wait(20)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	for d in Facility.DOORS: game.map.open_door(d); game.facility.open_doors[d] = true; game.facility.open_areas[Facility.DOORS[d].opens] = true
	pl.economy.points = 4200
	if not brute_only:
		pl.global_position = Vector3(0.6, 0.1, -4.0); pl.yaw = 0.0; pl.pitch = 0.12; pl.velocity = Vector3.ZERO
		await _wait(90); await _snap(dir, "v10_03_diner_no_power_sign.png")
		pl.global_position = Vector3(1.0, 0.1, -17.5); pl.yaw = -0.12; pl.pitch = 0.02
		await _wait(30); await _snap(dir, "v10_04_alley_cable_generator.png")
		pl.global_position = Vector3(3, 0.1, -22.2); pl.yaw = 0.0; pl.pitch = 0.1
		game.facility.cranks = 2
		await _wait(20); await _snap(dir, "v10_05_crank_prompt.png")
		game.throw_power(game.map.get_node_or_null("Lever") if game.map.has_node("Lever") else Node3D.new())
		await _wait(200); await _snap(dir, "v10_06_power_on.png")
		pl.global_position = Vector3(16, 0.1, 2.8); pl.yaw = PI; pl.pitch = 0.1
		await _wait(30); await _snap(dir, "v10_07_crate_sign.png")
	# Brute on Main Street: armoured approach, slam ring, winded
	game.round = 4
	pl.global_position = Vector3(0, 0.1, 4.5); pl.yaw = 0.0; pl.pitch = -0.02
	var z: Zombie = game.spawn_zombie("", "brute")
	z.drop_in = false; z.state = Zombie.State.CHASE; z.model.position.y = 0.0; z.model.rotation.x = 0.0
	z.global_position = Vector3(0, 0.05, -1.0); z.rotation.y = PI; z.slam_cd = 99.0; z.set_physics_process(false); z._locomotion()
	game.elite = z
	await _wait(30); await _snap(dir, "v10_08_brute.png")
	z.set_physics_process(true); z.slam_cd = 0.0
	pl.global_position = Vector3(0, 0.1, 2.6)
	var n := 0
	while z.slam_t <= 0.0 and n < 300: await _wait(1); n += 1
	z.set_physics_process(false); z.slam_t = ZombieTypes.SLAM_WINDUP * 0.4; z._slam_ring_update()   # hold the telegraph for the capture
	pl.pitch = -0.25
	await _wait(6); await _snap(dir, "v10_09_brute_slam_ring.png")
	z.set_physics_process(true); pl.pitch = -0.02
	pl.global_position = Vector3(0, 0.1, 4.6)
	n = 0
	while z.winded_t <= 0.0 and n < 300: await _wait(1); n += 1
	await _wait(8); await _snap(dir, "v10_10_brute_winded.png")
	z.queue_free(); game.zombies.clear(); game.elite = null
	if brute_only: get_tree().quit(); return
	pl.perks["ironhide"] = true; pl.perks["fleetfoot"] = true; pl.set_max_health_from_perks()
	game.collect_power("doublepay")
	await _wait(10)
	game.toggle_pause()
	await _wait(8); await _snap(dir, "v10_11_pause_status.png")
	game.toggle_pause()
	game.round = 9; game.kills = 187; game.stats.kills = 187; game.stats.headshots = 64; game.stats.points_earned = 21450; game.stats.elites = 2
	game.high = HighScore.new("user://v10shots_highscore.cfg")
	game.on_player_bled_out(pl)
	await _wait(8); await _snap(dir, "v10_12_results.png")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://v10shots_highscore.cfg"))
	get_tree().quit()

## --v103shots=<dir>: v10.3 feature review — menu, How to play, Settings (top and the new
## weapons / performance / audio / log rows), and a Swapped wall-buy with a new gun.
func _v103shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	Game.load_settings(settings)
	settings.extra_guns = true
	settings.wall_loadout = WallBuys.SWAPPED
	settings.starter_gun = "burst"
	settings.apply_engine(get_viewport())
	await _wait(30); await _snap(dir, "v103_01_menu.png")
	var help := HelpPanel.make(args.has("touch")); menu.add_child(help)
	await _wait(8); await _snap(dir, "v103_02_how_to_play.png")
	help.queue_free()
	var panel := SettingsPanel.make(settings, func(): settings.apply_engine(get_viewport()); Game.save_settings(settings), [])
	menu.add_child(panel)
	await _wait(8); await _snap(dir, "v103_03_settings_top.png")
	var scroll: ScrollContainer = panel.get_child(0)
	scroll.scroll_vertical = 1000
	await _wait(8); await _snap(dir, "v103_04_settings_weapons.png")
	scroll.scroll_vertical = 4000
	await _wait(8); await _snap(dir, "v103_05_settings_log.png")
	panel.queue_free()
	Game.save_settings(settings)
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	game.settings.extra_guns = true
	game.settings.wall_loadout = WallBuys.SWAPPED
	game.crate.use_extra(true)
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(40)
	# Diner west wall, Swapped loadout: Staccato Carbine hangs here.
	pl.global_position = Vector3(-8.2, 0.1, -3.0); pl.yaw = PI / 2.0; pl.pitch = 0.08; pl.velocity = Vector3.ZERO
	await _wait(40); await _snap(dir, "v103_06_wall_staccato.png")
	pl.loadout.give(Weapons.make(Weapons.EXTRA_WONDER)); pl.apply_reload_perk()
	await _wait(20); await _snap(dir, "v103_07_prism_veil.png")
	get_tree().quit()


## --v104shots=<dir>: v10.4 undead + wave-sequence review. VOZ_PRESET=high|low sets quality.
## Crowds and close-ups on Main Street, a crawler, a Nightcourser pack, and the neon round slam.
func _v104shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	WindowBarricade.capture_hold = 1.0
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	for d in Facility.DOORS: game.map.open_door(d); game.facility.open_doors[d] = true; game.facility.open_areas[Facility.DOORS[d].opens] = true
	game.throw_power(Node3D.new())
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	# Crowd on Main Street looking west
	game.round = 6
	pl.global_position = Vector3(29.0, 0.1, -1.0); pl.yaw = -PI / 2.0; pl.pitch = 0.04; pl.velocity = Vector3.ZERO
	var zs: Array = []
	for i in 8:
		var ty := "sprinter" if i >= 6 else "walker"
		var z: Zombie = game.spawn_zombie("", ty)
		z.drop_in = false; z.state = Zombie.State.CHASE; z.model.position.y = 0.0; z.model.rotation.x = z.lean
		z.set_physics_process(false)
		var side := (i % 4) - 1.5
		z.global_position = Vector3(22.5 + (i / 4) * 2.2, 0.05, side * 1.35)
		var dv: Vector3 = pl.global_position - z.global_position; z.rotation.y = atan2(-dv.x, -dv.z)
		z.model.rotation.y = PI; z._locomotion(); zs.append(z)
	await _wait(20); await _snap(dir, "v104_%s_01_crowd.png" % tag)
	# Close-up walker
	pl.global_position = Vector3(24.2, 0.1, -1.35); pl.yaw = -PI / 2.0; pl.pitch = 0.12
	await _wait(8); await _snap(dir, "v104_%s_02_walker_close.png" % tag)
	# Crawler close-up
	if zs.size() > 1 and zs[1].can_crawl():
		zs[1].make_crawler(); zs[1]._locomotion()
	pl.global_position = Vector3(24.0, 0.1, 0.0); pl.pitch = -0.28
	await _wait(8); await _snap(dir, "v104_%s_03_crawler_close.png" % tag)
	for z in zs:
		if is_instance_valid(z): z.queue_free()
	game.zombies.clear()
	# Nightcourser pack
	pl.global_position = Vector3(29.0, 0.1, -1.0); pl.yaw = -PI / 2.0; pl.pitch = 0.06
	for i in 6:
		var z: Zombie = game.spawn_zombie("", "courser")
		z.drop_in = false; z.state = Zombie.State.CHASE; z.model.position.y = 0.0
		z.set_physics_process(false)
		z.global_position = Vector3(23.0 + (i % 3) * 1.6, 0.05, ((i / 3) - 0.5) * 1.8)
		var dv2: Vector3 = pl.global_position - z.global_position; z.rotation.y = atan2(-dv2.x, -dv2.z)
		zs.append(z)
	await _wait(12); await _snap(dir, "v104_%s_04_pack.png" % tag)
	pl.global_position = Vector3(24.6, 0.1, -0.9); pl.pitch = -0.15
	await _wait(8); await _snap(dir, "v104_%s_05_courser_close.png" % tag)
	# Neon round slam
	game.hud.tally_flip(6); game.hud.round_slam(6); game.hud.round_transition(true)
	await _wait(12); await _snap(dir, "v104_%s_06_round_slam.png" % tag)
	get_tree().quit()

## --v105shots=<dir>: v10.5 review captures from free capture cameras (CaptureFrame), with the viewmodel
## and HUD hidden so nothing covers the undead. VOZ_PRESET=high|low sets quality. Written so the same
## function also runs on the v10.4 tree (new nodes are looked up with get()), which gives honest
## before / after pairs from identical cameras.
var cap_cam: Camera3D
func _cap(pos: Vector3, look: Vector3, fov := 55.0) -> void:
	if cap_cam == null:
		cap_cam = Camera3D.new(); cap_cam.near = 0.05; cap_cam.far = 200.0; game.add_child(cap_cam)
		cap_cam.cull_mask &= ~ViewmodelOverlay.LAYER   # the first-person gun/arms layer stays out of the shot
	cap_cam.fov = fov; cap_cam.global_position = pos; cap_cam.look_at(look, Vector3.UP); cap_cam.current = true

func _cap_frame(targets: Array, from_dir: Vector3, fov := 55.0, margin := 1.25, height := 1.6, aim_y := 1.0) -> void:
	var f := CaptureFrame.frame(targets, fov, from_dir, margin, height, aim_y)
	_cap(f.pos, f.look, fov)

func _stand(z: Zombie, at: Vector3, face: Vector3) -> void:
	z.drop_in = false; z.state = Zombie.State.CHASE; z.model.position.y = 0.0; z.model.rotation.x = z.lean
	z.set_physics_process(false); z.global_position = at
	var dv: Vector3 = face - at; z.rotation.y = atan2(-dv.x, -dv.z); z.model.rotation.y = PI; z._locomotion()

func _clear_zombies() -> void:
	for z in game.zombies:
		if is_instance_valid(z): z.queue_free()
	game.zombies.clear()

func _riser(win: String) -> Zombie:
	for attempt in 12:
		var z: Zombie = game.spawn_zombie(win, "walker")
		if not z.drop_in: return z
		z.queue_free(); game.zombies.erase(z)
	return game.spawn_zombie(win, "walker")

func _v105shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	for d in Facility.DOORS: game.map.open_door(d); game.facility.open_doors[d] = true; game.facility.open_areas[Facility.DOORS[d].opens] = true
	game.throw_power(Node3D.new())
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	# evidence view: no gun, arms or HUD in front of the subject
	if pl.vm_overlay: pl.vm_overlay.visible = false
	game.hud.visible = false
	if game.touch: game.touch.visible = false
	game.round = 6
	pl.global_position = Vector3(0.0, 0.1, 0.0); pl.velocity = Vector3.ZERO
	# 01 crowd: eight undead in the open middle of Main Street, framed from the south at eye height
	# (the v10.4 crowd capture stood them behind the player camera, so it showed none of them)
	var zs: Array = []
	var pts: Array = []
	for i in 8:
		var z: Zombie = game.spawn_zombie("", "sprinter" if i < 2 else "walker")
		var at := Vector3(37.6 + (i % 4) * 1.4 + (0.6 if i >= 4 else 0.0), 0.05, 0.8 - (i / 4) * 2.0)
		_stand(z, at, at + Vector3(0, 0, 6)); zs.append(z); pts.append(at)
	_cap_frame(pts, Vector3(-0.2, 0, 1.0), 55.0, 0.95, 1.65, 1.0)
	await _wait(20); await _snap(dir, "v105_%s_01_crowd.png" % tag)
	# 02 one walker from the near row, three-quarter close-up
	_cap_frame([zs[2].global_position], Vector3(0.35, 0, 1.0), 40.0, 1.5, 1.55, 1.25)
	await _wait(8); await _snap(dir, "v105_%s_02_walker_close.png" % tag)
	_clear_zombies(); await _wait(4)
	# 03 classic ground rise: three undead at 25 / 50 / 80 % of the climb, side by side
	var rp: Array = []
	var ks := [0.25, 0.5, 0.8]
	for i in 3:
		var z := _riser("w_yard_s")
		var at := Vector3(39.0 + i * 1.5, 0.05, 0.0)
		z.global_position = at; z.rotation.y = PI; z.model.rotation.y = PI
		z.t = Zombie.RISE_TIME * (1.0 - ks[i]); rp.append(at)
		if game.fx.has_method("grave_scar"): game.fx.call("grave_scar", at)   # v10.5 only; v10.4 has no scar
		else: game.fx.dirt_burst(at)
	await _wait(3)
	for z in game.zombies:
		if is_instance_valid(z): z.set_physics_process(false)
	_cap_frame(rp, Vector3(0.12, 0, 1.0), 50.0, 1.0, 1.25, 0.45)
	await _wait(14); await _snap(dir, "v105_%s_03_ground_rise.png" % tag)
	_clear_zombies(); await _wait(4)
	# 04 window tear-down from the street side: three boards gone, an undead reaching through
	var w: WindowBarricade = game.map.windows["w_yard_s"]
	w.bar.repair_all(); w.bar.damage(w.bar.plank_hp * 3); w.refresh()
	var tz: Zombie = game.spawn_zombie("w_yard_s", "walker")
	tz.drop_in = false; tz.model.position.y = 0.0; tz.model.rotation.x = 0.0
	tz.global_position = w.to_global(Vector3(0, 0, 0.6)); tz.state = Zombie.State.TEAR; tz.t = 9.0
	var inn: Vector3 = (w.inside_point - w.outside_point); inn.y = 0.0; inn = inn.normalized()
	_cap(w.center() + inn * 2.3 + Vector3(0.0, 0.35, 0.0), w.center() + Vector3(0, 0.05, 0), 55.0)
	await _wait(40); tz.set_physics_process(false)
	await _wait(4); await _snap(dir, "v105_%s_04_window_tear.png" % tag)
	_clear_zombies()
	# 05 rebuild: boards slam back in (nail glints + dust); the player stands off to the side
	w.bar.repair_all(); w.bar.damage(w.bar.plank_hp * 4); w.refresh()
	pl.global_position = w.inside_point + inn * 0.4 + Vector3(0, 0, 1.2); pl.velocity = Vector3.ZERO
	game.repair_window(pl, w); await _wait(int(WindowBarricade.SLAM_TIME * 60.0) + 2)
	game.repair_window(pl, w); await _wait(int(WindowBarricade.SLAM_TIME * 60.0) + 3)
	await _snap(dir, "v105_%s_05_window_rebuild.png" % tag)
	pl.global_position = Vector3(0.0, 0.1, 0.0)
	# 06 burning-barrel corner under the west neon strip, with a pair of walkers
	var bp := Vector3(27.4, 0.0, -6.0)
	var near: Array = [bp]
	for i in 2:
		var z: Zombie = game.spawn_zombie("", "walker")
		var at := bp + Vector3(1.4 + i * 1.2, 0.05, 0.4 - i * 0.7)
		_stand(z, at, at + Vector3(0.25, 0, 1.0) * 5.0); near.append(at)
	_cap_frame(near, Vector3(0.25, 0, 1.0), 55.0, 1.0, 1.5, 0.9)
	await _wait(30); await _snap(dir, "v105_%s_06_barrel_embers.png" % tag)
	_clear_zombies()
	# 07 wide dusk street: neon accents on the shop fronts, ground fog, a shambling line
	for i in 5:
		var z: Zombie = game.spawn_zombie("", "walker")
		var at := Vector3(38.0 + (i % 3) * 1.5, 0.05, -4.0 + i * 1.7)
		_stand(z, at, Vector3(28, 0, 6))
	_cap(Vector3(28.5, 2.4, 9.0), Vector3(43.0, 1.4, -5.0), 62.0)
	await _wait(30); await _snap(dir, "v105_%s_07_neon_street.png" % tag)
	get_tree().quit()

## --v106shots=<dir>: v10.6-only captures (same free capture cameras as v10.5): the window climb in three
## beats from inside, the barricade states from the street side (debris pile, board flying back), and a
## close burning barrel. VOZ_PRESET=high|low.
func _climb_at(z: Zombie, w: WindowBarricade, k: float) -> void:
	z.drop_in = false; z.model.position.y = 0.0; z.set_physics_process(true)
	z.state = Zombie.State.VAULT; z.vault_from = w.outside_point; z.climb_phase = "x"
	z.t = maxf(0.0, k - 0.02)
	await _wait(1)
	z.set_physics_process(false)
	if z.zpose: z.zpose.reach = z.zpose.reach_target

func _v106shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	for d in Facility.DOORS: game.map.open_door(d); game.facility.open_doors[d] = true; game.facility.open_areas[Facility.DOORS[d].opens] = true
	game.throw_power(Node3D.new())
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	if pl.vm_overlay: pl.vm_overlay.visible = false
	game.hud.visible = false
	if game.touch: game.touch.visible = false
	game.round = 6
	pl.global_position = Vector3(0.0, 0.1, 0.0); pl.velocity = Vector3.ZERO
	var w: WindowBarricade = game.map.windows["w_yard_s"]
	var inn: Vector3 = (w.inside_point - w.outside_point); inn.y = 0.0; inn = inn.normalized()
	var side := inn.cross(Vector3.UP).normalized()
	# 08-10 the climb, seen from inside at an angle: grab the sill, perched on it, dropping in
	w.bar.repair_all(); w.refresh()
	for i in w.bar.max_planks:
		w.rip_plank(); w.bar.damage(w.bar.plank_hp); w.refresh()
	await _wait(50)
	var z: Zombie = game.spawn_zombie("w_yard_s", "walker")
	var beats := [[0.2, "08_climb_grab"], [0.64, "09_climb_perch"], [0.86, "10_climb_drop"]]
	_cap(w.center() + inn * 3.0 + side * 1.5 + Vector3(0, 0.4, 0), w.center() + Vector3(0, 0.1, 0) - inn * 0.3, 60.0)
	for b in beats:
		await _climb_at(z, w, b[0]); await _wait(6)
		await _snap(dir, "v106_%s_%s.png" % [tag, b[1]])
	_clear_zombies()
	# 11-14 barricade states from the street side, looking at the window and the ground below it
	var outc: Vector3 = w.center() - inn * 3.2 + side * 1.2 + Vector3(0, 0.6, 0)
	_cap(outc, w.center() - inn * 0.6 + Vector3(0, -0.45, 0), 58.0)
	w.bar.repair_all(); w.refresh(); await _wait(6)
	await _snap(dir, "v106_%s_11_boards_full.png" % tag)
	for i in 3:
		w.rip_plank(); w.bar.damage(w.bar.plank_hp); w.refresh(); await _wait(12)
	await _wait(40); await _snap(dir, "v106_%s_12_boards_half_torn.png" % tag)
	for i in 3:
		w.rip_plank(); w.bar.damage(w.bar.plank_hp); w.refresh(); await _wait(12)
	await _wait(40); await _snap(dir, "v106_%s_13_boards_gone_pile.png" % tag)
	pl.global_position = w.inside_point + inn * 0.4 + side * 1.2; pl.velocity = Vector3.ZERO
	game.repair_window(pl, w); await _wait(int(WindowBarricade.SLAM_TIME * 60.0 * 0.5))
	await _snap(dir, "v106_%s_14_board_flying_back.png" % tag)
	await _flash_peak(w)
	await _snap(dir, "v106_%s_15_board_nailed_flash.png" % tag)
	pl.global_position = Vector3(0.0, 0.1, 0.0)
	# 16 close burning barrel
	var bp: Vector3 = AtmosLook.BARRELS[0]
	_cap(bp + Vector3(2.2, 1.4, 2.6), bp + Vector3(0, 1.3, 0), 55.0)
	await _wait(40); await _snap(dir, "v106_%s_16_barrel_close.png" % tag)
	# 17 (v10.7 tree only) neon kill bursts: a body kill and a headshot side by side on Main Street
	if game.fx.has_method("kill_burst"):
		var ka: Array = []
		for i in 2:
			var kz: Zombie = game.spawn_zombie("", "walker")
			var at := Vector3(38.0 + i * 1.6, 0.05, 0.0)
			_stand(kz, at, at + Vector3(0, 0, 6)); ka.append(at)
		_cap_frame(ka, Vector3(0.1, 0, 1.0), 50.0, 1.4, 1.5, 1.0)
		await _wait(6)
		game.zombies[0].take_damage(99999, false, pl, "body"); game.zombies[1].take_damage(99999, true, pl, "head")
		await _wait(5); await _snap(dir, "v106_%s_17_kill_bursts.png" % tag)
	get_tree().quit()

## v10.9 capture hook: wait until the barricade reports a nailed-board flash (frame-counted, not wall-clock),
## then return on the pulse's full-strength hold.
func _flash_peak(w: WindowBarricade) -> void:
	var n0 := w.flash_count
	for i in 300:
		if w.flash_count > n0: break
		await get_tree().process_frame
	await _wait(2)

## --v109shots=<dir>: rebuild flash at its peak (inside + street), kill sparks body vs headshot, and the
## Nightcourser eye halo. Run with --fixed-fps 30 so tweens/particles advance per frame, not per wall second.
func _v109shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	WindowBarricade.capture_hold = 1.0
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	game.throw_power(Node3D.new())
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	if pl.vm_overlay: pl.vm_overlay.visible = false
	game.hud.visible = false
	if game.touch: game.touch.visible = false
	game.round = 6
	var w: WindowBarricade = game.map.windows["w_yard_s"]
	var inn: Vector3 = (w.inside_point - w.outside_point); inn.y = 0.0; inn = inn.normalized()
	var side := inn.cross(Vector3.UP).normalized()
	# 18-19 rebuild flash at its peak: from inside the room, then from the street
	for view in [["18_rebuild_flash_inside", w.center() + inn * 2.6 - side * 1.4 + Vector3(0, 0.3, 0), w.center()], ["19_rebuild_flash_street", w.center() - inn * 3.2 + side * 1.2 + Vector3(0, 0.6, 0), w.center() - inn * 0.6 + Vector3(0, -0.2, 0)]]:
		w.bar.repair_all(); w.refresh()
		for i in w.bar.max_planks:
			w.rip_plank(); w.bar.damage(w.bar.plank_hp); w.refresh()
		await _wait(30)
		_cap(view[1], view[2], 58.0)
		pl.global_position = w.inside_point + inn * 0.4 + side * 1.2; pl.velocity = Vector3.ZERO
		game.repair_window(pl, w)
		await _flash_peak(w)
		await _snap(dir, "v109_%s_%s.png" % [tag, view[0]])
	pl.global_position = Vector3(0.0, 0.1, 0.0)
	# 20-21 kill sparks + kill flash: a body kill, then a headshot, on Main Street
	for k in [["20_kill_body", false], ["21_kill_headshot", true]]:
		_clear_zombies()
		var at := Vector3(38.0, 0.05, 0.0)
		var kz: Zombie = game.spawn_zombie("", "walker")
		_stand(kz, at, at + Vector3(0, 0, 6))
		_cap_frame([at], Vector3(0.1, 0, 1.0), 45.0, 1.6, 1.4, 1.0)
		await _wait(6)
		kz.take_damage(99999, k[1], pl, "head" if k[1] else "body")
		await _wait(3); await _snap(dir, "v109_%s_%s.png" % [tag, k[0]])
	# 22 Nightcourser eye halo, low and close in a dark corner of Main Street
	_clear_zombies()
	var cat := Vector3(40.0, 0.05, -3.0)
	var cz: Zombie = game.spawn_zombie("", "courser")
	_stand(cz, cat, cat + Vector3(0, 0, 6))
	_cap(cat + Vector3(0.6, 0.55, 2.4), cat + Vector3(0, 0.35, 0), 45.0)
	await _wait(10); await _snap(dir, "v109_%s_22_courser_eye_halo.png" % tag)
	get_tree().quit()

## --v1010shots=<dir>: isolated before/after captures (effect off vs on, same frame, same camera) for the rebuild
## light pop, the kill flash (body, headshot; every shot starts from a cleared Fx), the power-up pillar and pickup
## burst, plus a front-facing Nightcourser eye halo. Run with --fixed-fps 30. VOZ_PRESET=high|low.
func _fx_reset() -> void:
	game.fx.clear_transients(); _clear_zombies()
	await _wait(12)

func _v1010shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	WindowBarricade.capture_hold = 1.0
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	game.throw_power(Node3D.new())
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	if pl.vm_overlay: pl.vm_overlay.visible = false
	game.hud.visible = false
	if game.touch: game.touch.visible = false
	game.round = 6
	var w: WindowBarricade = game.map.windows["w_yard_s"]
	var inn: Vector3 = (w.inside_point - w.outside_point); inn.y = 0.0; inn = inn.normalized()
	var side := inn.cross(Vector3.UP).normalized()
	# 23/24 rebuild light pop: the same nailed-board moment with the wall light off, then on
	for on in [false, true]:
		WindowBarricade.light_pop_on = on
		w.bar.repair_all(); w.refresh()
		for i in w.bar.max_planks:
			w.rip_plank(); w.bar.damage(w.bar.plank_hp); w.refresh()
		await _wait(30)
		_cap(w.center() + inn * 2.6 - side * 1.4 + Vector3(0, 0.3, 0), w.center(), 58.0)
		pl.global_position = w.inside_point + inn * 0.4 + side * 1.2; pl.velocity = Vector3.ZERO
		game.repair_window(pl, w)
		await _flash_peak(w)
		await _snap(dir, "v1010_%s_%s_rebuild_light.png" % [tag, "on" if on else "off"])
	WindowBarricade.light_pop_on = true
	pl.global_position = Vector3(0.0, 0.1, 0.0)
	# 25-28 kill flash, one fresh stage per shot: body off/on, headshot off/on
	for k in [["body", false], ["head", true]]:
		for on in [false, true]:
			Fx.kill_flash_on = on
			await _fx_reset()
			var at := Vector3(38.0, 0.05, 0.0)
			var kz: Zombie = game.spawn_zombie("", "walker")
			_stand(kz, at, at + Vector3(0, 0, 6))
			_cap_frame([at], Vector3(0.1, 0, 1.0), 45.0, 1.6, 1.4, 1.0)
			await _wait(6)
			kz.take_damage(99999, k[1], pl, "head" if k[1] else "body")
			await _wait(3); await _snap(dir, "v1010_%s_kill_%s_%s.png" % [tag, k[0], "on" if on else "off"])
	Fx.kill_flash_on = true
	# 29 courser eye halo, front-facing: the camera sits where the halo node points
	await _fx_reset()
	var cat := Vector3(40.0, 0.05, -3.0)
	var cz: Zombie = game.spawn_zombie("", "courser")
	_stand(cz, cat, cat + Vector3(0, 0, 6))
	await _wait(8)
	var halo: Node3D = cz.model.find_child("EyeHalo", true, false) as Node3D
	var hp0: Vector3 = halo.global_position if halo != null else cat + Vector3(0, 0.44, 0)
	var fwd: Vector3 = -cz.model.global_transform.basis.z; fwd.y = 0.0; fwd = fwd.normalized()
	_cap(hp0 + fwd * 1.7 + Vector3(0, 0.15, 0), hp0 + Vector3(0, -0.08, 0), 45.0)
	await _wait(10); await _snap(dir, "v1010_%s_courser_front_halo.png" % tag)
	# 30/31 power-up pillar off/on, and 32 the pickup burst
	await _fx_reset()
	for on in [false, true]:
		DropLook.enabled = on
		var dat := Vector3(38.0, 0.05, 0.0)
		game._spawn_drop("onetouch", dat)
		_cap(dat + Vector3(1.0, 1.7, 8.0), dat + Vector3(0, 2.2, 0), 55.0)
		await _wait(30); await _snap(dir, "v1010_%s_drop_pillar_%s.png" % [tag, "on" if on else "off"])
		for d in game.drops:
			if is_instance_valid(d.node): d.node.queue_free()
		game.drops.clear()
		await _wait(4)
	DropLook.enabled = true
	await _fx_reset()
	var bat := Vector3(38.0, 1.0, 0.0)
	_cap(bat + Vector3(0.8, 0.5, 4.0), bat, 50.0)
	await _wait(4)
	game.fx.pickup_burst(bat, Color(0.2, 0.8, 1.0))
	await _wait(4); await _snap(dir, "v1010_%s_pickup_burst.png" % tag)
	get_tree().quit()

## --v1011shots=<dir>: the coloured power-up pillars (three drops side by side, off vs on) and the wall-gun neon
## frames (off vs on, close and across the room). Run with --fixed-fps 30. VOZ_PRESET=high|low.
func _v1011shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	game.throw_power(Node3D.new())
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	if pl.vm_overlay: pl.vm_overlay.visible = false
	game.hud.visible = false
	if game.touch: game.touch.visible = false
	game.round = 6
	# 33/34 pillars: One Touch (was the near-white one), Restock and Handyman side by side
	await _fx_reset()
	for on in [false, true]:
		DropLook.enabled = on
		var ids := ["restock", "onetouch", "handyman"]
		for i in 3: game._spawn_drop(ids[i], Vector3(36.5 + i * 2.0, 0.05, 0.0))
		_cap(Vector3(38.5, 1.7, 9.0), Vector3(38.5, 2.0, 0.0), 55.0)
		await _wait(30); await _snap(dir, "v1011_%s_pillars_%s.png" % [tag, "on" if on else "off"])
		for d in game.drops:
			if is_instance_valid(d.node): d.node.queue_free()
		game.drops.clear()
		await _wait(4)
	DropLook.enabled = true
	# 35/36 wall-gun frames: look at the first wall buy from 3 m (close) and 7 m (across the room)
	var frames: Array = game.map.find_children("*WallFrame*", "MeshInstance3D", true, false)
	if frames.size() > 0:
		var f0: MeshInstance3D = frames[0]
		var sz: Vector3 = (f0.mesh as BoxMesh).size
		var zface := sz.z < sz.x and sz.z < sz.y or (sz.z <= 0.021)
		var n := Vector3(0, 0, 1) if zface else Vector3(1, 0, 0)
		var c := f0.global_position
		if n.dot(-c) < 0.0: n = -n
		var centre := c + Vector3.DOWN * 0.3
		for k in [["close", 3.0, 55.0], ["far", 7.0, 55.0]]:
			for on in [false, true]:
				for fr in frames: fr.visible = on
				_cap(centre + n * k[1] + Vector3(0, 0.3, 0), centre, k[2])
				await _wait(8); await _snap(dir, "v1011_%s_wallframe_%s_%s.png" % [tag, k[0], "on" if on else "off"])
		for fr in frames: fr.visible = true
	get_tree().quit()

## --v1012shots=<dir>: power-up timer chips (old text line vs neon bars, with one chip in its blink window), the wall-gun
## frame colour (old always-cyan vs affordability tint), and clip frames (clip/f_###.png) of the frame pulse that flip
## from affordable to unaffordable halfway. Run with --fixed-fps 30. VOZ_PRESET=high|low.
func _v1012shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	game.throw_power(Node3D.new())
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	game.round = 6
	# 37/38 timer chips: two timed power-ups, one nearly out
	game.power.activate("doublepay"); game.power.activate("onetouch"); game.power.timers["onetouch"] = 2.4; game.power.timers["doublepay"] = 21.0
	for on in [false, true]:
		PowerBarLook.enabled = on
		await _wait(6); await _snap(dir, "v1012_%s_timers_%s.png" % [tag, "on" if on else "off"])
	PowerBarLook.enabled = true
	game.power.timers.clear()
	if pl.vm_overlay: pl.vm_overlay.visible = false
	game.hud.visible = false
	if game.touch: game.touch.visible = false
	# 39/40 wall-gun frame: broke (old always-cyan vs magenta-red tint)
	var frames: Array = game.map.find_children("*WallFrame*", "MeshInstance3D", true, false)
	if frames.size() > 0:
		var f0: MeshInstance3D = frames[0]
		var sz: Vector3 = (f0.mesh as BoxMesh).size
		var zface := sz.z <= 0.021
		var n := Vector3(0, 0, 1) if zface else Vector3(1, 0, 0)
		var c := f0.global_position
		if n.dot(-c) < 0.0: n = -n
		var centre := c + Vector3.DOWN * 0.3
		_cap(centre + n * 3.0 + Vector3(0, 0.3, 0), centre, 55.0)
		pl.economy.points = 0
		for on in [false, true]:
			WallBuyLook.affordance = on
			await _wait(10); await _snap(dir, "v1012_%s_wallframe_broke_%s.png" % [tag, "tint" if on else "old"])
		WallBuyLook.affordance = true
		pl.economy.points = 5000
		await _wait(10); await _snap(dir, "v1012_%s_wallframe_rich.png" % tag)
		# clip: 90 frames at every 2nd game frame (15 fps, about 6 s); flips to unaffordable at frame 45
		for i in 90:
			if i == 45: pl.economy.points = 0
			await _wait(1)
			await _snap(dir.path_join("clip"), "f_%03d.png" % i)
			await _wait(1)
	get_tree().quit()

## --v1013shots=<dir>: HUD chips. Same setup as the v10.12 timers shot (Double Pay 21 s, One Touch 2.4 s) so it pairs with
## the main-tree capture, plus the perk list old vs new, and a clip (clip/f_###.png) of the chips draining and blinking.
## Run with --fixed-fps 30. VOZ_PRESET=high|low.
func _v1013shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	game.throw_power(Node3D.new())
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	game.round = 6
	game.power.activate("doublepay"); game.power.activate("onetouch"); game.power.timers["onetouch"] = 2.4; game.power.timers["doublepay"] = 21.0
	for pk in ["ironhide", "quickhand", "marksman"]: pl.perks[pk] = true
	await _wait(6); await _snap(dir, "v1013_%s_timers_new.png" % tag)
	for on in [false, true]:
		PerkChipLook.enabled = on
		await _wait(6); await _snap(dir, "v1013_%s_perks_%s.png" % [tag, "new" if on else "old"])
	PerkChipLook.enabled = true
	# clip: 90 frames at every 2nd game frame (15 fps, 6 s): both chips drain, One Touch blinks in its last seconds
	game.power.timers["onetouch"] = 7.0; game.power.timers["doublepay"] = 16.0
	for i in 90:
		await _wait(1)
		await _snap(dir.path_join("clip"), "f_%03d.png" % i)
		await _wait(1)
	get_tree().quit()

## --v1014shots=<dir>: perk chips with the full set, the interact prompt plate (broke vs can afford, old vs new) and the
## low-ammo warning (old vs new at OK / LOW / EMPTY), plus a clip (clip/f_###.png) at the wall gun: the magazine empties
## and the points flip from broke to rich. Run with --fixed-fps 30. VOZ_PRESET=high|low.
func _v1014shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	game.throw_power(Node3D.new())
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	game.round = 6
	# full perk set on the HUD (the game has five perks; this is every one of them held at once)
	for pk in Perks.ALL: pl.perks[pk] = true
	await _wait(6); await _snap(dir, "v1014_%s_perks_all.png" % tag)
	# stand at the first wall gun
	var frames: Array = game.map.find_children("*WallFrame*", "MeshInstance3D", true, false)
	var f0: MeshInstance3D = frames[0]
	var zface := (f0.mesh as BoxMesh).size.z <= 0.021
	var n := Vector3(0, 0, 1) if zface else Vector3(1, 0, 0)
	var c := f0.global_position
	if n.dot(-c) < 0.0: n = -n
	var feet := Vector3(c.x, 0.1, c.z) + n * 1.2
	pl.global_position = feet; pl.velocity = Vector3.ZERO
	var look := Vector3(c.x, 1.2, c.z)
	pl.yaw = atan2(-(look.x - feet.x), -(look.z - feet.z)); pl.pitch = 0.0
	var a: Ammo = pl.ammo()
	# 41-44 prompt: broke old/new, then rich new
	pl.economy.points = 0
	for on in [false, true]:
		PromptLook.enabled = on
		await _wait(12); await _snap(dir, "v1014_%s_prompt_broke_%s.png" % [tag, "new" if on else "old"])
	pl.economy.points = 5000
	await _wait(12); await _snap(dir, "v1014_%s_prompt_rich_new.png" % tag)
	# 45-50 ammo: OK / LOW / EMPTY, old vs new (HUD corner)
	var mag: int = a.weapon.mag_size
	for st in [["ok", mag], ["low", 2], ["empty", 0]]:
		a.rounds = st[1]
		for on in [false, true]:
			AmmoLook.enabled = on
			await _wait(8); await _snap(dir, "v1014_%s_ammo_%s_%s.png" % [tag, st[0], "new" if on else "old"])
	AmmoLook.enabled = true; PromptLook.enabled = true
	# clip: 90 frames (15 fps, 6 s): the magazine drains one round every 6 frames, points flip broke -> rich at frame 45
	pl.economy.points = 0; a.rounds = mag
	for i in 90:
		if i == 45: pl.economy.points = 5000
		if i % 8 == 0 and a.rounds > 0: a.rounds -= 1
		await _wait(1)
		await _snap(dir.path_join("clip"), "f_%03d.png" % i)
		await _wait(1)
	get_tree().quit()

## --v1015shots=<dir>: the whole HUD at once (full perks, timer chips, wall-gun prompt with the info line) - run it
## with VOZ_TOUCH=1 for the touch layout - plus world points popups old vs new and a clip (clip/f_###.png) of popups
## of every tier. Run with --fixed-fps 30. VOZ_PRESET=high|low.
func _v1015shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	if OS.get_environment("VOZ_TOUCH") != "": args["touch"] = "1"
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	game.throw_power(Node3D.new())
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	if OS.get_environment("VOZ_TOUCH") != "": tag += "_touch"
	game.round = 6
	for pk in Perks.ALL: pl.perks[pk] = true
	game.power.activate("doublepay"); game.power.activate("onetouch"); game.power.timers["onetouch"] = 2.4; game.power.timers["doublepay"] = 21.0
	await _wait(6); await _snap(dir, "v1015_%s_hud_idle.png" % tag)
	var frames: Array = game.map.find_children("*WallFrame*", "MeshInstance3D", true, false)
	var f0: MeshInstance3D = frames[0]
	var zface := (f0.mesh as BoxMesh).size.z <= 0.021
	var n := Vector3(0, 0, 1) if zface else Vector3(1, 0, 0)
	var c := f0.global_position
	if n.dot(-c) < 0.0: n = -n
	var feet := Vector3(c.x, 0.1, c.z) + n * 1.2
	pl.global_position = feet; pl.velocity = Vector3.ZERO
	var look := Vector3(c.x, 1.2, c.z)
	pl.yaw = atan2(-(look.x - feet.x), -(look.z - feet.z)); pl.pitch = 0.0
	pl.economy.points = 0
	await _wait(12); await _snap(dir, "v1015_%s_prompt_broke.png" % tag)
	pl.economy.points = 5000
	await _wait(12); await _snap(dir, "v1015_%s_prompt_rich.png" % tag)
	if tag.ends_with("_touch") or OS.get_environment("VOZ_TOUCH") != "":
		get_tree().quit(); return
	# world points popups: old yellow vs tiered, three gains side by side
	game.hud.visible = false
	var base := feet + Vector3(0, 1.3, 0) - n * 0.2
	_cap(base + n * 3.2 + Vector3(0, 0.1, 0), base, 50.0)
	var lat := Vector3.UP.cross(n).normalized()
	for on in [false, true]:
		PopupLook.enabled = on
		for k in 3:
			game.fx.points_popup(base + lat * (k - 1) * 0.9, [10, 60, 130][k])
		await _wait(10); await _snap(dir, "v1015_%s_popups_%s.png" % [tag, "new" if on else "old"])
		await _wait(40)
	PopupLook.enabled = true
	# clip: 90 frames (15 fps), a popup of a rotating tier every 10 frames
	for i in 90:
		if i % 10 == 0: game.fx.points_popup(base + lat * ((i / 10) % 3 - 1) * 0.9, [10, 60, 130][(i / 10) % 3])
		await _wait(1)
		await _snap(dir.path_join("clip"), "f_%03d.png" % i)
		await _wait(1)
	get_tree().quit()

## --v1016shots=<dir>: banners old vs new (four kinds), a long two-line info line old vs new, the wall-gun prompt with a
## long info line, and a clip (clip/f_###.png) of rotating banners. Run with --fixed-fps 30; VOZ_TOUCH=1 for the touch
## layout (prompt, long info line only); VOZ_PRESET=high|low.
func _v1016shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	if OS.get_environment("VOZ_TOUCH") != "": args["touch"] = "1"
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	var touch := OS.get_environment("VOZ_TOUCH") != ""
	if touch: tag += "_touch"
	game.round = 6
	var long_info := "Overcharge Forge and tonic machines are online. Hold USE on a barricade to rebuild it, and keep moving: the horde always finds a slow target."
	var texts := ["Round 6", "Power restored", "LAST STAND · bleeding out", "Quickhand Draught"]
	if not touch:
		for on in [false, true]:
			BannerLook.enabled = on
			for k in texts.size():
				game.hud.banner(texts[k], 30.0)
				await _wait(4); await _snap(dir, "v1016_%s_banner%d_%s.png" % [tag, k, "new" if on else "old"])
		BannerLook.enabled = true
		game.hud.banner("", 0.0)
	var frames: Array = game.map.find_children("*WallFrame*", "MeshInstance3D", true, false)
	var f0: MeshInstance3D = frames[0]
	var zface := (f0.mesh as BoxMesh).size.z <= 0.021
	var n := Vector3(0, 0, 1) if zface else Vector3(1, 0, 0)
	var c := f0.global_position
	if n.dot(-c) < 0.0: n = -n
	var feet := Vector3(c.x, 0.1, c.z) + n * 1.2
	pl.global_position = feet; pl.velocity = Vector3.ZERO
	var look := Vector3(c.x, 1.2, c.z)
	pl.yaw = atan2(-(look.x - feet.x), -(look.z - feet.z)); pl.pitch = 0.0
	pl.economy.points = 0
	for fit in ([true] if touch else [false, true]):
		PromptLook.fit_enabled = fit
		game.hud.info(long_info, 30.0)
		await _wait(12); await _snap(dir, "v1016_%s_info2_%s.png" % [tag, "new" if fit else "old"])
	PromptLook.fit_enabled = true
	if touch:
		pl.economy.points = 5000
		await _wait(12); await _snap(dir, "v1016_%s_info2_rich.png" % tag)
		get_tree().quit(); return
	# clip: 90 frames (15 fps), a banner of a rotating kind every 22 frames
	pl.global_position = Vector3(0, 0.1, 3); pl.yaw = 0.0
	game.hud.info("", 0.0)
	for i in 90:
		if i % 22 == 0: game.hud.banner(texts[(i / 22) % texts.size()], 1.5)
		await _wait(1)
		await _snap(dir.path_join("clip"), "f_%03d.png" % i)
		await _wait(1)
	get_tree().quit()

## --v1017shots=<dir>: touch banners (confined vs the old wide band), a long touch hint, and the downed plate (old text vs
## plate, bleeding out and getting up), plus a clip (clip/f_###.png) of the bleed-out bar draining. Run with --fixed-fps 30;
## VOZ_TOUCH=1 for the touch layout (banners, hint, downed); desktop does the downed shots and the clip. VOZ_PRESET=high|low.
func _v1017shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	if OS.get_environment("VOZ_TOUCH") != "": args["touch"] = "1"
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	var touch := OS.get_environment("VOZ_TOUCH") != ""
	if touch: tag += "_touch"
	game.round = 6
	for pk in Perks.ALL: pl.perks[pk] = true
	game.power.activate("doublepay"); game.power.activate("onetouch"); game.power.timers["onetouch"] = 9.0; game.power.timers["doublepay"] = 21.0
	await _wait(8)
	if touch:
		var texts := ["LAST STAND · bleeding out", "Power restored", "Round 7 · THE WARDEN"]
		var kinds := [BannerLook.Kind.DANGER, BannerLook.Kind.GOOD, BannerLook.Kind.DANGER]
		for on in [false, true]:
			BannerLook.touch_confine = on
			for k in texts.size():
				game.hud.banner(texts[k], 30.0, kinds[k])
				await _wait(4); await _snap(dir, "v1017_%s_banner%d_%s.png" % [tag, k, "new" if on else "old"])
		BannerLook.touch_confine = true
		game.hud.banner("", 0.0)
		game.hud.info("Overcharge Forge and tonic machines are online. Hold USE on a barricade to rebuild it, and keep moving: the horde always finds a slow target.", 30.0)
		await _wait(8); await _snap(dir, "v1017_%s_info_long_new.png" % tag)
		game.hud.info("", 0.0)
	# downed: without Lazarus (bleed out), then with it (getting up)
	pl.perks.erase("lazarus")
	pl.go_down(); game.hud.banner("", 0.0)
	for on in [false, true]:
		LastStandLook.enabled = on
		pl.last_stand.left = 7.0; await _wait(6); await _snap(dir, "v1017_%s_down_bleed_%s.png" % [tag, "new" if on else "old"])
	LastStandLook.enabled = true
	pl.last_stand.left = 2.0; await _wait(6); await _snap(dir, "v1017_%s_down_bleed_blink.png" % tag)
	pl.last_stand.will_revive = true; pl.last_stand.left = 3.0; await _wait(6); await _snap(dir, "v1017_%s_down_revive_new.png" % tag)
	if touch:
		get_tree().quit(); return
	pl.last_stand.will_revive = false; pl.last_stand.left = 9.0
	for i in 90:
		await _wait(1)
		await _snap(dir.path_join("clip"), "f_%03d.png" % i)
		await _wait(1)
		if pl.last_stand.left < 1.2: pl.last_stand.left = 1.2
	get_tree().quit()

## --v1018shots=<dir>: hit markers (all five kinds), damage arcs, the downed plate under an info line, wrapped touch banners
## (touch only) and a clip (clip/f_###.png) of rotating hit markers with damage arcs. Run with --fixed-fps 30; VOZ_TOUCH=1
## for the touch layout; VOZ_PRESET=high|low.
func _v1018shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	if OS.get_environment("VOZ_TOUCH") != "": args["touch"] = "1"
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	var touch := OS.get_environment("VOZ_TOUCH") != ""
	if touch: tag += "_touch"
	game.round = 6
	pl.global_position = Vector3(0, 0.1, 3); pl.yaw = 0.0; pl.pitch = 0.0
	if touch:
		var long_text := "Pact Stone: Endure one round unbroken"
		game.power.activate("doublepay"); game.power.activate("onetouch"); game.power.timers["onetouch"] = 9.0; game.power.timers["doublepay"] = 21.0
		await _wait(6)
		for on in [false, true]:
			BannerLook.touch_wrap = on
			game.hud.banner(long_text, 30.0, BannerLook.Kind.GOOD)
			await _wait(4); await _snap(dir, "v1018_%s_banner_long_%s.png" % [tag, "new" if on else "old"])
		BannerLook.touch_wrap = true
		game.hud.banner("", 0.0)
	# hit markers: body, head, armour, kill, headshot kill - old white/red vs the neon set
	var kinds := [[false, false, false], [false, true, false], [false, false, true], [true, false, false], [true, true, false]]
	for on in [false, true]:
		HitLook.enabled = on
		for k in kinds.size():
			game.hud.hitmarker(kinds[k][0], kinds[k][1], kinds[k][2])
			await _wait(2); await _snap(dir, "v1018_%s_hit%d_%s.png" % [tag, k, "new" if on else "old"])
			await _wait(14)
	HitLook.enabled = true
	# damage arcs: one front-right, one behind-left
	for on in [false, true]:
		DamageLook.enabled = on
		game.hud.dmg_marks.clear()
		game.hud.damage_flash(NAN, pl.global_position + Vector3(3.0, 0.0, -4.0))
		game.hud.damage_flash(NAN, pl.global_position + Vector3(-3.0, 0.0, 3.0))
		await _wait(3); await _snap(dir, "v1018_%s_arcs_early_%s.png" % [tag, "new" if on else "old"])
		await _wait(6); await _snap(dir, "v1018_%s_arcs_%s.png" % [tag, "new" if on else "old"])
		await _wait(40)
	DamageLook.enabled = true
	game.hud.dmg_marks.clear()
	# downed plate under an info line (the gap to the info line), old v10.17 geometry is the baseline build
	pl.perks.erase("lazarus")
	pl.go_down()
	game.hud.info("Overcharge Forge and tonic machines are online", 30.0)
	await _wait(8); await _snap(dir, "v1018_%s_down_banner_plate.png" % tag)
	game.hud.banner("", 0.0)
	pl.last_stand.left = 7.0; await _wait(6); await _snap(dir, "v1018_%s_down_info.png" % tag)
	if touch:
		get_tree().quit(); return
	pl.last_stand.left = 9.0
	game.hud.info("", 0.0)
	pl.revive(); game.hud.banner("", 0.0)
	# clip: a hit marker of a rotating kind every 8 frames, damage arcs every 30
	for i in 90:
		if i % 8 == 0:
			var kd: Array = kinds[(i / 8) % kinds.size()]
			game.hud.hitmarker(kd[0], kd[1], kd[2])
		if i % 30 == 4: game.hud.damage_flash(NAN, pl.global_position + Vector3([3.0, -3.0, 0.0][(i / 30) % 3], 0.0, [-4.0, 3.0, -5.0][(i / 30) % 3]))
		await _wait(1)
		await _snap(dir.path_join("clip"), "f_%03d.png" % i)
		await _wait(1)
	get_tree().quit()

## --v1024shots=<dir>: v10.24 review. Downed LAST STAND banner (old red-pink vs new magenta) on desktop and touch,
## the diner staircases from the floor and from the upper floor, and the Mystery Crate reveal (name hidden vs shown),
## plus a clip of the crate roll and reveal. VOZ_PRESET=high|low, VOZ_TOUCH=1.
func _v1024shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	if OS.get_environment("VOZ_TOUCH") != "": args["touch"] = "1"
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	var touch := OS.get_environment("VOZ_TOUCH") != ""
	if touch: tag += "_touch"
	game.round = 6
	pl.global_position = Vector3(0, 0.1, 3); pl.yaw = 0.0; pl.pitch = 0.0
	pl.perks.erase("lazarus")
	pl.go_down()
	game.hud.info("Overcharge Forge and tonic machines are online", 30.0)
	for on in [false, true]:
		BannerLook.stand_split = on
		game.hud.banner("LAST STAND", 30.0, BannerLook.Kind.STAND)
		await _wait(8); await _snap(dir, "v1024_%s_down_%s.png" % [tag, "new" if on else "old"])
	BannerLook.stand_split = true
	game.hud.banner("", 0.0)
	if touch:
		get_tree().quit(); return
	pl.revive(); game.hud.banner("", 0.0); game.hud.info("", 0.0)
	await _wait(10)
	# stairs from the floor, facing the two staircases
	pl.global_position = Vector3(-3.4, 0.1, 6.2); pl.yaw = 0.0; pl.pitch = 0.12; pl.velocity = Vector3.ZERO
	await _wait(20); await _snap(dir, "v1024_%s_stairs_floor.png" % tag)
	# upper floor, looking back toward the stair heads
	pl.global_position = Vector3(-3.4, FacilityMap.UPPER_Y + 0.1, -6.5); pl.yaw = PI; pl.pitch = -0.05; pl.velocity = Vector3.ZERO
	await _wait(20); await _snap(dir, "v1024_%s_stairs_upper.png" % tag)
	# crate reveal
	var cn: CrateNode = game.crate_node
	var cp: Vector3 = cn.global_position
	var fwd := Vector3(sin(cn.rotation.y), 0, cos(cn.rotation.y))
	var eye := cp + fwd * 3.4
	pl.global_position = Vector3(eye.x, cp.y + 0.1, eye.z)
	var to := cp + Vector3.UP * 1.4 - (pl.global_position + Vector3.UP * 1.6)
	pl.yaw = atan2(-to.x, -to.z); pl.pitch = atan2(to.y, Vector2(to.x, to.z).length()); pl.velocity = Vector3.ZERO
	await _wait(20); await _snap(dir, "v1024_%s_crate_idle.png" % tag)
	cn.move_after = false
	cn.start("rifle")
	for i in 150:
		await _wait(1)
		if i % 2 == 0: await _snap(dir.path_join("clip"), "f_%03d.png" % (i / 2))
		if cn.state == CrateNode.State.READY and i > 0 and not cn.name_lbl.visible and CrateLook.enabled: pass
	var base := 75
	for on in [false, true]:
		CrateLook.enabled = on
		cn.name_lbl.visible = on and cn.state == CrateNode.State.READY
		await _wait(4); await _snap(dir, "v1024_%s_crate_ready_%s.png" % [tag, "new" if on else "old"])
		for j in 8:
			await _wait(1)
			await _snap(dir.path_join("clip"), "f_%03d.png" % (base + (0 if not on else 8) + j))
	get_tree().quit()

## --v8shots=<dir>: menu, the Service Passage door prompt, the between-round countdown and the results screen.
func _v8shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _wait(30); await _snap(dir, "v8_01_menu.png")
	start_game()
	game.allow_tutorial = false; game.god_mode = true
	var pl := game.player
	await _wait(20)
	game.auto_rounds = false
	game.throw_power(Node3D.new()); game.map.open_door("east"); game.facility.open_doors["east"] = true
	pl.economy.points = 600
	pl.global_position = Vector3(25.0, 0.1, -6.2); pl.yaw = 0.0; pl.pitch = 0.05; pl.velocity = Vector3.ZERO
	await _wait(70)
	await _snap(dir, "v8_02_service_door_prompt.png")
	game.auto_rounds = true; game.intermission = 6.0
	pl.global_position = Vector3(0, 0.1, 5); pl.yaw = 0.0; pl.pitch = 0.0
	pl.loadout.give(Weapons.make("scatter"))
	await _wait(40)
	await _snap(dir, "v8_03_countdown_shotgun.png")
	game.round = 7; game.kills = 96; game.stats.kills = 96; game.stats.headshots = 31; game.stats.points_earned = 11840
	game.high = HighScore.new("user://v8shots_highscore.cfg")
	game.on_player_bled_out(pl)
	await _wait(6)
	await _snap(dir, "v8_04_results.png")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://v8shots_highscore.cfg"))
	get_tree().quit()

## --town=<dir>: first-person review shots of the town from the real player camera (weapon + HUD on),
## before the generator runs and again with power on. VOZ_TOWN_ONLY=<prefix> limits the set,
## VOZ_TOWN_ZOMBIES=1 stands a few walkers in each view to judge enemy readability.
const TOWN_VIEWS := [
	["01_diner_spawn", Vector3(0, 0.1, 3), 0.0, 0.0],
	["02_diner_counter", Vector3(-3, 0.1, 2.5), -1.0, 0.0],
	["03_diner_windows", Vector3(4, 0.1, -3), 2.3, 0.02],
	["04_alley_from_diner", Vector3(0, 0.1, -11.6), 0.25, 0.06],
	["05_alley_to_garage", Vector3(-7.5, 0.1, -21), -1.75, 0.1],
	["06_garage_bay", Vector3(11.6, 0.1, -11.6), -0.75, 0.0],
	["07_garage_forge", Vector3(19.5, 0.1, -18.5), 0.25, 0.04],
	["08_store", Vector3(11.4, 0.1, 8.2), -0.66, 0.0],
	["09_store_front", Vector3(22.5, 0.1, 2.6), -1.9, 0.02],
	["10_street_north", Vector3(35, 0.1, 8.4), 0.05, 0.08],
	["11_street_from_store", Vector3(27.6, 0.1, 0), -1.0, 0.12],
	["12_street_south", Vector3(36, 1.5, -12.6), PI + 0.1, 0.0],
	["13_street_skyline", Vector3(29, 0.1, -7), -2.3, 0.3],
	["14_courtyard", Vector3(36, 0.1, 11.6), PI, 0.05],
	["15_courtyard_tent", Vector3(28.5, 0.1, 21.5), -1.2, 0.05],
	["16_side_alley", Vector3(27.5, 0.1, 12.2), PI / 2, 0.05],
]
func _town(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	start_game()
	game.auto_rounds = false; game.allow_tutorial = false; game.god_mode = true
	await _wait(12)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	var kinds := {}
	for n in game.map.find_children("*", "GeometryInstance3D", true, false):
		var key: String = "town" if n.name.begins_with("Town_") else ("mm" if n is MultiMeshInstance3D else ("particles" if n is CPUParticles3D else ("label" if n is Label3D else "mesh")))
		kinds[key] = kinds.get(key, 0) + 1
	print("[town] geometry nodes: ", kinds)
	for d in Facility.DOORS: game.map.open_door(d); game.facility.open_doors[d] = true
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(80)
	var only := OS.get_environment("VOZ_TOWN_ONLY")
	for pass_i in 2:
		if pass_i == 1:
			if OS.get_environment("VOZ_TOWN_POWER") == "0": break
			game.throw_power(Node3D.new()); await _wait(170)
		for v in TOWN_VIEWS:
			if only != "" and not v[0].begins_with(only): continue
			pl.global_position = v[1]; pl.yaw = v[2]; pl.pitch = v[3]; pl.velocity = Vector3.ZERO
			var zs := []
			if OS.get_environment("VOZ_TOWN_ZOMBIES") != "":
				var fwd := Vector3(-sin(v[2]), 0, -cos(v[2])); var right := Vector3(cos(v[2]), 0, -sin(v[2]))
				for i in 3:
					var z: Zombie = game.spawn_zombie("", "walker")
					z.state = Zombie.State.CHASE; z.model.position.y = 0.0; z.model.rotation.x = 0.0; z.set_physics_process(false)
					z.global_position = v[1] + fwd * (4.5 + i * 3.5) + right * (i - 1) * 1.3; z.global_position.y = 0.05
					var dv: Vector3 = v[1] - z.global_position; z.rotation.y = atan2(-dv.x, -dv.z); z.model.rotation.y = PI; z._locomotion(); zs.append(z)
			await _wait(10)
			await _snap(dir, "%s_%s.png" % [v[0], "power" if pass_i == 1 else "dusk"])
			print("[town] %s %s draw_calls=%d primitives=%d objects=%d" % [v[0], "power" if pass_i == 1 else "dusk", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)])
			for z in zs:
				if is_instance_valid(z): z.queue_free()
			game.zombies.clear()
	get_tree().quit()

## `godot --headless --fixed-fps 60 -- --check`: scene-level self-check (see scripts/game/self_check.gd).
func _check() -> void:
	args["touch"] = "1"
	var sc := SelfCheck.new(); sc.main = self; add_child(sc)

func _snap(dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(name))
	print("saved ", dir.path_join(name))

## Touch HUD captures at 16:9, 19.5:9 and 20:9 (simulated notch + gesture bar on the tall phones),
## near a wall-buy so the contextual USE button shows, plus the Settings > Controls editor.
func _hud(dir: String, prefix: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	args["touch"] = "1"
	start_game()
	game.auto_rounds = false; game.allow_tutorial = false; game.god_mode = true
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(40)
	pl.bot_input = null
	pl.global_position = Vector3(-6, 0.1, 6)   # pre-power on purpose: proves the v7.1 lighting fix; pl.yaw = -2.4; pl.pitch = -0.05; pl.velocity = Vector3.ZERO
	for a in [["16x9", Vector2i(1456, 819), 0.0, 0.0], ["19_5x9", Vector2i(1774, 819), 0.052, 0.054], ["20x9", Vector2i(1820, 819), 0.046, 0.044]]:
		get_window().size = a[1]
		await _wait(12)
		var t = game.touch
		if "safe_override" in t:
			var sz: Vector2 = t.size
			t.safe_override = Rect2(Vector2(sz.x * a[2], 0), Vector2(sz.x * (1.0 - 2.0 * a[2]), sz.y * (1.0 - a[3])))
			t.set_use_available(true); t._layout()
		await _wait(8)
		await _snap(dir, "%shud_%s.png" % [prefix, a[0]])
	if ClassDB.class_exists("ControlsEditor") or ResourceLoader.exists("res://scripts/game/controls_editor.gd"):
		var ce = load("res://scripts/game/controls_editor.gd").open(game.hud, game.settings, func(): pass)
		await _wait(10)
		ce.preview.safe_override = game.touch.safe_override; ce.preview._layout()
		await _wait(4)
		await _snap(dir, "%scontrols_editor_20x9.png" % prefix)
	get_tree().quit()

func _wait(n: int) -> void:
	for i in n: await get_tree().process_frame

func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _wait(40); await _snap(dir, "01_menu.png")
	args["touch"] = "1"
	start_game()
	game.auto_rounds = false
	game.allow_tutorial = false
	await _wait(30)
	game.round = 3
	var pl := game.player
	game.god_mode = true  # screenshot run only: keep the camera alive under slow software rendering
	# 02: intake horde through the west window, hip-fire with blood
	pl.global_position = Vector3(-4, 0.1, 2); pl.yaw = PI / 2 + 0.25; pl.pitch = -0.05
	for id in ["w_west", "w_west", "w_south", "w_west"]: game.spawn_zombie(id)
	await _wait(200)
	for i in 6:
		pl.try_fire(false); await _wait(6)
	await _wait(2)
	await _snap(dir, "02_intake_horde.png")
	# 03: power on, lab with neon perk + catwalk + crate
	game.throw_power(Node3D.new())
	for z in game.zombies.duplicate(): z.queue_free()
	game.zombies.clear()
	game.map.open_door("east")
	pl.global_position = Vector3(12.5, 0.1, 4.5); pl.yaw = -0.9; pl.pitch = 0.08
	game.crate_node.start("nova"); 
	await _wait(240)
	await _snap(dir, "03_lab_power_crate.png")
	# 04: ADS sight picture with the upgraded wonder weapon in the yard
	game.map.open_door("yard")
	pl.loadout.give(Weapons.make("rifle")); pl.apply_reload_perk()
	pl.global_position = Vector3(30, 0.1, 4); pl.yaw = -PI / 2 + 0.25; pl.pitch = 0.0
	game.spawn_zombie("w_yard_s"); game.spawn_zombie("w_yard_n")
	pl.touch.ads = true
	await _wait(220)
	await _snap(dir, "04_yard_ads.png")
	pl.touch.ads = false
	for z in game.zombies.duplicate(): z.queue_free()
	game.zombies.clear()
	# 05: cold storage Overcharge Forge animated
	game.map.open_door("cold")
	pl.global_position = Vector3(18, 0.1, -19.5); pl.yaw = 0.0; pl.pitch = 0.12
	await _wait(90)
	await _snap(dir, "05_forge.png")
	# 06: grenade + round change tint
	pl.global_position = Vector3(-2, 0.1, 4); pl.yaw = PI / 2; pl.pitch = -0.1
	game.spawn_zombie("w_west"); game.spawn_zombie("w_west")
	await _wait(160)
	game.explode(pl, Vector3(-7, 0.5, 4), 4.5, 50)
	game.tint = 1.0; game.hud.round_flash(); game.hud.banner("Round 4", 3.0)
	await _wait(8)
	await _snap(dir, "06_explosion_round.png")
	# 07: power-up drop + active timers on the HUD
	for z in game.zombies.duplicate(): z.queue_free()
	game.zombies.clear()
	pl.global_position = Vector3(-1, 0.1, 4); pl.yaw = PI / 2; pl.pitch = -0.25
	game._spawn_drop("onetouch", Vector3(-4, 0.4, 4))
	game.collect_power("doublepay")
	await _wait(60)
	await _snap(dir, "07_powerup.png")
	# 08: crate rolling / Phantom bust
	pl.global_position = Vector3(12.5, 0.1, 4.5); pl.yaw = -0.9; pl.pitch = 0.08
	game.crate_node.move_after = true; game.crate_node.start("nova"); game.crate_node.t = 0.05
	pl.global_position = game.crate_node.global_position + Vector3(0, 0.1, 3.2); pl.yaw = 0.0; pl.pitch = 0.15
	await _wait(14)
	await _snap(dir, "08_crate.png")
	# 09: last stand
	game.god_mode = false
	pl.global_position = Vector3(-1, 0.1, 4); pl.yaw = PI / 2; pl.pitch = 0.0
	pl.health = 1.0; pl.take_damage(50.0)
	await _wait(6)
	await _snap(dir, "09_last_stand.png")
	get_tree().quit()

## Headless playtest: `godot --headless --fixed-fps 60 -- --sim=10` (bot plays rounds 1..N, prints a report).
func _sim(n: int) -> void:
	if args.has("net-host") or args.has("net-join"):
		await _net_sim(n); return
	await _wait(5)
	start_game()
	await _wait(5)
	if args.has("simround"):   # clip mode: jump in at a busier round
		game.round = int(args["simround"]) - 1; game.intermission = 1.0
		game.player.economy.points = 1500
	var b := BotDriver.new(); b.game = game; b.max_rounds = n
	game.add_child(b)
	# v11.0 co-op M1: --players=N adds N-1 bot teammates (one process, no network)
	for i in range(1, clampi(int(args.get("players", "1")), 1, Coop.MAX_PLAYERS)):
		var mate := game.add_teammate(Vector3(1.2 * i, 0.1, 3.0))
		var mb := BotDriver.new(); mb.game = game; mb.pl = mate; mb.lead = false; mb.max_rounds = n
		game.add_child(mb)
	if args.has("simquit"):   # movie/clip mode: stop after N seconds of game time
		await get_tree().create_timer(float(args["simquit"]), true, true).timeout
		get_tree().quit()

## v10.34 co-op M2 CI test: `--sim=10 --net-host --speed=3` in one process and
## `--sim=10 --net-join=127.0.0.1 --speed=3` in another. Two bots play over ENet on this machine; the host
## prints the usual report plus the measured bandwidth, the joining bot exits when the host ends the match.
## --speed runs game time faster than the clock (both processes alike) with the physics step kept at 1/60 s.
func _net_sim(n: int) -> void:
	await _wait(5)
	var speed := clampf(float(args.get("speed", "1")), 1.0, 6.0)
	var wall := Time.get_ticks_msec()
	if args.has("net-host"):
		if net.host(selected) != OK: print("[net] host failed: ", net.status); get_tree().quit(4); return
		print("[net] hosting on UDP %d" % NetCodec.PORT)
		while net.lobby.size() < 2:
			await get_tree().process_frame
			if Time.get_ticks_msec() - wall > 60000: print("[net] nobody joined"); get_tree().quit(4); return
		net.begin()
	else:
		if net.join(args["net-join"], selected) != OK: print("[net] join failed: ", net.status); get_tree().quit(4); return
		while not net.started:
			await get_tree().process_frame
			if not net.active(): return   # closed: _on_net_closed quits
			if Time.get_ticks_msec() - wall > 60000: print("[net] no start from the host"); get_tree().quit(4); return
	while game == null or not is_instance_valid(game) or game.net == null: await get_tree().process_frame
	await _wait(3)
	if speed > 1.0:
		Engine.time_scale = speed; Engine.physics_ticks_per_second = int(60 * speed); Engine.max_physics_steps_per_frame = int(8 * speed)
	var b := BotDriver.new(); b.game = game; b.max_rounds = n
	if net.is_client(): b.pl = game.player; b.lead = false
	game.add_child(b)
	if net.is_host(): return   # the lead bot reports, tells the other phone and quits
	while net.end_reason < 0 and net.active(): await get_tree().process_frame
	var bw := net.bandwidth()
	print("[net] client: rounds seen %d · spawns %d · kills seen %d · snapshots %d · hits sent %d · bad packets %d · down %.2f KB/s · up %.2f KB/s (payload, per game second)" % [
		game.round, net.stats.spawns, net.stats.kills, net.stats.snaps, net.stats.hits_sent, net.stats.bad, bw.down_kbps, bw.up_kbps])
	var nc: Dictionary = game.net_counts
	print("[net] client: downs %d · revived %d · bled out %d · back %d" % [nc.downs, nc.revived, nc.bled_out, nc.back])
	print("[net] this phone's player: downs %d · revived %d · bled out %d" % [game.player.times.down, game.player.times.revived, game.player.times.bled_out])
	var guns: Array = []
	for sl in game.player.loadout.slots: guns.append(sl.weapon.id)
	print("[net] this phone's purchases: spends %d totaling %d · doors opened by the host's word %d · world updates %d · guns %s · perks %s" % [net.stats.spends, net.stats.spent, game.net_doors_opened, net.stats.worlds, str(guns), str(game.player.perks.keys())])
	print("[net] this phone's link: dropped %d · came back %d" % [int(net.stats.get("drops_seen", 0)), int(net.stats.get("rejoins", 0))])
	print("[net] this phone: power-ups seen %d · gear drops seen %d · effects sent %d · game over seen %s" % [int(net.stats.get("drops", 0)), int(net.stats.get("gear_drops", 0)), int(net.stats.get("effects_sent", 0)), str(game.over)])
	var ok: bool = net.end_reason == NetCodec.End.SIM_DONE and game.round >= n and net.stats.hits_sent > 0 and net.stats.bad == 0
	get_tree().quit(0 if ok else 2)

# ------------------------------------------------------------------ scripted 30 s trailer route
## --clip=<dir>: a directed camera route through the action (run with --fixed-fps 30 --write-movie).
## Horde at the west window (round 6 alarms) -> Mystery Crate -> Overcharge Forge -> power-up.
## Also saves six stills into <dir>. God mode keeps the camera alive; everything else is live gameplay.
var _clip_pl: Player

func _aim_at(p: Vector3, k: float) -> void:
	var v := p - _clip_pl.cam.global_position
	var ty := atan2(-v.x, -v.z); var tp := atan2(v.y, Vector2(v.x, v.z).length())
	_clip_pl.yaw = lerp_angle(_clip_pl.yaw, ty, k); _clip_pl.pitch = lerpf(_clip_pl.pitch, tp, k)

func _nearest_zombie() -> Zombie:
	var best: Zombie = null; var bd := 1e9
	for z in game.zombies:
		if not is_instance_valid(z) or z.state == Zombie.State.DEAD or z.state == Zombie.State.RISE: continue
		var d: float = z.global_position.distance_to(_clip_pl.global_position)
		if d < bd: bd = d; best = z
	return best

## Move the player along a straight line over n frames while looking at [look] (or fighting).
func _glide(to: Vector3, look: Vector3, n: int, fight := false) -> void:
	var from := _clip_pl.global_position
	for i in n:
		var t := smoothstep(0.0, 1.0, float(i + 1) / n)
		_clip_pl.global_position = from.lerp(to, t)
		var z := _nearest_zombie() if fight else null
		if z:
			_aim_at(z.global_position + Vector3.UP * (Zombie.HEAD_Y - 0.05 if not z.crawler else 0.35), 0.16)
			_clip_pl.bot_input.fire = _clip_pl.ammo().rounds > 0 and Engine.get_process_frames() % 2 == 0
			if _clip_pl.ammo().rounds == 0 and not _clip_pl.ammo().reloading(): _clip_pl.reload()
		else:
			_aim_at(look, 0.08)
			_clip_pl.bot_input.fire = false
		await get_tree().process_frame

func _clip(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	args["touch"] = "1"
	start_game()
	game.auto_rounds = false
	game.allow_tutorial = false
	game.god_mode = true
	await _wait(5)
	var pl := game.player; _clip_pl = pl
	pl.bot_input = {mv = Vector2.ZERO, fire = false, ads = false, use = false, sprint = false}
	pl.economy.points = 12000
	pl.loadout.give(Weapons.make("rifle")); pl.apply_reload_perk()
	game.round = 3
	game.hud.tally_flip(3)
	game.throw_power(Node3D.new())
	if OS.get_environment("VOZ_CLIP_GEAR") != "":
		pl.global_position = Vector3(0.0, 0.1, 7.0); await _wait(10)
		get_tree().create_timer(120.0).timeout.connect(get_tree().quit)
		await _clip_gear(dir, pl); return
	if OS.get_environment("VOZ_CLIP_REAPER") != "":
		pl.economy.points += 40000; pl.loadout.give(Weapons.make(Weapons.ALIEN)); pl.apply_reload_perk()
		pl.global_position = Vector3(-6.0, 0.1, -24.0); await _wait(20)
		await _clip_reaper(dir, pl); return
	# A: window tear-down + climb-in (0-10 s): walkers rip planks one by one, then haul over the sill
	var win: WindowBarricade = game.map.windows["w_west"]
	var inward := (win.inside_point - win.outside_point); inward.y = 0; inward = inward.normalized()
	var watch := win.inside_point + inward * 6.0; watch.y = 0.1
	pl.global_position = watch; pl.yaw = atan2(inward.x, inward.z); pl.pitch = 0.0
	win.bar.damage(win.bar.plank_hp * maxi(win.bar.planks() - 4, 0)); win.refresh()
	var walkers := []
	for k in 3:
		var z := game.spawn_zombie("w_west", "walker")
		if z:
			z.drop_in = false; z.global_position = win.outside_point + Vector3(randf_range(-0.5, 0.5), 0, 0) - inward * (0.3 + k * 0.9)
			z.state = Zombie.State.TO_WINDOW; z.gait = Gait.Tier.WALK; z.runner = false; walkers.append(z)
	await _wait(1)
	for k in walkers.size():
		var z: Zombie = walkers[k]
		if is_instance_valid(z): z.model.position.y = 0.0; z.model.rotation.x = 0.0; z.global_position = win.outside_point + Vector3(randf_range(-0.4, 0.4), 0, 0) - inward * (0.2 + k * 0.7)
	await _glide(watch, win.center() + Vector3.UP * 0.2, 120)
	await _snap(dir, "01_window_teardown.png")
	await _glide(watch - inward * 0.1, win.center(), 110)
	await _snap(dir, "02_climb_in.png")
	await _glide(watch - inward * 0.1, win.center() - Vector3.UP * 0.3, 60)
	# B: ADS zoom, recoil kick, muzzle flash, hitmarkers, impact sounds (10-17 s)
	pl.bot_input.ads = true
	await _glide(watch - inward * 0.2, win.center(), 25, true)
	await _snap(dir, "03_ads_recoil_muzzle_flash.png")
	await _glide(watch - inward * 0.3, win.center(), 35, true)
	await _snap(dir, "04_hitmarker.png")
	await _glide(watch - inward * 0.4, win.center(), 120, true)
	pl.bot_input.ads = false; pl.bot_input.fire = false
	for z in game.zombies.duplicate():
		if is_instance_valid(z) and z.state != Zombie.State.DEAD: z.take_damage(z.hp + 1, true, pl, "head", inward * 5.0)
	# C: buy a door with points (17-23 s): judder, slide, dust, rumble
	var door: Node3D = game.map.doors["north"]
	var dp := door.global_position; var back := Vector3(0.6, 0, 0.4) - Vector3(dp.x, 0, dp.z)
	back = back.normalized() if back.length() > 0.1 else Vector3(0, 0, 1)
	pl.global_position = Vector3(dp.x, 0.1, dp.z) + back * 3.0
	await _glide(Vector3(dp.x, 0.1, dp.z) + back * 2.6, dp + Vector3.UP * 1.3, 40)
	await _snap(dir, "05_door_price.png")
	game.buy_door(pl, "north")
	await _glide(Vector3(dp.x, 0.1, dp.z) + back * 2.4, dp + Vector3.UP * 1.0, 40)
	await _snap(dir, "06_door_opening.png")
	await _glide(Vector3(dp.x, 0.1, dp.z) + back * 1.5, dp + Vector3.UP * 1.2 - back * 4.0, 90)
	# D: atmospheric round sting + touch HUD (23-30 s)
	game.round = 4
	game.hud.banner("Round 4", 3.0); game.hud.round_flash(); game.hud.tally_flip(4)
	game.sfx.play("round_start_v6", -1); game.duck_music(5.0); pl.add_trauma(0.45)
	await _glide(Vector3(dp.x, 0.1, dp.z) - back * 1.0, dp + Vector3.UP * 1.2 - back * 8.0, 45)
	await _snap(dir, "07_round_sting_touch_hud.png")
	await _wait(60)
	# v7.2 extension (~19 s): reload + weapon switch, then a tour of the per-area mood lighting.
	var cpl = game.player
	cpl.reload(); await _wait(40); await _snap(dir, "08_reload.png")
	await _wait(30); cpl.swap(); await _wait(12); await _snap(dir, "09_weapon_switch.png")
	await _wait(30)
	await _glide(Vector3(-6, 0.1, -12.5), Vector3(-9, 1.2, -15), 140)
	await _snap(dir, "10_generator_mood.png")
	await _glide(Vector3(12, 0.1, 8), Vector3(16, 1.2, 4), 140)
	await _snap(dir, "11_lab_mood.png")
	await _glide(Vector3(32, 0.1, 14), Vector3(30, 1.0, 18), 120, true)
	await _snap(dir, "12_pump_mood.png")
	await _glide(Vector3(36, 0.1, -4), Vector3(40, 1.2, -10), 90)
	await _snap(dir, "13_yard_decals.png")
	await _wait(30)
	# v7.7 (~12 s): a legless zombie_b crawler hauling itself under a lamp's light pool, then a window repair.
	pl.global_position = Vector3(0, 0.1, 5.5)
	var cz: Zombie = game.spawn_zombie("", "walker")
	while cz.variant != "zombie_b": game.zombies.erase(cz); cz.free(); cz = game.spawn_zombie("", "walker")
	cz.drop_in = false; cz.global_position = Vector3(0.4, 0.05, -2.5); cz.state = Zombie.State.CHASE
	cz.model.position.y = 0.0; cz.model.rotation.x = 0.0; cz.make_crawler()
	await _glide(Vector3(0, 0.1, 5.5), Vector3(0.4, 0.2, -1.5), 60)
	await _snap(dir, "14_crawler_light_pool.png")
	await _glide(Vector3(0, 0.1, 5.8), cz.global_position + Vector3.UP * 0.2, 90)
	await _snap(dir, "15_crawler_closer.png")
	await _glide(Vector3(0, 0.1, 6.0), cz.global_position + Vector3.UP * 0.2, 60)
	if is_instance_valid(cz) and cz.state != Zombie.State.DEAD: cz.take_damage(cz.hp + 1, true, pl, "head", Vector3.BACK * 3.0)
	var rw: WindowBarricade = game.map.windows["w_west"]
	var rin := (rw.inside_point - rw.outside_point); rin.y = 0; rin = rin.normalized()
	rw.bar.damage(rw.bar.plank_hp * rw.bar.planks()); rw.refresh()
	pl.global_position = rw.inside_point + rin * 0.6; pl.global_position.y = 0.1
	await _glide(pl.global_position, rw.center() + Vector3.UP * 0.1, 20)
	for k in rw.bar.max_planks:
		game.repair_window(pl, rw)
		await _wait(4)
		if k == 2: await _snap(dir, "16_repair_slam.png")
		await _glide(pl.global_position, rw.center() + Vector3.UP * 0.1, 18)
	await _snap(dir, "17_repaired.png")
	await _wait(20)
	# v7.8 (~12 s): Mystery Crate roll -> beam, pulses, gold reveal; then ADS under a lamp (grip + light pool)
	var cn: CrateNode = game.crate_node
	var cfront := cn.global_position + cn.global_basis.z * 3.4; cfront.y = 0.1
	pl.global_position = cfront
	await _glide(cfront, cn.global_position + Vector3.UP * 1.2, 15)
	cn.move_after = false; cn.start("lmg")
	await _glide(cfront, cn.global_position + Vector3.UP * 1.4, 70)
	await _snap(dir, "18_crate_rolling_beam.png")
	await _glide(cfront, cn.global_position + Vector3.UP * 1.3, int(CrateNode.ROLL_TIME * 30) - 70 + 6)
	await _snap(dir, "19_crate_reveal_flash.png")
	await _glide(cfront, cn.global_position + Vector3.UP * 1.3, 50)
	cn.close()
	pl.global_position = Vector3(0, 0.1, 4.5)
	await _glide(Vector3(0, 0.1, 4.5), Vector3(0, 0.0, -1.5), 40)
	await _snap(dir, "20_light_pool.png")
	pl.bot_input.ads = true
	await _glide(Vector3(0, 0.1, 4.3), Vector3(0, 0.9, -6), 45)
	await _snap(dir, "21_ads_support_grip.png")
	pl.bot_input.ads = false
	await _wait(20)
	# v7.9 (~8 s): perk drink at Iron Hide Tonic, then the power-on wave from the lever in the dark
	pl.global_position = Vector3(-6.2, 0.1, -14.0)
	await _glide(pl.global_position, Vector3(-8.8, 1.3, -14.0), 15)
	pl.perks.erase("ironhide"); game.buy_perk(pl, "ironhide")
	await _glide(pl.global_position, Vector3(-8.8, 1.3, -14.0), 14)
	await _snap(dir, "22_perk_drink_raise.png")
	await _glide(pl.global_position, Vector3(-8.8, 1.3, -14.0), 12)
	await _snap(dir, "23_perk_drink_tip.png")
	await _glide(pl.global_position, Vector3(-8.8, 1.3, -14.0), 40)
	if game.map.find_child("Lever", true, false): game.map.find_child("Lever", true, false).rotation.x = 0.6
	game.facility.power_on = false; game.map.set_power(false); game.env.ambient_light_energy = 0.25
	var lever: Node3D = game.map.find_child("Lever", true, false)
	var lp := lever.global_position if lever else Vector3(-6, 1.5, -12.5)
	pl.global_position = Vector3(lp.x + 3.0, 0.1, lp.z + 6.0)
	await _glide(pl.global_position, lp + Vector3(0, -0.4, 0), 30)
	game.throw_power(lever if lever else Node3D.new())
	await _wait(3)
	await _snap(dir, "24_power_flash.png")
	pl.global_position = Vector3(0, 0.1, 7.0)   # intake: two ceiling lamps in a line catch the wave
	await _glide(pl.global_position, Vector3(0, 2.6, -18), 6)
	await _snap(dir, "25_power_wave.png")
	await _glide(pl.global_position, Vector3(0, 2.4, -18), 60)
	await _snap(dir, "26_power_on.png")
	await _wait(20)
	# v7.10: a zombie claws up out of the floor in front of the camera
	for z0 in game.zombies.duplicate(): if is_instance_valid(z0): z0.queue_free()
	game.zombies.clear()
	pl.global_position = Vector3(0, 0.1, 6.0); await _glide(pl.global_position, Vector3(0, 0.6, 2.5), 12)
	var rz: Zombie = game.spawn_zombie("", "walker")
	rz.drop_in = false; rz.state = Zombie.State.RISE; rz.t = Zombie.RISE_TIME; rz.model.position.y = -1.8
	rz.global_position = Vector3(0, 0.05, 2.5); rz.rotation.y = 0.0
	game.fx.dirt_burst(rz.global_position)
	await _wait(20)
	await _snap(dir, "27_ground_rise.png")
	await _wait(40)
	rz.set_physics_process(false); rz.state = Zombie.State.CHASE; rz.model.position.y = 0.0; rz.model.rotation.x = 0.0
	await _glide(pl.global_position, rz.global_position + Vector3(0, 1.6, 0), 10)
	# headshot: the head bone whips back on top of the animation
	rz.take_damage(1, true, pl, "head", Vector3(0, 0, -6))
	await _wait(3)
	await _snap(dir, "28_head_snap.png")
	await _wait(30)
	rz.take_damage(1, false, pl, "body", Vector3(4, 0, -4))
	await _wait(4)
	await _snap(dir, "29_body_flinch.png")
	await _wait(25)
	# round change: blood-red number slams into the centre with the new sting
	game.hud.round_flash(); game.hud.tally_flip(game.round + 1); game.hud.round_slam(game.round + 1)
	game.sfx.play("round_sting_v10", -2); pl.add_trauma(0.45)
	await _wait(5)
	await _snap(dir, "30_round_slam.png")
	await _wait(25)
	await _snap(dir, "31_round_hold.png")
	await _wait(60)
	# v7.11: a blast tears the legs off (crawler), then a drop grab flash, then the last-zombie cue
	if is_instance_valid(rz): rz.queue_free()
	game.zombies.clear()
	var gz: Zombie = game.spawn_zombie("", "walker")
	gz.state = Zombie.State.CHASE; gz.model.position.y = 0.0; gz.model.rotation.x = 0.0
	gz.global_position = Vector3(0, 0.05, 3.0); gz.set_physics_process(false); gz.max_hp = 100000; gz.hp = 100000
	await _glide(pl.global_position, gz.global_position + Vector3(0, 1.0, 0), 10)
	gz.explosive_hit = true; gz.take_damage(500, false, pl, "body", Vector3(0, 2, -3)); gz.explosive_hit = false
	game.fx.explosion(gz.global_position + Vector3(0, 0.3, 0.4), 1.5)
	await _wait(6)
	await _snap(dir, "32_blast_gib.png")
	await _wait(40)
	await _snap(dir, "33_gib_crawler.png")
	game.collect_power("doublepay")
	await _wait(4)
	await _snap(dir, "34_pickup_flash.png")
	await _wait(60)
	game.to_spawn = 0; game.last_cue_round = -1
	game._last_zombie_cue(gz)
	await _wait(30)
	await _snap(dir, "35_last_zombie.png")
	await _wait(30)
	# v7.12: points pop beside the crosshair (hit, kill, headshot kill)
	game.hud.points_pop(10); await _wait(4); game.hud.points_pop(50); await _wait(4); game.hud.points_pop(100)
	await _wait(5)
	await _snap(dir, "36_points_pops.png")
	await _wait(30)
	# v7.12: a late-round walker that has hunted long enough breaks into a leaning sprint
	if is_instance_valid(gz): gz.queue_free()
	game.zombies.clear()
	pl.global_position = Vector3(0, 0.1, 7.0)
	var sz: Zombie = game.spawn_zombie("", "walker")
	sz.state = Zombie.State.CHASE; sz.model.position.y = 0.0; sz.global_position = Vector3(0, 0.05, -6.0)
	sz.spawn_round = 12; sz.gait = Gait.Tier.WALK; sz.chase_time = 60.0; sz.max_hp = 100000; sz.hp = 100000
	await _glide(pl.global_position, Vector3(0, 1.0, -6.0), 8)
	await _wait(20)
	await _snap(dir, "37_sprint_ramp.png")
	await _wait(25)
	await _snap(dir, "38_sprint_close.png")
	await _wait(20)
	# v7.12: the Sealed Annex - hint, shoot the cracked panel, reveal, Vault Plating, Rift Bench, Hive Reaper
	if is_instance_valid(sz): sz.queue_free()
	game.zombies.clear()
	var cp := HiddenRoom.CRACK_POS
	pl.global_position = Vector3(cp.x + 0.5, 0.1, -21.5)
	for i in 30: _aim_at(cp, 0.3); await get_tree().process_frame
	await _snap(dir, "39_crack_hint.png")
	for i in 50:
		_aim_at(cp + Vector3(sin(i * 0.4) * 0.3, cos(i * 0.3) * 0.3, 0), 0.3)
		pl.bot_input.fire = i % 2 == 0
		if pl.ammo().rounds == 0 and not pl.ammo().reloading(): pl.reload()
		await get_tree().process_frame
	pl.bot_input.fire = false
	if not game.annex.revealed: game.crack_hit(pl, 99999.0, cp)
	await _wait(10)
	await _snap(dir, "40_reveal_dust.png")
	await _wait(50)
	await _glide(Vector3(-6.0, 0.1, -27.0), Vector3(-6.0, 1.3, -32.2), 50)
	await _wait(15)
	await _snap(dir, "41_hidden_room.png")
	pl.economy.points += 40000
	await _glide(HiddenRoom.VAULT_POS + Vector3(1.6, 0.1, 0.4), HiddenRoom.VAULT_POS + Vector3(0, 1.2, 0), 30)
	game.use_vault(pl); await _wait(20); game.use_vault(pl); await _wait(30)
	pl.armor.value -= 140.0; game.sfx.play("armor_hit_v12", -4)
	await _wait(10)
	await _snap(dir, "42_armor_hud.png")
	await _glide(HiddenRoom.RIFT_POS + Vector3(-1.6, 0.1, 0.3), HiddenRoom.RIFT_POS + Vector3(0, 1.0, 0), 30)
	await _wait(10)
	await _snap(dir, "43_rift_bench.png")
	await _glide(HiddenRoom.PEDESTAL_POS + Vector3(0, 0.1, 1.8), HiddenRoom.PEDESTAL_POS + Vector3(0, 1.4, 0), 30)
	await _wait(10)
	await _snap(dir, "44_reaper_pedestal.png")
	game.buy_reaper(pl)
	await _wait(50)
	await _snap(dir, "45_reaper_in_hand.png")
	await _clip_reaper(dir, pl)

## v7.13 focused clip: Upgrade Pak HUD, backpack HUD, Sentry Pod, Aegis Bubble, Pulse Charge EMP, Tech Locker, runners.
func _clip_gear(dir: String, pl: Player) -> void:
	var look := Vector3(0.0, 1.2, 0.0)
	var pack := func(n: int, ty := "walker", zc := 0.0) -> Array:
		var out := []
		for i in n:
			var z: Zombie = game.spawn_zombie("", ty)
			z.state = Zombie.State.CHASE; z.model.position.y = 0.0
			z.global_position = Vector3(-2.4 + i * 1.2, 0.05, zc - (i % 2) * 1.5); out.append(z)
		return out
	# 1) pak: activate, kill a pack so the ring swells and +time pops float up
	await _glide(Vector3(0.0, 0.1, 7.0), look, 20)
	game.activate_pak("overdrive")
	pack.call(5)
	await _glide(Vector3(0.0, 0.1, 7.1), look, 70, true)
	await _snap(dir, "50_pak_hud.png")
	await _glide(Vector3(0.0, 0.1, 7.2), look, 40, true)
	pl.bot_input.fire = false
	game.paks.time_left = 2.9
	await _wait(12); await _snap(dir, "51_pak_warning.png")
	await _wait(100)
	# 2) backpack: fill it, then show 'Bag full'
	for g in ["sentry", "sentry", "aegis", "pulse"]: game.give_gadget(pl, g)
	await _wait(30); await _snap(dir, "52_backpack_hud.png")
	game.give_gadget(pl, "aegis"); await _wait(6); await _snap(dir, "53_bag_full.png")
	# 3) Sentry Pod: placed where you face, shreds a pack on its own
	pl.backpack.selected = 0; game.use_gadget(pl)
	await _wait(20)
	pack.call(5, "walker", -1.0)
	await _wait(55); await _snap(dir, "54_sentry.png")
	await _wait(120)
	# 4) Aegis Bubble: hits bounce off
	pl.backpack.selected = 1; game.use_gadget(pl)
	game.god_mode = false
	for k in 3:
		pl.take_damage(30.0, pl.global_position + Vector3(0, 0, 2)); await _wait(14)
	game.god_mode = true
	await _snap(dir, "55_aegis.png")
	await _wait(40)
	# 5) Pulse Charge: blue EMP ring stuns a pack in front of you
	for e in game.sentries: e.s.life = 0.0
	await _wait(5)
	var zs: Array = pack.call(6, "sprinter", 2.5)
	await _wait(25)
	pl.backpack.selected = 2; game.use_gadget(pl)
	await _wait(9); await _snap(dir, "56_emp.png")
	await _wait(60); await _snap(dir, "57_emp_stunned.png")
	await _wait(90)
	for z in game.zombies.duplicate():
		if is_instance_valid(z) and z.state != Zombie.State.DEAD: z.take_damage(99999, false, pl)
	# 6) runners: sprinters charge from the far end of the room
	await _wait(30)
	pack.call(4, "sprinter", -4.0)
	await _wait(45); await _snap(dir, "58_runners.png")
	await _wait(40)
	for z in game.zombies.duplicate():
		if is_instance_valid(z) and z.state != Zombie.State.DEAD: z.take_damage(99999, false, pl)
	# 7) Tech Locker in the Intake
	await _glide(Vector3(-3.5, 0.1, 6.6), Vector3(-3.5, 1.3, 9.1), 50)
	await _wait(20); await _snap(dir, "59_tech_locker.png")
	await _wait(20)
	get_tree().quit()

func _clip_reaper(dir: String, pl: Player) -> void:
	# out into the generator room and let it spin up on a pack
	await _glide(Vector3(-6.0, 0.1, -24.0), Vector3(-6.0, 1.3, -14.0), 30)
	for i in 5:
		var reaper_z: Zombie = game.spawn_zombie("", "walker")
		reaper_z.state = Zombie.State.CHASE; reaper_z.model.position.y = 0.0; reaper_z.global_position = Vector3(-8.0 + i * 1.2, 0.05, -12.0 - (i % 2) * 1.5)
	await _glide(Vector3(-6.0, 0.1, -23.5), Vector3(-6.0, 1.3, -14.0), 40, true)
	await _snap(dir, "46_reaper_firing.png")
	for k in 6:
		await _glide(Vector3(-6.0, 0.1, -23.5 + k * 0.08), Vector3(-6.0, 1.3, -14.0), 10, true)
		_probe_blobs("47-%d" % k)
	_probe_blobs("47")
	await _snap(dir, "47_reaper_heat.png")
	pl.bot_input.fire = false
	pl.armor.value = 5.0; game.god_mode = false
	if pl.has_method("take_damage"): pl.take_damage(30.0, pl.global_position + Vector3(0, 0, 2))
	game.god_mode = true
	await _wait(20)
	_probe_blobs("48")
	await _snap(dir, "48_armor_break.png")
	await _wait(20)
	get_tree().quit()

## Fixed before/after viewpoints: <dir>/scenery/NN_*.png and <dir>/viewmodel/<weapon>_{hip,ads}.png.
const VIEWS := [
	["01_intake", Vector3(-6, 0.1, 6), -2.4, -0.05],
	["02_intake_north", Vector3(0, 0.1, 6), 0.0, 0.02],
	["03_generator", Vector3(-6, 0.1, -12.5), -2.5, 0.0],
	["04_lab", Vector3(12, 0.1, 8), -0.7, 0.0],
	["05_yard", Vector3(30, 0.1, 0), -1.9, 0.02],
	["06_pump", Vector3(32, 0.1, 14), 2.6, 0.05],
	["07_ironhide_close", Vector3(-7.0, 0.1, -14.0), PI / 2, 0.1],
]
func _views(dir: String) -> void:
	var sd := dir.path_join("scenery"); var vd := dir.path_join("viewmodel"); var zd := dir.path_join("zombies")
	DirAccess.make_dir_recursive_absolute(zd)
	DirAccess.make_dir_recursive_absolute(sd); DirAccess.make_dir_recursive_absolute(vd)
	start_game()
	game.auto_rounds = false; game.allow_tutorial = false; game.god_mode = true
	await _wait(30)
	game.throw_power(Node3D.new())
	for d in ["north", "east", "cold", "yard"]: game.map.open_door(d)
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(60)
	_debug_toggles(OS.get_environment("VOZ_DBG"))
	var only := OS.get_environment("VOZ_VIEWS")   # optional: "scenery", "zombies", "viewmodel" (comma list)
	var want := func(ph: String) -> bool: return only == "" or ph in only
	var vonly := OS.get_environment("VOZ_VIEW_ONLY")
	for v in (VIEWS if want.call("scenery") else []):
		if vonly != "" and not v[0].begins_with(vonly): continue
		pl.global_position = v[1]; pl.yaw = v[2]; pl.pitch = v[3]; pl.velocity = Vector3.ZERO
		await _wait(45)
		await _snap(sd, v[0] + ".png")
	# zombies: close-up of each type, then a group line-up (intake, facing north)
	pl.global_position = Vector3(0, 0.1, 0.5); pl.yaw = PI; pl.pitch = -0.05   # under the intake lamp, facing south: lit from the front, wall well behind
	for ty in (["walker", "sprinter", "bloater", "brute", "warden", "group", "outfits", "outfits_b"] if want.call("zombies") else []):
		if vonly.begins_with("outfits") and not ty.begins_with("outfits"): continue
		var want_v := "zombie_b" if ty == "outfits_b" else "zombie_a"
		var list := ["walker", "sprinter", "bloater", "brute", "sprinter"] if ty == "group" else (["walker", "walker", "walker", "walker"] if ty.begins_with("outfits") else [ty])
		var zs := []
		for i in list.size():
			var z: Zombie = game.spawn_zombie("", list[i])
			while ty.begins_with("outfits") and z.variant != want_v:   # one line-up per body (fits are per variant)
				game.zombies.erase(z); z.free(); z = game.spawn_zombie("", list[i])
			var x := (i - (list.size() - 1) / 2.0) * 1.6
			z.state = Zombie.State.CHASE; z.model.position.y = 0.0; z.model.rotation.x = 0.0
			z.global_position = Vector3(x, 0.05, 0.5 + (2.8 if ty != "group" else 4.6) + absf(x) * 0.3 + (1.2 if ty == "warden" else 0.0))
			z.set_physics_process(false)   # hold the pose for the portrait: no chasing into the lens
			var d := pl.global_position - z.global_position; z.rotation.y = atan2(-d.x, -d.z)
			z.model.rotation.y = PI; z._locomotion()
			if z.zpose: z.zpose.reach_target = 1.0 if not z.runner else 0.7
			if ty.begins_with("outfits"):   # line-up: worker, lab coat, guard, and a legless crawler
				z.set_outfit(["worker", "labcoat", "guard", "rags"][i])
				if i == 3: z.make_crawler(); z._locomotion()
			zs.append(z)
		await _wait(25)
		await _snap(zd, ("%s_closeup.png" % ty) if not ty in ["group", "outfits", "outfits_b"] else ty + ".png")
		for z in zs:
			if is_instance_valid(z): z.queue_free()
		game.zombies.clear(); await _wait(2)
	pl.global_position = Vector3(0, 0.1, 3); pl.yaw = 0.0; pl.pitch = 0.0
	for id in ((Weapons.ALL_IDS + [Weapons.ALIEN]) if want.call("viewmodel") else []):
		if vonly.begins_with("vm:") and not id in vonly.substr(3).split(","): continue   # VOZ_VIEW_ONLY=vm:rifle,smg
		pl.loadout.give(Weapons.make(id)); pl.apply_reload_perk()
		await _wait(50)
		await _snap(vd, id + "_hip.png")
		if OS.get_environment("VOZ_VM_LOG") != "": pl.vm.log_materials(id)
		if id == Weapons.ALIEN:   # sustained fire: the worst case for the heat glow
			var tz := []
			for k in 3:
				var z: Zombie = game.spawn_zombie("", "walker"); z.state = Zombie.State.CHASE; z.model.position.y = 0.0
				z.max_hp = 100000; z.hp = 100000; z.global_position = Vector3(-1.2 + k * 1.2, 0.05, -4.0); z.set_physics_process(false); tz.append(z)
			pl.bot_input.fire = true; await _wait(60); await _snap(vd, id + "_firing.png")
			await _wait(4); await _snap(vd, id + "_firing_b.png"); pl.bot_input.fire = false
			if OS.get_environment("VOZ_VM_LOG") != "": print("FXLOG children=%d" % game.fx.get_child_count())
			for z in tz: if is_instance_valid(z): z.queue_free()
		pl.bot_input.ads = true
		await _wait(40)
		await _snap(vd, id + "_ads.png")
		pl.bot_input.ads = false
	get_tree().quit()

## Debug probe: pre-power look, then wrist-offset variants on the sidearm (VOZ_PROBE_OFFS="x,y,z;x,y,z").
func _probe(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	start_game()
	game.auto_rounds = false; game.allow_tutorial = false; game.god_mode = true
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(30)
	pl.global_position = Vector3(-6, 0.1, 6); pl.yaw = -2.4; pl.pitch = -0.05; pl.velocity = Vector3.ZERO
	await _wait(10); await _snap(dir, "a_prepower.png")
	game.throw_power(Node3D.new())
	pl.global_position = Vector3(0, 0.1, 3); pl.yaw = 0.0; pl.pitch = 0.0
	var ids := OS.get_environment("VOZ_PROBE_IDS").split(",", false)
	if ids.is_empty(): ids = PackedStringArray(["sidearm"])
	var offs := OS.get_environment("VOZ_PROBE_OFFS").split(";", false)
	for id in ids:
		pl.loadout.give(Weapons.make(id)); await _wait(30)
		var k := 0
		for o in offs:
			var v := o.split_floats(",")
			var b := Basis.from_euler(Vector3(v[0], v[1], v[2]))
			pl.fps_arms.hands.wrist_offset = [b, Basis.from_euler(Vector3(v[0], -v[1], -v[2]))]
			await _wait(6); await _snap(dir, "%s_%d.png" % [id, k]); k += 1
			var fa = pl.fps_arms; var sk: Skeleton3D = fa.skel; var cam: Node3D = fa.get_parent()
			for nm in ["bicep.l", "forearm.l", "wrist.l", "bicep.r", "wrist.r"]:
				var gp := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(nm))
				print("PB ", id, " ", nm, " ", cam.to_local(gp.origin))
			print("PB ", id, " tl ", cam.to_local(fa.target_l.global_position), " tr ", cam.to_local(fa.target_r.global_position))
		if offs.is_empty(): await _snap(dir, id + "_hip.png")
	get_tree().quit()

## Render bisect switches for capture debugging (VOZ_DBG="noshadow,noglow,nofog,noflash,nobounce,nodust").
func _debug_toggles(t: String) -> void:
	if t == "": return
	var env: Environment = game.env
	if "noglow" in t: env.glow_enabled = false
	if "nofog" in t: env.fog_enabled = false
	if "noshadow" in t:
		for l in game.map.shadow_lights: if is_instance_valid(l): l.shadow_enabled = false
	if "noflash" in t and game.player.flashlight: game.player.flashlight.visible = false
	if "nobounce" in t:
		for l in game.map.bounce_lights: l.visible = false
	if "nodust" in t:
		for d in game.map.dust: d.visible = false
	if "bakedyn" in t:
		for l in game.map.bounce_lights: l.light_bake_mode = Light3D.BAKE_DYNAMIC
	if "att1" in t:
		for l in game.map.bounce_lights: l.omni_attenuation = 1.0
	if "spec" in t:
		for l in game.map.bounce_lights: l.light_specular = 0.5
	if "nofsh" in t: game.player.flashlight.shadow_enabled = false
	if "noomsh" in t:
		for l in game.map.shadow_lights: if l is OmniLight3D: l.shadow_enabled = false
	if "ovl0" in t: game.player.vm_overlay.vp.positional_shadow_atlas_size = 0
	if "ovl4" in t: game.player.vm_overlay.vp.positional_shadow_atlas_size = 4096
	if "ovloff" in t: game.player.vm_overlay.vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if "fbias" in t: game.player.flashlight.shadow_bias = 0.1; game.player.flashlight.shadow_normal_bias = 1.0
	if "nomoon" in t: game.map.moon_light.visible = false
	if "count" in t:
		var c := Vector3(-6, 1.5, -12.5); var n := 0
		for l in get_tree().root.find_children("*", "Light3D", true, false):
			if l is OmniLight3D and l.is_visible_in_tree() and l.global_position.distance_to(c) < l.omni_range + 4: n += 1; print("LIGHT ", l.get_path(), " ", l.global_position, " r=", l.omni_range, " sh=", l.shadow_enabled)
		print("LIGHTCOUNT ", n)
	print("VOZ_DBG ", t)


## Blob probe: every visible 3D thing whose screen position is near the crosshair and within 8 m.
func _probe_blobs(tag: String) -> void:
	if OS.get_environment("VOZ_BLOB_LOG") == "": return
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var vs := get_viewport().get_visible_rect().size
	var n := 0
	for o in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := o as GeometryInstance3D
		if not g.is_visible_in_tree() or cam.is_position_behind(g.global_position): continue
		var d := cam.global_position.distance_to(g.global_position)
		if d > 8.0: continue
		var sp := cam.unproject_position(g.global_position)
		if sp.distance_to(vs / 2) > vs.y * 0.35: continue
		if (g.layers & 1) == 0: continue   # viewmodel layer
		var mat = g.material_override
		if mat == null and g is MeshInstance3D and (g as MeshInstance3D).mesh: mat = (g as MeshInstance3D).get_active_material(0)
		var md := str(mat)
		if mat is StandardMaterial3D:
			md = "alb=%s tr=%d sh=%d bb=%d tex=%s" % [mat.albedo_color, mat.transparency, mat.shading_mode, mat.billboard_mode, mat.albedo_texture != null]
		elif mat is ShaderMaterial: md = "shader=%s" % mat.shader.resource_path
		var aabb := g.get_aabb().size * g.global_transform.basis.get_scale()
		print("BLOB %s %s %s d=%.2f size=%s %s" % [tag, g.get_class(), g.get_path(), d, aabb, md])
		n += 1
	print("BLOB %s total=%d" % [tag, n])

## --v1025shots=<dir>: v10.25 review. Objective line (old small text vs new larger text on a plate) on desktop and
## touch, the DOWNSTAIRS signs seen from the diner floor and up close on the upper floor, plus a short clip.
func _v1025shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	if OS.get_environment("VOZ_TOUCH") != "": args["touch"] = "1"
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	var touch := OS.get_environment("VOZ_TOUCH") != ""
	if touch: tag += "_touch"
	game.round = 3
	game.hud.banner("", 0.0)
	pl.global_position = Vector3(0, 0.1, 3); pl.yaw = 0.0; pl.pitch = 0.0
	for on in [false, true]:
		ObjectiveLook.enabled = on
		game.hud.banner("", 0.0)
		await _wait(8); await _snap(dir, "v1025_%s_objective_%s.png" % [tag, "new" if on else "old"])
	ObjectiveLook.enabled = true
	if touch:
		get_tree().quit(); return
	for on in [false, true]:
		StairLook.far_readable = on; StairLook.apply_far()
		game.hud.banner("", 0.0)
		await _wait(8); await _snap(dir, "v1025_%s_spawn_%s.png" % [tag, "new" if on else "old"])
	# stairs from the floor, facing the two staircases
	pl.global_position = Vector3(-3.4, 0.1, 6.2); pl.yaw = 0.0; pl.pitch = 0.12; pl.velocity = Vector3.ZERO
	for on in [false, true]:
		StairLook.far_readable = on; StairLook.apply_far()
		game.hud.banner("", 0.0)
		await _wait(20); await _snap(dir, "v1025_%s_stairs_floor_%s.png" % [tag, "new" if on else "old"])
	# upper floor, looking back toward the stair heads
	pl.global_position = Vector3(-3.4, FacilityMap.UPPER_Y + 0.1, -6.5); pl.yaw = PI; pl.pitch = -0.05; pl.velocity = Vector3.ZERO
	for on in [false, true]:
		StairLook.far_readable = on; StairLook.apply_far()
		game.hud.banner("", 0.0)
		await _wait(20); await _snap(dir, "v1025_%s_stairs_upper_%s.png" % [tag, "new" if on else "old"])
	StairLook.far_readable = true; StairLook.apply_far()
	# clip: walk from the spawn toward the stairs, then up
	pl.global_position = Vector3(0, 0.1, 4.5); pl.yaw = 0.0; pl.pitch = 0.05; pl.velocity = Vector3.ZERO
	for i in 90:
		pl.bot_input["mv"] = Vector2(0, 1) if i < 60 else Vector2.ZERO
		if i >= 60: pl.yaw = lerpf(pl.yaw, 0.0, 0.1)
		await _wait(1)
		if i % 2 == 0: await _snap(dir.path_join("clip"), "f_%03d.png" % (i / 2))
	get_tree().quit()



## --v1029shots=<dir>: clean one-row lineup, face close-up before/after, crowd before/after, low preset, clip.
func _v1029shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	if game.map and game.map.has_method("set_power"): game.map.set_power(true)
	game.round = 6
	game.to_spawn = 0
	game.hud.banner("", 0.0)
	if game.hud: game.hud.visible = false
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.82, 0.88, 0.96); fill.light_energy = 3.4; fill.omni_range = 18.0
	fill.position = Vector3(0.0, 2.2, 6.4); game.add_child(fill)
	var win0: WindowBarricade = game.map.windows.values()[0]
	var spawn_posed := func(pos: Vector3, zt: String, arch: String, sk_idx: int, yaw := PI) -> Zombie:
		var z := Zombie.new()
		z.archetype = arch
		z.skin = sk_idx
		z.setup(game, win0, 6, zt)
		z.variant = "zombie_a"
		z.drop_in = true
		z.position = pos
		game.add_child(z)
		game.zombies.append(z)
		z.state = Zombie.State.CHASE
		z.model.position.y = 0.0
		z.model.rotation.x = 0.0
		z.rotation.y = yaw
		if z.crawler and z.anims.has("Crawl"): z._play("Crawl", 0.0, 0.8)
		elif z.anims.has("Idle"): z._play("Idle", 0.0, 0.8)
		z.set_physics_process(false)
		# Posed stills: stop the random head twitch so faces stay toward the camera.
		if z.zpose: z.zpose.head_twitch = 0.0
		return z
	var clear_zombies := func() -> void:
		for z in game.zombies:
			if is_instance_valid(z): z.queue_free()
		game.zombies.clear()
	if pl.vm: pl.vm.visible = false
	if pl.vm_overlay: pl.vm_overlay.visible = false
	HordeLook.enabled = true
	# Clean lineup: one row, spread out, weapon hidden. Brute and special sit near the centre so they face the camera.
	var board := game.find_child("Town_343", true, false)
	if board is Node3D: (board as Node3D).visible = false
	if tag == "high":
		HordeLook.sharp = true
		clear_zombies.call()
		pl.global_position = Vector3(0.0, 0.35, 9.6); pl.yaw = 0.0; pl.pitch = -0.02; pl.velocity = Vector3.ZERO
		var row := [
			["walker", "laborer"], ["walker", "nurse"], ["walker", "business"], ["walker", "farmer"],
			["brute", ""], ["special", "nurse"], ["walker", "punk"], ["walker", "waitress"],
			["walker", "mechanic"], ["walker", "elderly"], ["crawler", "mechanic"], ["sprinter", "laborer"],
		]
		var xs := [-6.3, -5.25, -4.2, -3.15, -1.55, 0.35, 1.7, 2.7, 3.7, 4.7, 5.7, 6.6]
		for i in row.size():
			spawn_posed.call(Vector3(xs[i], 0.0, 3.2), row[i][0], row[i][1], i % 8, PI)
		await _wait(14)
		await _snap(dir, "lineup_clean.png")
		if OS.get_environment("VOZ_ONLY") == "lineup":
			get_tree().quit(); return
	# Face close-up before (v10.27) then after (v10.28)
	for sharp in [false, true]:
		HordeLook.sharp = sharp
		clear_zombies.call()
		await _wait(2)
		spawn_posed.call(Vector3(0.0, 0.0, 3.4), "walker", "nurse", 1, PI)
		# Eye-level, slightly down: the old low upward camera filled the frame with the crown of a bowed head.
		pl.global_position = Vector3(0.0, 0.05, 4.85); pl.yaw = 0.0; pl.pitch = -0.02; pl.velocity = Vector3.ZERO
		await _wait(12); await _snap(dir, "face_%s_%s.png" % [tag, "after" if sharp else "before"])
	# Crowd before / after
	var crowd := [
		[Vector3(-2.6, 0.0, 3.4), "walker", "laborer", 0],
		[Vector3(-1.5, 0.0, 3.2), "walker", "nurse", 1],
		[Vector3(-0.4, 0.0, 3.5), "walker", "business", 2],
		[Vector3(0.7, 0.0, 3.2), "walker", "farmer", 3],
		[Vector3(1.8, 0.0, 3.4), "walker", "punk", 4],
		[Vector3(2.8, 0.0, 3.1), "walker", "waitress", 5],
		[Vector3(-2.1, 0.0, 2.2), "walker", "mechanic", 6],
		[Vector3(-0.8, 0.0, 2.1), "walker", "elderly", 7],
		[Vector3(0.4, 0.0, 2.0), "crawler", "laborer", 1],
		[Vector3(1.6, 0.0, 2.0), "sprinter", "punk", 3],
		[Vector3(2.7, 0.0, 1.8), "brute", "", 0],
		[Vector3(-3.0, 0.0, 1.7), "special", "nurse", 4],
	]
	pl.global_position = Vector3(0.0, 0.1, 7.8); pl.yaw = 0.0; pl.pitch = -0.03; pl.velocity = Vector3.ZERO
	var modes := [false, true] if tag == "high" else [true]
	for sharp in modes:
		HordeLook.sharp = sharp
		clear_zombies.call()
		await _wait(2)
		for sp in crowd:
			spawn_posed.call(sp[0], sp[1], sp[2], sp[3], PI)
		await _wait(12); await _snap(dir, "crowd_%s_%s.png" % [tag, "after" if sharp else "before"])
	if tag == "low":
		HordeLook.sharp = true
		clear_zombies.call()
		pl.global_position = Vector3(0.0, 0.1, 9.4); pl.pitch = -0.04
		var row2 := [
			["walker", "laborer"], ["walker", "nurse"], ["walker", "business"], ["walker", "farmer"],
			["brute", ""], ["special", "nurse"], ["walker", "punk"], ["walker", "waitress"],
			["walker", "mechanic"], ["walker", "elderly"], ["crawler", "mechanic"], ["sprinter", "laborer"],
		]
		for i in row2.size():
			spawn_posed.call(Vector3(-6.05 + float(i) * 1.10, 0.0, 3.15), row2[i][0], row2[i][1], i % 8, PI)
		await _wait(14); await _snap(dir, "low_lineup.png")
	if tag == "high":
		HordeLook.sharp = true
		clear_zombies.call()
		await _wait(2)
		for sp in crowd:
			spawn_posed.call(sp[0], sp[1], sp[2], sp[3], PI)
		pl.global_position = Vector3(-0.6, 0.25, 8.6); pl.yaw = -0.06; pl.pitch = -0.04
		for i in 72:
			var f := float(i) / 71.0
			pl.global_position = Vector3(lerpf(-0.6, 0.6, f), 0.25, lerpf(8.6, 8.2, f))
			pl.yaw = lerpf(-0.06, 0.06, f)
			await _wait(1)
			if i % 2 == 0: await _snap(dir.path_join("clip"), "f_%03d.png" % (i / 2))
	HordeLook.sharp = true
	get_tree().quit()

## --v1027shots=<dir>: v10.27 varied horde review — 8-archetype lineup, before/after mixed crowd
## (high and low presets), and a short live horde clip in the Victory Diner.
## --v1028shots=<dir>: the same review with the v10.28 human undead (men and women alternate by skin index).
var human_shots := false
func _v1027shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if OS.get_environment("VOZ_PRESET") != "": game.settings.set_preset(OS.get_environment("VOZ_PRESET")); game.apply_settings()
	var tag := OS.get_environment("VOZ_PRESET") if OS.get_environment("VOZ_PRESET") != "" else "high"
	if game.map and game.map.has_method("set_power"): game.map.set_power(true)
	game.round = 6
	game.to_spawn = 0
	game.hud.banner("", 0.0)
	# Subtle front fill + magenta rim so every outfit/accessory detail reads cleanly against the dark navy diner.
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.76, 0.84, 0.96); fill.light_energy = 1.6; fill.omni_range = 16.0
	fill.position = Vector3(0.0, 2.4, 7.2); game.add_child(fill)
	var rim_l := OmniLight3D.new()
	rim_l.light_color = HordeLook.RIM_MAGENTA; rim_l.light_energy = 1.2; rim_l.omni_range = 14.0
	rim_l.position = Vector3(0.0, 2.6, 0.2); game.add_child(rim_l)
	var win0: WindowBarricade = game.map.windows.values()[0]
	var spawn_posed := func(pos: Vector3, zt: String, arch: String, sk_idx: int, yaw := PI, live := false) -> Zombie:
		var z := Zombie.new()
		z.archetype = arch
		z.skin = sk_idx
		z.setup(game, win0, 6, zt)
		if human_shots and HumanModel.is_human(z.variant): z.variant = "human_f" if sk_idx % 2 == 1 else "human_m"
		else: z.variant = "zombie_a"
		z.drop_in = true
		z.position = pos
		game.add_child(z)
		game.zombies.append(z)
		z.state = Zombie.State.CHASE
		z.model.position.y = 0.0
		z.model.rotation.x = 0.0
		z.rotation.y = yaw
		if z.crawler and z.anims.has("Crawl"): z._play("Crawl", 0.0, 0.8)
		elif z.anims.has("Idle"): z._play("Idle", 0.0, 0.8)
		if not live: z.set_physics_process(false)
		return z
	var clear_zombies := func() -> void:
		for z in game.zombies:
			if is_instance_valid(z): z.queue_free()
		game.zombies.clear()
	# 1. Lineup (high preset): all 8 walker archetypes side by side + crawler/sprinter/special/brute
	if tag == "high":
		HordeLook.enabled = true
		clear_zombies.call()
		if pl.vm: pl.vm.visible = false
		pl.global_position = Vector3(0.0, 0.1, 8.2); pl.yaw = 0.0; pl.pitch = -0.02; pl.velocity = Vector3.ZERO
		for i in HordeLook.ARCHETYPES.size():
			var x := -3.85 + float(i) * 1.10
			var z_pos := 3.35 if (i % 2 == 0) else 2.75
			spawn_posed.call(Vector3(x, 0.0, z_pos), "walker", HordeLook.ARCHETYPES[i], i, PI, false)
		spawn_posed.call(Vector3(-3.2, 0.0, 0.6), "brute", "", 0, PI, false)
		spawn_posed.call(Vector3(0.0, 0.0, 1.0), "special", "punk", 3, PI, false)
		spawn_posed.call(Vector3(3.0, 0.0, 1.0), "sprinter", "laborer", 5, PI, false)
		spawn_posed.call(Vector3(0.0, 0.0, 4.7), "crawler", "mechanic", 2, PI, false)
		game.hud.banner("", 0.0)
		await _wait(12); await _snap(dir, ("v1028_%s_lineup.png" if human_shots else "v1027_%s_lineup.png") % tag)
		if human_shots:   # v10.28: close look at four archetypes on the human bodies
			pl.global_position = Vector3(-2.2, 0.1, 5.6); pl.pitch = -0.04
			await _wait(6); await _snap(dir, "v1028_%s_close_left.png" % tag)
			pl.global_position = Vector3(2.2, 0.1, 5.6)
			await _wait(6); await _snap(dir, "v1028_%s_close_right.png" % tag)
		if pl.vm: pl.vm.visible = true
	# 2. Before / after mixed crowd in the Victory Diner (same positions, camera, and roster)
	var crowd_spec := [
		[Vector3(-3.0, 0.0, 3.6), "walker", "laborer", 0],
		[Vector3(-1.9, 0.0, 2.9), "walker", "nurse", 1],
		[Vector3(-0.9, 0.0, 3.8), "walker", "business", 2],
		[Vector3(0.2, 0.0, 3.1), "walker", "farmer", 3],
		[Vector3(1.2, 0.0, 3.7), "walker", "punk", 4],
		[Vector3(2.2, 0.0, 2.8), "walker", "waitress", 5],
		[Vector3(3.1, 0.0, 3.5), "walker", "mechanic", 6],
		[Vector3(-2.5, 0.0, 2.0), "walker", "elderly", 7],
		[Vector3(0.0, 0.0, 4.7), "crawler", "laborer", 1],
		[Vector3(-0.6, 0.0, 1.9), "sprinter", "punk", 3],
		[Vector3(1.0, 0.0, 1.9), "special", "nurse", 4],
		[Vector3(2.6, 0.0, 1.6), "brute", "", 0],
	]
	pl.global_position = Vector3(0.0, 0.1, 7.6); pl.yaw = 0.0; pl.pitch = -0.02; pl.velocity = Vector3.ZERO
	var modes := [false, true] if tag == "high" else [true]
	for on in modes:
		HordeLook.enabled = on
		clear_zombies.call()
		await _wait(3)
		for sp in crowd_spec:
			spawn_posed.call(sp[0], sp[1], sp[2], sp[3], PI + randf_range(-0.18, 0.18), false)
		game.hud.banner("", 0.0)
		await _wait(12); await _snap(dir, ("v1028_%s_crowd_%s.png" if human_shots else "v1027_%s_crowd_%s.png") % [tag, "new" if on else "old"])
	HordeLook.enabled = true
	# 3. Short live horde clip (high preset)
	if tag == "high":
		clear_zombies.call()
		await _wait(3)
		for sp in crowd_spec:
			spawn_posed.call(sp[0], sp[1], sp[2], sp[3], PI, true)
		pl.global_position = Vector3(-1.4, 0.1, 8.2); pl.yaw = -0.15; pl.pitch = -0.02; pl.velocity = Vector3.ZERO
		for i in 90:
			var f := float(i) / 89.0
			pl.global_position = Vector3(lerpf(-1.4, 1.4, f), 0.1, lerpf(8.2, 7.4, f))
			pl.yaw = lerpf(-0.16, 0.16, f)
			game.hud.banner("", 0.0)
			await _wait(1)
			if i % 2 == 0: await _snap(dir.path_join("clip"), "f_%03d.png" % (i / 2))
	get_tree().quit()


## --v1030shots=<dir>: v10.30 crawl review. Human men and women drop to the procedural crawl beside a
## cartoon crawler, seen from the front and the side, plus a short live clip of them hauling forward.
func _v1030shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir.path_join("clip"))
	start_game()
	game.allow_tutorial = false; game.god_mode = true; game.auto_rounds = false
	var pl := game.player
	pl.bot_input = {"mv": Vector2.ZERO, "fire": false, "ads": false, "use": false, "sprint": false}
	await _wait(24)
	if game.map and game.map.has_method("set_power"): game.map.set_power(true)
	game.round = 6; game.to_spawn = 0
	var fill := OmniLight3D.new(); fill.light_color = Color(0.76, 0.84, 0.96); fill.light_energy = 1.6; fill.omni_range = 16.0
	fill.position = Vector3(0.0, 2.4, 7.2); game.add_child(fill)
	var win0: WindowBarricade = game.map.windows.values()[0]
	var spec := [["human_m", -1.8], ["human_f", -0.6], ["human_m", 0.6], ["zombie_a", 1.8]]
	var zs := []
	for i in spec.size():
		var z := Zombie.new()
		z.archetype = HordeLook.ARCHETYPES[i * 2]
		z.skin = i
		z.setup(game, win0, 6, "walker")
		z.variant = spec[i][0]
		z.drop_in = true
		z.position = Vector3(spec[i][1], 0.0, 3.6)
		game.add_child(z); game.zombies.append(z)
		z.state = Zombie.State.CHASE
		z.model.position.y = 0.0; z.rotation.y = PI
		z._become_crawler(true)
		z.set_physics_process(false)
		zs.append(z)
	if pl.vm: pl.vm.visible = false
	pl.global_position = Vector3(0.0, 0.1, 5.6); pl.yaw = 0.0; pl.pitch = -0.42; pl.velocity = Vector3.ZERO
	for i in 20:
		for z in zs: z._crawl_pose(0.4)
		await _wait(1)
	game.hud.banner("", 0.0)
	await _snap(dir, "v1030_crawl_front.png")
	pl.global_position = Vector3(3.0, 0.1, 1.4); pl.yaw = atan2(0.8, -0.6); pl.pitch = -0.38
	await _wait(4); await _snap(dir, "v1030_crawl_side.png")
	for z in zs: z.set_physics_process(true)
	pl.global_position = Vector3(0.0, 0.1, 8.5); pl.yaw = 0.0; pl.pitch = -0.15
	for i in 60:
		game.hud.banner("", 0.0)
		await _wait(1)
		if i % 3 == 0: await _snap(dir.path_join("clip"), "f_%03d.png" % (i / 3))
	get_tree().quit()
