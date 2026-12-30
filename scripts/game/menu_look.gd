class_name MenuLook
## v10.37 title screen styling: neon button styles, fonts and colours (original, fleet palette).

const CYAN := Color(0.0, 0.898, 1.0)
const MAGENTA := Color(1.0, 0.169, 0.839)
const BASE := Color(0.043, 0.059, 0.102)
const TITLE_FONT := "res://assets/fonts/Orbitron.ttf"
const UI_FONT := "res://assets/fonts/Rajdhani-Bold.ttf"
const BODY_FONT := "res://assets/fonts/Rajdhani-Medium.ttf"

static var _fonts := {}

static func font(path: String) -> Font:
	if not _fonts.has(path):
		_fonts[path] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[path]

static func box(bg: Color, border: Color, bw := 2, glow := 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg; s.border_color = border; s.set_border_width_all(bw)
	s.border_width_left = bw + 4
	s.set_corner_radius_all(6)
	s.content_margin_left = 26; s.content_margin_right = 18
	if glow > 0.0:
		s.shadow_color = Color(border, glow); s.shadow_size = 14
	return s

## Style a menu button. [param primary] is the main PLAY button (magenta accent).
static func style_button(b: Button, primary := false, size := 30) -> void:
	var accent := MAGENTA if primary else CYAN
	b.add_theme_font_override("font", font(UI_FONT))
	b.add_theme_font_size_override("font_size", size)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_stylebox_override("normal", box(Color(BASE, 0.72), Color(accent, 0.55 if not primary else 0.85), 2, 0.18 if primary else 0.0))
	b.add_theme_stylebox_override("hover", box(Color(accent.darkened(0.75), 0.85), accent, 2, 0.35))
	b.add_theme_stylebox_override("pressed", box(Color(accent.darkened(0.55), 0.95), accent, 3, 0.6))
	b.add_theme_stylebox_override("focus", box(Color(0, 0, 0, 0), Color(MAGENTA if not primary else CYAN, 0.95), 2, 0.3))
	b.add_theme_stylebox_override("disabled", box(Color(BASE, 0.5), Color(0.4, 0.45, 0.55, 0.4)))
	b.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1) if false else accent.lerp(Color(0.9, 0.98, 1.0), 0.35))
	b.add_theme_color_override("font_pressed_color", Color(0.95, 0.98, 1.0))
	b.add_theme_color_override("font_focus_color", Color(0.9, 0.97, 1.0))
	b.focus_mode = Control.FOCUS_ALL
