class_name CutsceneUI
extends Control

## Лёгкий движок сюжетных катсцен (слайды: фон, портрет, говорящий, реплика).
## Данные лежат в StagesData.CUTSCENES. Поддерживает нарисованные фоны/арты из assets/bg/ и assets/sprites/.

signal finished

var slides: Array = []
var idx: int = 0
var anim_t: float = 0.0

var lbl_speaker: Label
var lbl_text: Label
var lbl_counter: Label
var btn_next: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.get_theme()
	_build_ui()

func _build_ui() -> void:
	var btn_skip := SovietTheme.make_button("ПРОПУСТИТЬ >>", "secondary", _finish, 15)
	btn_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_skip.offset_left = -190.0
	btn_skip.offset_right = -18.0
	btn_skip.offset_top = 20.0
	btn_skip.offset_bottom = 66.0
	add_child(btn_skip)

	var bottom := MarginContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -270
	bottom.offset_bottom = -22
	bottom.add_theme_constant_override("margin_left", 20)
	bottom.add_theme_constant_override("margin_right", 20)
	add_child(bottom)

	var card := SovietTheme.make_card(SovietTheme.COL_CRIMSON, Color(0.10, 0.08, 0.13, 0.94), 3, 12, 16)
	bottom.add_child(card)

	var vb := SovietTheme.make_vbox(10)
	card.add_child(vb)

	var top_row := SovietTheme.make_hbox(8)
	lbl_speaker = SovietTheme.make_label("", 20, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_LEFT)
	lbl_speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_counter = SovietTheme.make_label("", 14, SovietTheme.COL_MUTED, true, HORIZONTAL_ALIGNMENT_RIGHT)
	top_row.add_child(lbl_speaker)
	top_row.add_child(lbl_counter)
	vb.add_child(top_row)

	lbl_text = SovietTheme.make_label("", 19, SovietTheme.COL_CREAM, false, HORIZONTAL_ALIGNMENT_LEFT, true)
	lbl_text.custom_minimum_size = Vector2(0, 96)
	vb.add_child(lbl_text)

	btn_next = SovietTheme.make_button("ДАЛЕЕ →", "primary", _advance, 20)
	vb.add_child(btn_next)

func play(cutscene_id: String) -> bool:
	var loaded := StagesData.get_cutscene(cutscene_id)
	if loaded.is_empty():
		return false
	slides = loaded
	idx = 0
	anim_t = 0.0
	visible = true
	_show_slide()
	return true

func _show_slide() -> void:
	var s: Dictionary = slides[idx]
	lbl_speaker.text = String(s.get("speaker", ""))
	lbl_text.text = String(s.get("text", ""))
	lbl_counter.text = "%d / %d" % [idx + 1, slides.size()]
	btn_next.text = "В БОЙ! →" if idx >= slides.size() - 1 else "ДАЛЕЕ →"
	queue_redraw()

func _advance() -> void:
	idx += 1
	if idx >= slides.size():
		_finish()
	else:
		_show_slide()

func _finish() -> void:
	visible = false
	finished.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
		_advance()
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not visible:
		return
	anim_t += delta
	queue_redraw()

func _draw() -> void:
	var sz := get_viewport_rect().size
	var tint := Color(0.14, 0.08, 0.12, 1.0)
	var bg_file := ""
	var portrait_file := ""
	if not slides.is_empty() and idx < slides.size():
		var s: Dictionary = slides[idx]
		tint = s.get("tint", tint)
		bg_file = String(s.get("bg", ""))
		portrait_file = String(s.get("portrait", ""))

	var bg := SpriteCache.get_bg(bg_file) if bg_file != "" else null
	if bg != null:
		SpriteCache.draw_cover(self, bg, sz, Color(0.92, 0.88, 0.86, 1.0))
		draw_rect(Rect2(Vector2.ZERO, sz), Color(tint.r, tint.g, tint.b, 0.46), true)
	else:
		draw_rect(Rect2(Vector2.ZERO, sz), tint, true)

	# Кинематографические полосы сверху/снизу и мягкий закатный ореол
	draw_rect(Rect2(0.0, 0.0, sz.x, 86.0), Color(0.03, 0.02, 0.05, 0.80), true)
	draw_circle(Vector2(sz.x * 0.5, sz.y * 0.42), 150.0 + sin(anim_t * 2.0) * 8.0, Color(0.86, 0.20, 0.16, 0.18))

	if portrait_file != "":
		var tex := SpriteCache.get_tex(portrait_file)
		if tex != null:
			var bob := sin(anim_t * 2.8) * 6.0
			SpriteCache.draw_fitted(self, tex, Vector2(sz.x * 0.5, sz.y * 0.42 + bob), Vector2(280.0, 340.0), Color.WHITE, false)
