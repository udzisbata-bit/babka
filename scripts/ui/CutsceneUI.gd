class_name CutsceneUI
extends Control

## Движок сюжетных катсцен в формате комикса:
## иллюстрация по центру экрана, диалоговая комикс-плашка строго снизу, кнопка «✕» для выхода назад.

signal finished
signal closed

var slides: Array = []
var idx: int = 0
var anim_t: float = 0.0
var _target_stage_id: String = ""
var _is_locked: bool = false

var stage_area: Control
var _text_size: int = 17
var lbl_header: Label
var lbl_speaker: Label
var lbl_counter: Label
var lbl_text: Label
var btn_close: Button
var btn_next: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.get_theme()
	_build_ui()
	_fit_slide_text()

## Подгоняет плашку под ширину экрана: текст всегда целиком виден над кнопкой,
## заголовок главы не рассыпается на короткие строки.
func _fit_slide_text() -> void:
	if lbl_text == null:
		return
	var vp := get_viewport_rect().size
	var w := clampf(vp.x - 110.0, 250.0, 720.0)
	lbl_text.custom_minimum_size.x = w
	var size := 17
	var h := _wrapped_height(lbl_text.text, w, size)
	if h > 188.0:
		size = 15
		h = _wrapped_height(lbl_text.text, w, size)
	if size != _text_size:
		_text_size = size
		lbl_text.add_theme_font_size_override("font_size", size)
	lbl_text.custom_minimum_size.y = clampf(h + 8.0, 44.0, 260.0)
	if lbl_header != null:
		lbl_header.custom_minimum_size.x = maxf(140.0, w - 60.0)
	if btn_close != null:
		btn_close.custom_minimum_size = Vector2(48.0, 48.0)

## Высота текста с учётом переноса слов (Font.get_string_size сам строки не переносит).
func _wrapped_height(text: String, max_w: float, size: int) -> float:
	var f := SovietTheme.get_font()
	var line_h: float = float(f.get_height(size)) * 1.28
	var lines := 0
	for raw in String(text).split("\n"):
		var line := ""
		for word in String(raw).split(" "):
			var test := (line + " " + word) if line != "" else word
			if line != "" and f.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w:
				lines += 1
				line = word
			else:
				line = test
		lines += 1
	return float(lines) * line_h

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible:
		_fit_slide_text()

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)

	var root_vb := SovietTheme.make_vbox(12)
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(root_vb)

	# Верхняя панель: название главы + крестик «✕» справа
	var top_bar := SovietTheme.make_hbox(10)
	top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.add_child(top_bar)

	var header_card := SovietTheme.make_card(SovietTheme.COL_GOLD, Color(0.08, 0.06, 0.11, 0.90), 2, 8, 8)
	header_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_header = SovietTheme.make_label("СЮЖЕТ", 13, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	header_card.add_child(lbl_header)
	top_bar.add_child(header_card)

	btn_close = SovietTheme.make_button("✕", "secondary", _close, 20)
	btn_close.custom_minimum_size = Vector2(48, 48)
	top_bar.add_child(btn_close)

	# Центральная зона под персонажей и комикс-иллюстрацию (растягивается по высоте)
	stage_area = Control.new()
	stage_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(stage_area)

	# Нижняя комикс-плашка (всегда строго внизу, во всю ширину экрана)
	var comic_frame := PanelContainer.new()
	comic_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comic_frame.add_theme_stylebox_override("panel", SovietTheme.make_box(Color(0.95, 0.91, 0.84, 0.92), Color(0.05, 0.04, 0.07, 1.0), 3, 12, 4))
	root_vb.add_child(comic_frame)

	var comic_card := PanelContainer.new()
	comic_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comic_card.add_theme_stylebox_override("panel", SovietTheme.make_box(Color(0.11, 0.09, 0.15, 0.97), SovietTheme.COL_CRIMSON, 2, 9, 16))
	comic_frame.add_child(comic_card)

	var vb := SovietTheme.make_vbox(8)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	comic_card.add_child(vb)

	var top_row := SovietTheme.make_hbox(8)
	var speaker_badge := PanelContainer.new()
	speaker_badge.add_theme_stylebox_override("panel", SovietTheme.make_box(SovietTheme.COL_GOLD, Color(0.06, 0.05, 0.08, 1.0), 2, 6, 6))
	lbl_speaker = SovietTheme.make_label("", 17, Color(0.08, 0.06, 0.09, 1.0), true, HORIZONTAL_ALIGNMENT_CENTER)
	speaker_badge.add_child(lbl_speaker)
	top_row.add_child(speaker_badge)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	lbl_counter = SovietTheme.make_label("", 14, SovietTheme.COL_MUTED, true, HORIZONTAL_ALIGNMENT_RIGHT)
	top_row.add_child(lbl_counter)
	vb.add_child(top_row)

	lbl_text = SovietTheme.make_label("", 17, SovietTheme.COL_CREAM, false, HORIZONTAL_ALIGNMENT_CENTER, true)
	lbl_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(lbl_text)

	btn_next = SovietTheme.make_button("ДАЛЕЕ →", "primary", _advance, 19)
	btn_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		lbl_counter.text = "ЗАКРЫТО"
		lbl_text.text = "Эта часть истории пока закрыта — сначала пройди Этап 1 «Двор панелек», чтобы открыть дорогу на Сабес.\nНажми ✕ или кнопку ниже, чтобы выйти назад."
		_fit_slide_text()
		btn_next.text = "НАЗАД К ЭТАПАМ"
		queue_redraw()
		return true

	var loaded := StagesData.get_cutscene(cutscene_id)
	if loaded.is_empty():
		visible = false
		return false
	slides = loaded
	var title := StagesData.get_cutscene_title(cutscene_id)
	if GameState.story_day > 1 and cutscene_id == "intro_courtyard":
		title += " • ДЕНЬ %d" % GameState.story_day
	lbl_header.text = title
	_show_slide()
	return true

func _show_slide() -> void:
	var s: Dictionary = slides[idx]
	lbl_speaker.text = String(s.get("speaker", ""))
	lbl_text.text = String(s.get("text", ""))
	lbl_counter.text = "%d / %d" % [idx + 1, slides.size()]
	_fit_slide_text()
	if idx >= slides.size() - 1:
		if _target_stage_id == "__next_day__":
			btn_next.text = "НОВЫЙ ДЕНЬ (ДЕНЬ %d) →" % (GameState.story_day + 1)
		elif _target_stage_id != "":
			btn_next.text = "В БОЙ! →"
		else:
			btn_next.text = "ЗАКРЫТЬ →"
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
	var is_home := false
	if not _is_locked and not slides.is_empty() and idx < slides.size():
		var s: Dictionary = slides[idx]
		tint = s.get("tint", tint)
		bg_file = String(s.get("bg", ""))
		portrait_file = String(s.get("portrait", ""))
		is_home = bool(s.get("home_scene", false))
	elif _is_locked:
		tint = Color(0.08, 0.07, 0.11, 1.0)
		bg_file = "courtyard.jpg"

	var bg := SpriteCache.get_bg(bg_file) if bg_file != "" else null
	if bg != null:
		SpriteCache.draw_cover(self, bg, sz, Color(0.92, 0.88, 0.86, 1.0))
		draw_rect(Rect2(Vector2.ZERO, sz), Color(tint.r, tint.g, tint.b, 0.72 if is_home else (0.62 if _is_locked else 0.48)), true)
	else:
		draw_rect(Rect2(Vector2.ZERO, sz), tint, true)

	var area_rect := stage_area.get_global_rect() if is_instance_valid(stage_area) and stage_area.size.y > 20.0 else Rect2(Vector2(24.0, 96.0), Vector2(sz.x - 48.0, sz.y * 0.52))
	var center := area_rect.position + area_rect.size * 0.5
	var max_h := minf(330.0, area_rect.size.y * 0.84)

	# Мягкий комикс-ореол за персонажами по центру сцены
	draw_circle(center, minf(area_rect.size.x * 0.34, 155.0) + sin(anim_t * 2.2) * 6.0, Color(0.95, 0.72, 0.28, 0.14))

	if _is_locked:
		draw_arc(center + Vector2(0.0, -34.0), 34.0, PI, TAU, 24, SovietTheme.COL_GOLD, 10.0, true)
		draw_rect(Rect2(center + Vector2(-48.0, -14.0), Vector2(96.0, 74.0)), SovietTheme.COL_GOLD, true)
		draw_circle(center + Vector2(0.0, 18.0), 10.0, Color(0.12, 0.10, 0.14, 1.0))
		draw_rect(Rect2(center + Vector2(-5.0, 22.0), Vector2(10.0, 22.0)), Color(0.12, 0.10, 0.14, 1.0), true)
		return

	if is_home:
		_draw_home_decor(center, max_h)

	match portrait_file:
		"cat":
			var cat_tex := SpriteCache.get_tex("cat.png")
			if cat_tex != null:
				SpriteCache.draw_fitted(self, cat_tex, center + Vector2(0.0, sin(anim_t * 3.0) * 4.0), Vector2(max_h, max_h), Color.WHITE, false)
			else:
				_draw_cat(center + Vector2(0.0, 24.0), 1.35)
		"home_pair":
			var babka_tex := SpriteCache.get_tex("babka_walk_4.png")
			if babka_tex != null:
				SpriteCache.draw_fitted(self, babka_tex, center + Vector2(-72.0, sin(anim_t * 2.6) * 5.0), Vector2(max_h * 0.92, max_h * 0.92), Color.WHITE, false)
			var pair_cat := SpriteCache.get_tex("cat.png")
			if pair_cat != null:
				SpriteCache.draw_fitted(self, pair_cat, center + Vector2(84.0, 36.0), Vector2(max_h * 0.6, max_h * 0.6), Color.WHITE, false)
			else:
				_draw_cat(center + Vector2(96.0, 58.0), 1.05)
		"":
			pass
		_:
			var tex := SpriteCache.get_tex(portrait_file)
			if tex != null:
				var bob := sin(anim_t * 2.8) * 6.0
				SpriteCache.draw_fitted(self, tex, center + Vector2(0.0, bob), Vector2(280.0, max_h), Color.WHITE, false)

func _draw_home_decor(center: Vector2, max_h: float) -> void:
	# Уютный ковёр/столик с чаем и мандаринами на домашней сцене
	var table_y := center.y + max_h * 0.38
	draw_rect(Rect2(Vector2(center.x - 165.0, table_y), Vector2(330.0, 20.0)), Color(0.46, 0.26, 0.15, 0.92), true)
	draw_rect(Rect2(Vector2(center.x - 165.0, table_y), Vector2(330.0, 20.0)), Color(0.90, 0.72, 0.32, 0.55), false, 2.0)
	# Кружка чая с паром
	var mug := Vector2(center.x - 92.0, table_y - 12.0)
	draw_rect(Rect2(mug + Vector2(-12.0, -14.0), Vector2(24.0, 26.0)), Color(0.92, 0.88, 0.80, 0.95), true)
	draw_rect(Rect2(mug + Vector2(-10.0, -12.0), Vector2(20.0, 12.0)), Color(0.68, 0.22, 0.14, 0.90), true)
	for i in range(3):
		var sx := mug.x - 6.0 + float(i) * 6.0 + sin(anim_t * 3.0 + float(i)) * 2.5
		draw_line(Vector2(sx, mug.y - 20.0), Vector2(sx, mug.y - 34.0), Color(0.95, 0.92, 0.86, 0.38), 2.0)
	# Тарелка с мандаринами
	var plate := Vector2(center.x + 8.0, table_y - 4.0)
	draw_circle(plate, 16.0, Color(0.92, 0.90, 0.86, 0.90))
	draw_circle(plate + Vector2(-5.0, -5.0), 6.5, Color(1.0, 0.54, 0.10, 1.0))
	draw_circle(plate + Vector2(5.0, -4.0), 6.5, Color(1.0, 0.58, 0.12, 1.0))
	draw_circle(plate + Vector2(0.0, -10.0), 6.0, Color(0.98, 0.48, 0.08, 1.0))
	# Миска Барсика с рыбкой
	var bowl := Vector2(center.x + 102.0, table_y + 26.0)
	draw_rect(Rect2(bowl + Vector2(-24.0, -6.0), Vector2(48.0, 14.0)), Color(0.84, 0.22, 0.18, 0.95), true)
	draw_circle(bowl + Vector2(0.0, -6.0), 12.0, Color(0.76, 0.84, 0.92, 0.95))

func _draw_cat(pos: Vector2, scale_k: float) -> void:
	var sway := sin(anim_t * 3.6) * 10.0 * scale_k
	# Тень
	draw_circle(pos + Vector2(0.0, 38.0 * scale_k), 40.0 * scale_k, Color(0.03, 0.02, 0.05, 0.45))
	# Хвост
	var tail_pts := PackedVector2Array([
		pos + Vector2(30.0 * scale_k, 24.0 * scale_k),
		pos + Vector2(56.0 * scale_k, 12.0 * scale_k + sway * 0.5),
		pos + Vector2(64.0 * scale_k, -14.0 * scale_k + sway)
	])
	draw_polyline(tail_pts, Color(0.88, 0.50, 0.18, 1.0), 10.0 * scale_k, true)
	# Пузатое туловище
	draw_circle(pos + Vector2(0.0, 10.0 * scale_k), 36.0 * scale_k, Color(0.92, 0.56, 0.22, 1.0))
	draw_circle(pos + Vector2(0.0, 16.0 * scale_k), 22.0 * scale_k, Color(0.98, 0.86, 0.68, 0.95))
	# Лапки
	draw_circle(pos + Vector2(-16.0 * scale_k, 34.0 * scale_k), 10.0 * scale_k, Color(0.98, 0.86, 0.68, 1.0))
	draw_circle(pos + Vector2(16.0 * scale_k, 34.0 * scale_k), 10.0 * scale_k, Color(0.98, 0.86, 0.68, 1.0))
	# Голова + ушки
	var head := pos + Vector2(0.0, -32.0 * scale_k)
	var ear_l := PackedVector2Array([head + Vector2(-26, -10) * scale_k, head + Vector2(-28, -38) * scale_k, head + Vector2(-6, -22) * scale_k])
	var ear_r := PackedVector2Array([head + Vector2(26, -10) * scale_k, head + Vector2(28, -38) * scale_k, head + Vector2(6, -22) * scale_k])
	draw_colored_polygon(ear_l, Color(0.90, 0.52, 0.20, 1.0))
	draw_colored_polygon(ear_r, Color(0.90, 0.52, 0.20, 1.0))
	draw_circle(head, 27.0 * scale_k, Color(0.94, 0.58, 0.24, 1.0))
	# Глаза, нос, усы
	draw_circle(head + Vector2(-10.0, -3.0) * scale_k, 4.8 * scale_k, Color(0.45, 0.92, 0.35, 1.0))
	draw_circle(head + Vector2(10.0, -3.0) * scale_k, 4.8 * scale_k, Color(0.45, 0.92, 0.35, 1.0))
	draw_circle(head + Vector2(-10.0, -3.0) * scale_k, 2.2 * scale_k, Color(0.06, 0.05, 0.08, 1.0))
	draw_circle(head + Vector2(10.0, -3.0) * scale_k, 2.2 * scale_k, Color(0.06, 0.05, 0.08, 1.0))
	draw_circle(head + Vector2(0.0, 6.0) * scale_k, 3.6 * scale_k, Color(0.96, 0.56, 0.60, 1.0))
	for side in [-1.0, 1.0]:
		for row in [-1.0, 0.0, 1.0]:
			draw_line(head + Vector2(12.0 * side, 7.0 + row * 4.0) * scale_k, head + Vector2(36.0 * side, 5.0 + row * 6.0) * scale_k, Color(0.98, 0.94, 0.88, 0.85), 1.8)
