class_name MainMenuUI
extends Control

## Главное меню по HTML-макету: агитплакат, крупная Баба Зина и компактная панель управления.
## Игровые переходы и сигналы сохранены — меняется только композиция экрана.

const BG_PATH := "courtyard.jpg"
const BABKA_PORTRAIT := "babka_walk_4.png"
const TICKET_ICON := preload("res://assets/ui/ticket.svg")
const GOLD_ICON := preload("res://assets/ui/gold_coin.svg")

signal play_pressed
signal stages_pressed
signal base_pressed
signal kiosk_pressed
signal shop_pressed
signal achievements_pressed

var lbl_day: Label
var lbl_talony: Label
var lbl_gold: Label
var lbl_stats: Label
var lbl_ach_subtitle: Label
var btn_play: Button
var btn_base: Button
var btn_ach: Button
var btn_music: Button
var portrait_slot: Control
var time_acc: float = 0.0
var embers: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.get_theme()
	for i in range(26):
		embers.append({"x": randf(), "y": randf(), "spd": randf_range(0.025, 0.075), "size": randf_range(1.5, 3.5), "phase": randf() * TAU})
	_build_ui()
	GameState.changed.connect(refresh_stats)
	refresh_stats()

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var vb := SovietTheme.make_vbox(8)
	vb.alignment = BoxContainer.ALIGNMENT_BEGIN
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(vb)

	# Верхний HUD: собственные SVG-иконки вместо символов, которые ломаются на системных шрифтах.
	var hud := SovietTheme.make_card(Color(0.78, 0.18, 0.15, 0.96), Color(0.10, 0.09, 0.12, 0.94), 2, 8, 8)
	var hud_box := SovietTheme.make_vbox(4)
	hud.add_child(hud_box)

	var resource_row := SovietTheme.make_hbox(7)
	resource_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_box.add_child(resource_row)

	lbl_day = SovietTheme.make_label("", 12, SovietTheme.COL_CREAM, true)
	resource_row.add_child(lbl_day)
	resource_row.add_child(_make_resource_icon(TICKET_ICON))
	lbl_talony = SovietTheme.make_label("", 12, SovietTheme.COL_CREAM, true)
	resource_row.add_child(lbl_talony)
	resource_row.add_child(_make_resource_icon(GOLD_ICON))
	lbl_gold = SovietTheme.make_label("", 12, SovietTheme.COL_GOLD, true)
	resource_row.add_child(lbl_gold)

	lbl_stats = SovietTheme.make_label("", 11, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	hud_box.add_child(lbl_stats)
	vb.add_child(hud)

	# Логотип и слоган.
	vb.add_child(SovietTheme.make_label("★  СОВЕТСКОЕ АНИМЕ • ПОСТ-ПАНК ВЫЖИВАНИЕ  ★", 11, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_CENTER, true))
	vb.add_child(SovietTheme.make_label("ПОСЛЕДНЯЯ\nПЯТИЛЕТКА", 34, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_CENTER, true))
	vb.add_child(SovietTheme.make_label("Баба Зина против хтонической славянской нечисти", 13, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))

	# Центральная сцена растёт на свободное место и удерживает нижний док у нижнего края.
	portrait_slot = Control.new()
	portrait_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_slot.custom_minimum_size = Vector2(0, 220)
	vb.add_child(portrait_slot)

	btn_play = SovietTheme.make_button("В БОЙ", "primary", func(): play_pressed.emit(), 22)
	btn_play.custom_minimum_size.y = 58
	vb.add_child(btn_play)

	var secondary := SovietTheme.make_hbox(8)
	secondary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(secondary)

	btn_base = SovietTheme.make_button("БАЗА", "gold", func(): base_pressed.emit(), 15)
	btn_base.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_base.custom_minimum_size.y = 48
	secondary.add_child(btn_base)

	var stages_btn := SovietTheme.make_button("ЭТАПЫ / СЮЖЕТ", "gold", func(): stages_pressed.emit(), 15)
	stages_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stages_btn.custom_minimum_size.y = 48
	secondary.add_child(stages_btn)

	# В нижнем доке заголовок и пояснение — отдельные строки с разной иерархией.
	var dock := SovietTheme.make_hbox(7)
	dock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(dock)

	var kiosk_btn := _make_dock_button("КИОСК", "Улучшения", func(): kiosk_pressed.emit())
	kiosk_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock.add_child(kiosk_btn)

	btn_ach = _make_dock_button("ДОСКА ПОЧЁТА", "", func(): achievements_pressed.emit())
	btn_ach.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock.add_child(btn_ach)

	var shop_btn := _make_dock_button("ЛАРЁК", "Тест", func(): shop_pressed.emit())
	shop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dock.add_child(shop_btn)

	btn_music = SovietTheme.make_button("", "secondary", func():
		AudioSynth.cycle_track()
		refresh_stats()
	, 12)
	btn_music.custom_minimum_size.y = 38
	vb.add_child(btn_music)

	# Контрастная подложка и обводка не дают футеру теряться на фоне.
	var footer := SovietTheme.make_card(Color(0, 0, 0, 0), Color(0.035, 0.025, 0.045, 0.82), 0, 6, 4)
	var footer_label := SovietTheme.make_label("v0.6 • Цикл дней и Кот Барсик • Квартира и Дача • Комикс-катсцены", 9, Color(0.91, 0.87, 0.80, 1.0), false, HORIZONTAL_ALIGNMENT_CENTER, true)
	footer_label.add_theme_constant_override("outline_size", 2)
	footer_label.add_theme_color_override("font_outline_color", Color(0.02, 0.015, 0.025, 1.0))
	footer.add_child(footer_label)
	vb.add_child(footer)

func _make_resource_icon(icon_texture: Texture2D) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = icon_texture
	icon.custom_minimum_size = Vector2(18, 18)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon

func _make_dock_button(title: String, subtitle: String, on_click: Callable) -> Button:
	var button := SovietTheme.make_button("", "secondary", Callable(), 12)
	button.custom_minimum_size = Vector2(0, 60)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		on_click.call()
	)
	var content := SovietTheme.make_vbox(0)
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 3
	content.offset_right = -3
	content.offset_top = 2
	content.offset_bottom = -2
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(content)

	var title_label := SovietTheme.make_label(title, 11, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(title_label)
	if subtitle != "":
		var subtitle_label := SovietTheme.make_label(subtitle, 9, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true)
		subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(subtitle_label)
	elif title == "ДОСКА ПОЧЁТА":
		lbl_ach_subtitle = SovietTheme.make_label("", 9, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER)
		lbl_ach_subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(lbl_ach_subtitle)
	return button

func refresh_stats() -> void:
	if lbl_stats == null:
		return
	lbl_day.text = "ДЕНЬ %d" % GameState.story_day
	lbl_talony.text = "%d" % GameState.talony
	lbl_gold.text = "%d" % GameState.gold_talony
	# best_kills — сохранённый рекорд по числу уничтоженной нечисти; не подменяем его текущими убийствами.
	lbl_stats.text = "%s: Ур. %d/%d   •   Хтонь: %d   •   Рекорд: %s" % [
		GameState.get_rank_title(),
		GameState.get_base_total_level(),
		GameState.get_base_max_level(),
		GameState.best_kills,
		GameState.format_time(GameState.best_time)
	]
	if btn_play != null:
		btn_play.text = "В БОЙ — ДЕНЬ %d (ДВОР)" % GameState.story_day if GameState.story_day > 1 else "В БОЙ — ДВОР ПАНЕЛЕК"
	if btn_base != null:
		var nxt := GameState.get_next_rank()
		if nxt.is_empty():
			btn_base.text = "БАЗА: %s ★" % GameState.get_rank_title()
		else:
			btn_base.text = "БАЗА: %s → %s" % [GameState.get_rank_title(), String(nxt.get("title", ""))]
	if lbl_ach_subtitle != null:
		lbl_ach_subtitle.text = "%d/%d" % [GameState.get_unlocked_count(), GameData.ACHIEVEMENTS.size()]
	if btn_music != null:
		btn_music.text = "♪  %s   •   ON" % AudioSynth.get_track_label().to_upper()

func _process(delta: float) -> void:
	time_acc += delta
	for e in embers:
		e["y"] = float(e["y"]) - float(e["spd"]) * delta
		if float(e["y"]) < -0.05:
			e["y"] = 1.05
			e["x"] = randf()
	queue_redraw()

func _draw() -> void:
	var sz := get_viewport_rect().size
	var bg := SpriteCache.get_bg(BG_PATH)
	if bg != null:
		SpriteCache.draw_cover(self, bg, sz)
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.035, 0.025, 0.045, 0.42), true)
		_draw_portrait(sz)
	else:
		draw_rect(Rect2(Vector2.ZERO, sz), SovietTheme.COL_BG_DARK, true)
	for e in embers:
		var ep := Vector2(float(e["x"]) * sz.x + sin(time_acc * 1.8 + float(e["phase"])) * 10.0, float(e["y"]) * sz.y)
		draw_circle(ep, float(e["size"]), Color(0.95, 0.48, 0.22, 0.34))

func _draw_portrait(sz: Vector2) -> void:
	var tex := SpriteCache.get_tex(BABKA_PORTRAIT)
	if tex == null or portrait_slot == null or portrait_slot.size.y <= 1.0:
		return
	var bob := sin(time_acc * 2.4) * 3.0
	var h := minf(portrait_slot.size.y * 0.94, sz.y * 0.32)
	var target := Vector2(h * 0.88, h)
	# Переводим центр слота в локальные координаты корневого Control: pivot/offset больше не смещают спрайт.
	var p := get_global_transform().affine_inverse() * portrait_slot.get_global_rect().get_center() + Vector2(0.0, bob)
	draw_circle(p + Vector2(0.0, target.y * 0.04), target.x * 0.72, Color(0.98, 0.48, 0.18, 0.16))
	draw_circle(p + Vector2(0.0, target.y * 0.04), target.x * 0.52, Color(1.0, 0.68, 0.28, 0.10))
	SpriteCache.draw_fitted(self, tex, p, target, Color.WHITE, false)
