class_name HelpPanel
extends RefCounted
## VICTOR ZOMBIES by Victorious Framework — "How to play" card (main menu and pause screen).
## One screen: the loop, the controls for the device in hand, and what every purchase does.
## The text is built from the rule tables, so prices and effects cannot drift from the game.

static func controls(touch: bool) -> Array:
	if touch:
		return [
			"MOVE — left thumb stick        LOOK — drag on the right half (a finger on either FIRE also steers)",
			"FIRE — one FIRE button on each side: the big one bottom-right and one on the left (hold for automatic fire)        AIM — ADS button",
			"USE — the hand button that appears near doors, guns and machines, or press and hold the prompt itself (hold to rebuild or crank)",
			"JUMP, CROUCH (slide while sprinting), KNIFE, GRENADE, GADGET — thumb arc around FIRE",
			"SPRINT — push the stick hard straight ahead, or tap the sprint button; the ability button sits beside it on the left",
			"Settings ▸ Controls… moves and resizes every button",
		]
	return [
		"MOVE — WASD / left stick        LOOK — mouse / right stick",
		"FIRE / AIM — left / right mouse, RT / LT        RELOAD — R, RB        SWITCH — 1, 2, X, wheel, Y",
		"USE / BUY — E, pad X (hold to rebuild a window or crank the generator)",
		"SPRINT — Shift, L3        JUMP — Space, A        CROUCH / SLIDE — C or Ctrl, B",
		"KNIFE — V, R3        GRENADE — G, LB        ABILITY — Q, D-pad up        GADGET — F        PAUSE — Esc, Start",
	]

static func loop_lines() -> Array:
	return [
		"Kill zombies for points: +%d per hit, +%d per kill, +%d for a headshot kill, +%d with the knife." % [Economy.HIT, Economy.KILL, Economy.KILL_CRIT, Economy.KILL_KNIFE],
		"Spend points on doors, wall weapons and ammo. Rebuild boarded windows between rounds (hold USE). The Victory Diner has an upper floor: two staircases let you run up one and down the other. Neon cyan strips mark the stair edges, with an UPSTAIRS sign at the foot of each staircase and a DOWNSTAIRS sign at the top. From the diner floor, a larger DOWNSTAIRS sign on the diner side of each stair head shows where the stairs come down. That floor-side sign is raised, and the UPSTAIRS sign is lowered, so the DOWNSTAIRS sign sits above the UPSTAIRS sign instead of crossing it as you walk up to the stairs. The health number beside the health bar sits on a small dark plate, so the neon stair strips behind it no longer cut through the number.",
		"Walkers and runners are men and women in torn, dyed work clothes; shoot their legs and they drop to a crawl. Crawlers rasp and drag along the floor and Specials give off a neon hum, so listen for them. The horde mixes eight distinct townsfolk archetypes (laborer, nurse, business suit, farmer, punk, waitress, mechanic, elderly) alongside low crawlers, fast runners, armoured Brutes, toxic Bloaters and glowing Specials — all with cyan eyes and a softer magenta rim. The other undead show a brow, sockets, nose, ears and teeth, and outfits carry collars, belts, straps and buttons. The undead claw up out of the ground (watch for churned dirt) or climb the walls, then rip the window boards off one at a time and reach through. Splintered stubs show how many boards are gone and the torn boards pile up on the ground outside. With the last board gone they grab the sill, climb up onto it and drop inside — shoot them while they are perched. Hold USE at the window: each board flies back up off the pile, slams in and flashes cyan; you earn points per board. On a Static Storm round, Static Wisps drift in a few at a time — floating knots of crackling static that shock you up close; never more than six inside at once. Power-ups now send up a tall pillar of light in its own colour (green Restock, magenta One Touch, gold Double Pay, red Blackout, blue Handyman) with a pulsing ring on the floor, and every wall gun is framed in neon: cyan when you can afford it, magenta-red when you cannot. Timed power-ups show a big draining colour bar that blinks in its last seconds, and every perk you hold is listed as a chip in its own colour. The interact prompt sits on a neon plate: cyan when you can pay, magenta-red when you are short. When your magazine runs low the ammo counter turns magenta-red and pulses, and an empty magazine says RELOAD. Points popups grow with the gain: small hits are cyan, bigger gains gold, kills and headshots a large magenta pop, so you can spot a drop across the street; grab it for a burst. Every kill throws a dark blood spray and the body falls and lies for a moment before it sinks away, and every board you nail lights the wall cyan. Watch for their glowing magenta eyes; shoot a Static Wisp in its bright core for a headshot. Big centre banners take a colour by event on a dark band: magenta for rounds, cyan for good news, red-pink for danger. When you go down, a plate with a draining bar shows how long you have left: red-pink while you bleed out (it blinks near the end), cyan while Lazarus Fizz gets you up. The LAST STAND and DOWN banners above it are magenta, so they no longer blend into the red-pink plate. On a touch screen banners and long hints stay clear of the buttons, and an over-long hint is shortened instead of shrunk to tiny text. Hit markers use the neon palette: cyan for body hits, gold for headshots, steel blue for armour, magenta for kills with an expanding ring. Damage arcs around the crosshair show where a hit came from, red-pink on a dark edge, and snap in thick before fading.",
		"OBJECTIVE: open the Back Alley (%d), then Hollis Auto Repair, and pull the main breaker on its back wall. Power switches on the %s and the tonic machines. The objective line at the top of the screen is large amber text on a dark plate with a cyan edge." % [Facility.DOORS.north.cost, OverchargeForge.NAME],
		"Three districts — Diner Block, Workshop Row, Main Street — joined in two loops, so there is always a way round.",
		"Every %d rounds a BRUTE arrives: armoured, weak in its glowing head. When a red ring appears, leave it; after the slam it is winded and unarmoured." % ZombieTypes.BRUTE_EVERY,
		"Every 4 to 6 rounds a STATIC STORM arrives: Static Wisps, floating knots of crackling static that drift in through the windows and shock you up close. Shoot the bright core. Clearing them always leaves a RESTOCK drop.",
		"Every kill throws a burst of neon sparks: magenta for a body kill, cyan for a headshot.",
		"Down = last stand with the sidearm for %d s. Bleed out and the match ends." % int(LastStand.BLEED_OUT),
	]

static func _names(ids: Array, rare: String = "") -> String:
	var n: Array = []
	for id in ids:
		var w := Weapons.make(id)
		if w: n.append("%s (rare)" % w.name if id == rare else w.name)
	return ", ".join(n)

static func settings_lines() -> Array:
	return [
		"Extra guns — when this Settings toggle is on, the Mystery Crate can also roll %s." % _names(Weapons.EXTRA_IDS, Weapons.EXTRA_WONDER),
		"Wall-buy loadout — Classic hangs %s. Swapped hangs %s. The wall signs change with the loadout; the Armory still picks which of the three starts in the diner." % [_names(WallBuys.guns(WallBuys.CLASSIC)), _names(WallBuys.guns(WallBuys.SWAPPED))],
		"Frame limit (30 / 60 / Unlimited) and resolution scale (100% / 75% / 50%) apply immediately. Unlimited uses vsync. Resolution scale is the 3D render scale; Preset keeps the Low / Medium / High scale.",
		"Combat audio — a shotgun blast gives one kill cue even when several pellets connect. Reload and danger text stays visible with or without recorded lines.",
		"Audio driver is saved and applied on the next launch when the OS allows it; Android usually keeps the engine's built-in driver. Mix presets and an output-device list (when the OS provides one) are also in Settings.",
		"Graphics — Low keeps the neon signs and barrel fires as glowing cards with no extra lights; Medium adds neon and fire light; High adds drifting ground fog inside the diner and out on the streets, plus more embers.",
		"Save log file writes a timestamped report (game log, FPS and frame times, device and renderer, current settings) to the app folder, and tries a copy in Downloads or Documents.",
	]

## v10.45: the recorded sounds are CC BY 4.0, which asks for this credit wherever the game goes. Everything
## else third-party is CC0 (see ASSETS.md).
const SOUND_CREDIT := "Recorded sounds: \"Oculus Audio Pack 01\" by Oculus VR, LLC, CC BY 4.0"
static func credit_lines() -> Array:
	return ["VictorOps Zombies by Victorious Framework", SOUND_CREDIT,
		"Models and textures: Quaternius and others, CC0", "Arms: WRAD arms by wriks, CC0"]

static func shop_lines() -> Array:
	var out := []
	for id in Perks.CORE:
		out.append("%s (%d) — %s" % [Perks.ALL[id].name, Perks.ALL[id].cost, Perks.ALL[id].desc])
	out.append("%s (%d) — %s. Its machine is upstairs in the Victory Diner. Swap goes through all three guns" % [Perks.ALL.holster.name, Perks.ALL.holster.cost, Perks.ALL.holster.desc])
	out.append("%s (%d) — Mk.2: double damage and magazine, faster fire and reload, new look and tracer" % [OverchargeForge.NAME, OverchargeForge.new().cost])
	out.append("Mystery Crate (%d) — a random weapon you do not already carry. When the roll settles, the weapon name floats above the crate in cyan until you take it or it sinks back. With Extra guns on, the pool also includes %s." % [MysteryCrate.COST, _names(Weapons.EXTRA_IDS, Weapons.EXTRA_WONDER)])
	var pu := []
	for id in PowerUps.ALL: pu.append("%s %s: %s" % [PowerUps.ICONS[id], PowerUps.ALL[id].name, PowerUps.ALL[id].desc])
	out.append("Glowing drops (walk over them; timed ones last %d s) — %s" % [int(PowerUps.DURATION), "  ·  ".join(pu)])
	return out

static func _section(box: VBoxContainer, title: String, lines: Array) -> void:
	var t := Label.new(); t.text = title; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 26); t.add_theme_color_override("font_color", Color(0.3, 0.95, 1.0)); box.add_child(t)
	var l := Label.new(); l.text = "\n".join(lines); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 19); l.add_theme_color_override("font_color", Color(0.88, 0.9, 0.92)); box.add_child(l)

## Full-screen card with a Back button that closes it.
static func make(touch: bool) -> Control:
	var root := PanelContainer.new(); root.name = "HelpPanel"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.01, 0.015, 0.03, 0.96)
	sb.content_margin_left = 40; sb.content_margin_right = 40; sb.content_margin_top = 12; sb.content_margin_bottom = 12
	root.add_theme_stylebox_override("panel", sb)
	var scroll := ScrollContainer.new(); scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; root.add_child(scroll)
	var box := VBoxContainer.new(); box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL; box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8); scroll.add_child(box)
	var t := Label.new(); t.text = "HOW TO PLAY"; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 40); t.add_theme_color_override("font_color", Color(0.85, 0.1, 0.06)); box.add_child(t)
	_section(box, "SURVIVE", loop_lines())
	_section(box, "CONTROLS (%s)" % ("touch" if touch else "keyboard + mouse / gamepad"), controls(touch))
	_section(box, "WHAT POINTS BUY", shop_lines())
	_section(box, "SETTINGS", settings_lines())
	_section(box, "CREDITS", credit_lines())
	var b := Button.new(); b.text = "Back"; b.custom_minimum_size = Vector2(300, 60); b.add_theme_font_size_override("font_size", 28)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.pressed.connect(root.queue_free); box.add_child(b)
	return root
