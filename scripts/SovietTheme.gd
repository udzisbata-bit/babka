class_name SovietTheme
extends RefCounted

## Палитра, кэшированная тема и компактный UI-конструктор без дублирования кода.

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
static var _cached_theme: Theme = null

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

static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme
	var t := Theme.new()
	t.default_font = get_font()
	t.default_font_size = 20
	t.set_color("font_color", "Label", COL_CREAM)
	t.set_stylebox("normal", "Button", make_box(COL_PANEL_LIGHT, COL_CRIMSON, 2, 8, 14))
	t.set_stylebox("hover", "Button", make_box(COL_CRIMSON, COL_CREAM, 2, 8, 14))
	t.set_stylebox("focus", "Button", make_box(COL_CRIMSON, COL_CREAM, 2, 8, 14))
	t.set_stylebox("pressed", "Button", make_box(Color(0.58, 0.12, 0.12, 1.0), COL_GOLD, 2, 8, 14))
	t.set_stylebox("disabled", "Button", make_box(Color(0.16, 0.15, 0.18, 0.65), Color(0.32, 0.30, 0.35, 0.5), 1, 8, 14))
	t.set_color("font_color", "Button", COL_CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", COL_GOLD)
	t.set_color("font_disabled_color", "Button", COL_MUTED)
	t.set_stylebox("panel", "PanelContainer", make_box(COL_PANEL, COL_BORDER, 2, 10, 16))
	_cached_theme = t
	return t

static func style_primary_button(btn: Button, font_size: int = 22, min_h: int = 58) -> void:
	btn.add_theme_font_override("font", get_font_bold())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", make_box(COL_CRIMSON, COL_CREAM, 2, 10, 14))
	btn.add_theme_stylebox_override("hover", make_box(COL_CRIMSON_HOVER, COL_GOLD, 2, 10, 14))
	btn.add_theme_stylebox_override("pressed", make_box(Color(0.58, 0.12, 0.12, 1.0), COL_GOLD, 2, 10, 14))
	btn.add_theme_stylebox_override("disabled", make_box(Color(0.18, 0.16, 0.20, 0.7), Color(0.35, 0.33, 0.36, 0.6), 1, 10, 14))
	btn.custom_minimum_size = Vector2(0, min_h)

static func style_secondary_button(btn: Button, font_size: int = 19, min_h: int = 52) -> void:
	btn.add_theme_font_override("font", get_font_bold())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", make_box(COL_PANEL_LIGHT, Color(0.55, 0.50, 0.48, 0.8), 2, 10, 10))
	btn.add_theme_stylebox_override("hover", make_box(Color(0.28, 0.24, 0.28, 1.0), COL_CRIMSON, 2, 10, 10))
	btn.add_theme_stylebox_override("pressed", make_box(COL_CRIMSON, COL_CREAM, 2, 10, 10))
	btn.add_theme_stylebox_override("disabled", make_box(Color(0.16, 0.15, 0.18, 0.65), Color(0.30, 0.28, 0.32, 0.5), 1, 10, 10))
	btn.custom_minimum_size = Vector2(0, min_h)

static func style_gold_button(btn: Button, font_size: int = 19, min_h: int = 54) -> void:
	btn.add_theme_font_override("font", get_font_bold())
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_stylebox_override("normal", make_box(Color(0.68, 0.48, 0.12, 1.0), COL_GOLD, 2, 10, 10))
	btn.add_theme_stylebox_override("hover", make_box(Color(0.82, 0.60, 0.16, 1.0), COL_CREAM, 2, 10, 10))
	btn.add_theme_stylebox_override("pressed", make_box(Color(0.52, 0.35, 0.08, 1.0), COL_CREAM, 2, 10, 10))
	btn.add_theme_stylebox_override("disabled", make_box(Color(0.18, 0.16, 0.18, 0.7), Color(0.35, 0.33, 0.36, 0.6), 1, 10, 10))
	btn.custom_minimum_size = Vector2(0, min_h)

# ================= Компактный UI-конструктор (DRY) =================

static func make_label(text: String, size: int = 18, color: Color = COL_CREAM, bold: bool = false, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER, wrap: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	if bold:
		lbl.add_theme_font_override("font", get_font_bold())
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl

static func make_button(text: String, variant: String = "secondary", on_click: Callable = Callable(), font_size: int = 20, sfx: String = "click") -> Button:
	var btn := Button.new()
	btn.text = text
	match variant:
		"primary":
			style_primary_button(btn, font_size)
		"gold":
			style_gold_button(btn, font_size)
		_:
			style_secondary_button(btn, font_size)
	if on_click.is_valid():
		btn.pressed.connect(func():
			if sfx != "":
				AudioSynth.play_sfx(sfx, 0.02, 0.0)
			on_click.call()
		)
	return btn

static func make_card(border: Color = COL_BORDER, bg: Color = COL_PANEL_LIGHT, border_w: int = 2, radius: int = 10, pad: int = 12) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", make_box(bg, border, border_w, radius, pad))
	return card

static func make_vbox(separation: int = 10) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", separation)
	return vb

static func make_hbox(separation: int = 10) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", separation)
	return hb

static func make_icon(tex: Texture2D, side: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(side, side)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

static func clear_children(node: Node) -> void:
	for ch in node.get_children():
		ch.queue_free()

static func setup_modal(root: Control, title_text: String, panel_width: int = 470, border_col: Color = COL_CRIMSON, dim_alpha: float = 0.84, title_col: Color = COL_GOLD, title_size: int = 24, sep: int = 12) -> VBoxContainer:
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = get_theme()

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.04, 0.07, dim_alpha)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(panel_width, 0)
	panel.add_theme_stylebox_override("panel", make_box(Color(0.13, 0.11, 0.15, 0.98), border_col, 3, 12, 16))
	center.add_child(panel)

	var vb := make_vbox(sep)
	panel.add_child(vb)
	if title_text != "":
		vb.add_child(make_label(title_text, title_size, title_col, true, HORIZONTAL_ALIGNMENT_CENTER, true))
	return vb
