class_name SovietTheme
extends RefCounted

const COL_BG_DARK := Color(0.10, 0.09, 0.12, 1.0)
const COL_PANEL := Color(0.15, 0.13, 0.17, 0.95)
const COL_PANEL_LIGHT := Color(0.21, 0.18, 0.22, 1.0)
const COL_CRIMSON := Color(0.79, 0.17, 0.16, 1.0)
const COL_CRIMSON_HOVER := Color(0.90, 0.22, 0.20, 1.0)
const COL_CREAM := Color(0.95, 0.91, 0.84, 1.0)
const COL_MUTED := Color(0.70, 0.67, 0.64, 1.0)
const COL_GOLD := Color(0.90, 0.71, 0.24, 1.0)
const COL_TOXIC := Color(0.45, 0.80, 0.36, 1.0)
const COL_BORDER := Color(0.84, 0.23, 0.20, 0.90)

static var _cached_font: SystemFont = null
static var _cached_font_bold: SystemFont = null

static func get_font() -> Font:
	if _cached_font == null:
		_cached_font = SystemFont.new()
		_cached_font.font_names = PackedStringArray(["Roboto", "Segoe UI", "Arial", "DejaVu Sans", "sans-serif"])
		_cached_font.font_weight = 500
		_cached_font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return _cached_font

static func get_font_bold() -> Font:
	if _cached_font_bold == null:
		_cached_font_bold = SystemFont.new()
		_cached_font_bold.font_names = PackedStringArray(["Roboto Condensed", "Roboto", "Segoe UI", "Arial", "DejaVu Sans", "sans-serif"])
		_cached_font_bold.font_weight = 800
		_cached_font_bold.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return _cached_font_bold

static func make_box(bg: Color, border: Color = Color(0, 0, 0, 0), border_w: int = 0, radius: int = 8, pad: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	if border_w > 0:
		sb.border_color = border
		sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb

static func create_theme() -> Theme:
	var t := Theme.new()
	var font := get_font()
	t.default_font = font
	t.default_font_size = 20

	# Labels
	t.set_color("font_color", "Label", COL_CREAM)

	# Primary Buttons
	var btn_normal := make_box(COL_PANEL_LIGHT, COL_CRIMSON, 2, 8, 14)
	var btn_hover := make_box(COL_CRIMSON, COL_CREAM, 2, 8, 14)
	var btn_pressed := make_box(Color(0.58, 0.12, 0.12, 1.0), COL_GOLD, 2, 8, 14)
	var btn_disabled := make_box(Color(0.16, 0.15, 0.18, 0.65), Color(0.32, 0.30, 0.35, 0.5), 1, 8, 14)

	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("focus", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_pressed)
	t.set_stylebox("disabled", "Button", btn_disabled)
	t.set_color("font_color", "Button", COL_CREAM)
	t.set_color("font_hover_color", "Button", Color(1, 1, 1, 1))
	t.set_color("font_pressed_color", "Button", COL_GOLD)
	t.set_color("font_disabled_color", "Button", COL_MUTED)

	# Panels
	t.set_stylebox("panel", "PanelContainer", make_box(COL_PANEL, COL_BORDER, 2, 10, 16))
	return t

static func style_primary_button(btn: Button, font_size: int = 24) -> void:
	btn.add_theme_font_override("font", get_font_bold())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", make_box(COL_CRIMSON, COL_CREAM, 2, 10, 16))
	btn.add_theme_stylebox_override("hover", make_box(COL_CRIMSON_HOVER, COL_GOLD, 2, 10, 16))
	btn.add_theme_stylebox_override("pressed", make_box(Color(0.58, 0.12, 0.12, 1.0), COL_GOLD, 2, 10, 16))
	btn.add_theme_stylebox_override("disabled", make_box(Color(0.18, 0.16, 0.20, 0.7), Color(0.35, 0.33, 0.36, 0.6), 1, 10, 16))
	btn.custom_minimum_size = Vector2(0, 64)

static func style_secondary_button(btn: Button, font_size: int = 20) -> void:
	btn.add_theme_font_override("font", get_font_bold())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", make_box(COL_PANEL_LIGHT, Color(0.55, 0.50, 0.48, 0.8), 2, 10, 12))
	btn.add_theme_stylebox_override("hover", make_box(Color(0.28, 0.24, 0.28, 1.0), COL_CRIMSON, 2, 10, 12))
	btn.add_theme_stylebox_override("pressed", make_box(COL_CRIMSON, COL_CREAM, 2, 10, 12))
	btn.add_theme_stylebox_override("disabled", make_box(Color(0.16, 0.15, 0.18, 0.65), Color(0.30, 0.28, 0.32, 0.5), 1, 10, 12))
	btn.custom_minimum_size = Vector2(0, 56)

static func style_gold_button(btn: Button, font_size: int = 20) -> void:
	btn.add_theme_font_override("font", get_font_bold())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", make_box(Color(0.68, 0.48, 0.12, 1.0), COL_GOLD, 2, 10, 12))
	btn.add_theme_stylebox_override("hover", make_box(Color(0.82, 0.60, 0.16, 1.0), COL_CREAM, 2, 10, 12))
	btn.add_theme_stylebox_override("pressed", make_box(Color(0.52, 0.35, 0.08, 1.0), COL_CREAM, 2, 10, 12))
	btn.add_theme_stylebox_override("disabled", make_box(Color(0.18, 0.16, 0.18, 0.7), Color(0.35, 0.33, 0.36, 0.6), 1, 10, 12))
	btn.custom_minimum_size = Vector2(0, 58)
