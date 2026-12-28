class_name CutsceneUI
extends Control

## Лёгкий движок сюжетных катсцен (слайды: фон, портрет, говорящий, реплика).
## Поддерживает заголовок главы, крестик «✕» для выхода назад и состояние закрытой главы.

signal finished
signal closed

var slides: Array = []
var idx: int = 0
var anim_t: float = 0.0
var _target_stage_id: String = ""
var _is_locked: bool = false

var lbl_header: Label
var lbl_speaker: Label
var lbl_text: Label
var lbl_counter: Label
var btn_close: Button
var btn_next: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.get_theme()
	_build_ui()

func _build_ui() -> void:
	btn_close = SovietTheme.make_button("✕", "secondary", _close, 22)
	btn_close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_close.offset_left = -70.0
	btn_close.offset_right = -16.0
	btn_close.offset_top = 16.0
	btn_close.offset_bottom = 70.0
	btn_close.z_index = 5
	add_child(btn_close)

	lbl_header = SovietTheme.make_label("СЮЖЕТ", 15, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_LEFT)
	lbl_header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lbl_header.offset_left = 20.0
	lbl_header.offset_right = -82.0
	lbl_header.offset_top = 26.0
	lbl_header.offset_bottom = 62.0
	add_child(lbl_header)

	var bottom := MarginContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -290.0
	bottom.offset_bottom = -20.0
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
	lbl_text.custom_minimum_size = Vector2(0, 108)
	vb.add_child(lbl_text)

	btn_next = SovietTheme.make_button("ДАЛЕЕ →", "primary", _advance, 20)
	vb.add_child(btn_next)

func play(cutscene_id: String, target_stage_id: String = "", locked: bool = false) -> bool:
	_target_stage_id = target_stage_id
	_is_locked = locked
	idx = 0
	anim_t = 0.0
	visible = true
	if locked:
		slides = []
		lbl_header.text = StagesData.get_cutscene_title(cutscene_id)
		lbl_speaker.text = "ДОСТУП ЗАКРЫТ"
		lbl_counter.text = "ГЛАВА ЗАКРЫТА"
		lbl_text.text = "Эта часть истории пока закрыта — сначала пройди Этап 1 «Двор панелек», чтобы открыть дорогу на Сабес.\nНажми ✕ или кнопку ниже, чтобы выйти назад."
		btn_next.text = "НАЗАД К ЭТАПАМ"
		queue_redraw()
		return true

	var loaded := StagesData.get_cutscene(cutscene_id)
	if loaded.is_empty():
		visible = false
		return false
	slides = loaded
	lbl_header.text = StagesData.get_cutscene_title(cutscene_id)
	_show_slide()
	return true

func _show_slide() -> void:
	var s: Dictionary = slides[idx]
	lbl_speaker.text = String(s.get("speaker", ""))
	lbl_text.text = String(s.get("text", ""))
	lbl_counter.text = "%d / %d" % [idx + 1, slides.size()]
	if idx >= slides.size() - 1:
		btn_next.text = "В БОЙ! →" if _target_stage_id != "" else "ЗАКРЫТЬ →"
	else:
		btn_next.text = "ДАЛЕЕ →"
	queue_redraw()

func _advance() -> void:
	if _is_locked:
		_close()
		return
	idx += 1
	if idx >= slides.size():
		_finish()
	else:
		_show_slide()

func _finish() -> void:
	visible = false
	finished.emit()

func _close() -> void:
	visible = false
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_advance()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			_close()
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
	if not _is_locked and not slides.is_empty() and idx < slides.size():
		var s: Dictionary = slides[idx]
		tint = s.get("tint", tint)
		bg_file = String(s.get("bg", ""))
		portrait_file = String(s.get("portrait", ""))
	elif _is_locked:
		tint = Color(0.08, 0.07, 0.11, 1.0)
		bg_file = "courtyard.jpg"

	var bg := SpriteCache.get_bg(bg_file) if bg_file != "" else null
	if bg != null:
		SpriteCache.draw_cover(self, bg, sz, Color(0.92, 0.88, 0.86, 1.0))
		draw_rect(Rect2(Vector2.ZERO, sz), Color(tint.r, tint.g, tint.b, 0.62 if _is_locked else 0.46), true)
	else:
		draw_rect(Rect2(Vector2.ZERO, sz), tint, true)

	# Кинематографические полосы сверху/снизу и мягкий ореол
	draw_rect(Rect2(0.0, 0.0, sz.x, 86.0), Color(0.03, 0.02, 0.05, 0.84), true)
	draw_circle(Vector2(sz.x * 0.5, sz.y * 0.40), 150.0 + sin(anim_t * 2.0) * 8.0, Color(0.86, 0.20, 0.16, 0.18))

	if portrait_file != "":
		var tex := SpriteCache.get_tex(portrait_file)
		if tex != null:
			var bob := sin(anim_t * 2.8) * 6.0
			SpriteCache.draw_fitted(self, tex, Vector2(sz.x * 0.5, sz.y * 0.40 + bob), Vector2(280.0, 340.0), Color.WHITE, false)
	elif _is_locked:
		var c := Vector2(sz.x * 0.5, sz.y * 0.38)
		draw_arc(c + Vector2(0.0, -34.0), 34.0, PI, TAU, 24, SovietTheme.COL_GOLD, 10.0, true)
		draw_rect(Rect2(c + Vector2(-48.0, -14.0), Vector2(96.0, 74.0)), SovietTheme.COL_GOLD, true)
		draw_circle(c + Vector2(0.0, 18.0), 10.0, Color(0.12, 0.10, 0.14, 1.0))
		draw_rect(Rect2(c + Vector2(-5.0, 22.0), Vector2(10.0, 22.0)), Color(0.12, 0.10, 0.14, 1.0), true)
