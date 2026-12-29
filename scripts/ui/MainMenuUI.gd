class_name MainMenuUI
extends Control

## Главное меню по HTML-макету: агитплакат, крупная Баба Зина и компактная панель управления.
## Игровые переходы и сигналы сохранены — меняется только композиция экрана.

const BG_PATH := "courtyard.jpg"
const BABKA_PORTRAIT := "babka_walk_4.png"

signal play_pressed
signal stages_pressed
signal base_pressed
signal kiosk_pressed
signal shop_pressed
signal achievements_pressed

var lbl_stats: Label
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
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var vb := SovietTheme.make_vbox(7)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vb)

	# 1. Верхний HUD: день и ресурсы, затем ранг базы и рекорд.
	var hud := SovietTheme.make_card(Color(0.78, 0.18, 0.15, 0.96), Color(0.10, 0.09, 0.12, 0.91), 2, 8, 7)
	var hud_box := SovietTheme.make_vbox(3)
	hud.add_child(hud_box)
	lbl_stats = SovietTheme.make_label("", 13, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	hud_box.add_child(lbl_stats)
	vb.add_child(hud)

	# 2. Логотип и слоган — как в HTML, без привязки к конкретному рангу жилья.
	vb.add_child(SovietTheme.make_label("★  СОВЕТСКОЕ АНИМЕ • ПОСТ-ПАНК ВЫЖИВАНИЕ  ★", 11, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_CENTER, true))
	vb.add_child(SovietTheme.make_label("ПОСЛЕДНЯЯ\nПЯТИЛЕТКА", 34, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_CENTER, true))
	vb.add_child(SovietTheme.make_label("Баба Зина против хтонической славянской нечисти", 13, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))

	# 3. Центральная сцена. Портрет берём из реального игрового арта.
	portrait_slot = Control.new()
	portrait_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	portrait_slot.custom_minimum_size = Vector2(0, 205)
	vb.add_child(portrait_slot)

	# 4. Главная CTA-кнопка.
	btn_play = SovietTheme.make_button("В БОЙ", "primary", func(): play_pressed.emit(), 22)
	btn_play.custom_minimum_size.y = 58
	vb.add_child(btn_play)

	# 5. Две широкие вторичные кнопки в один ряд.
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

	# 6. Нижний док: три компактные кнопки, как в HTML-макете.
	var dock := SovietTheme.make_hbox(7)
	dock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(dock)

	var kiosk_btn := SovietTheme.make_button("КИОСК\nУлучшения", "secondary", func(): kiosk_pressed.emit(), 13)
	kiosk_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kiosk_btn.custom_minimum_size.y = 58
	dock.add_child(kiosk_btn)

	btn_ach = SovietTheme.make_button("ДОСКА\nПОЧЁТА", "secondary", func(): achievements_pressed.emit(), 13)
	btn_ach.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_ach.custom_minimum_size.y = 58
	dock.add_child(btn_ach)

	var shop_btn := SovietTheme.make_button("ЛАРЁК\nТест", "secondary", func(): shop_pressed.emit(), 13)
	shop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_btn.custom_minimum_size.y = 58
	dock.add_child(shop_btn)

	# 7. Узкий музыкальный плеер и служебная строка.
	btn_music = SovietTheme.make_button("", "secondary", func():
		AudioSynth.cycle_track()
		refresh_stats()
	, 12)
	btn_music.custom_minimum_size.y = 38
	vb.add_child(btn_music)

	vb.add_child(SovietTheme.make_label("v0.6 • Цикл дней и Кот Барсик • Квартира и Дача • Комикс-катсцены", 9, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))

func refresh_stats() -> void:
	if lbl_stats == null:
		return
	lbl_stats.text = "ДЕНЬ %d     ■ %d тал.     ◆ %d золотых\n%s: Ур. %d / %d     •     Рекорд: %s" % [
		GameState.story_day,
		GameState.talony,
		GameState.gold_talony,
		GameState.get_rank_title(),
		GameState.get_base_total_level(),
		GameState.get_base_max_level(),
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
	if btn_ach != null:
		btn_ach.text = "ДОСКА\nПОЧЁТА %d/%d" % [GameState.get_unlocked_count(), GameData.ACHIEVEMENTS.size()]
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
	# Лёгкое плёночное зерно и летящий пепел из HTML-концепта.
	for e in embers:
		var ep := Vector2(float(e["x"]) * sz.x + sin(time_acc * 1.8 + float(e["phase"])) * 10.0, float(e["y"]) * sz.y)
		draw_circle(ep, float(e["size"]), Color(0.95, 0.48, 0.22, 0.34))

func _draw_portrait(sz: Vector2) -> void:
	var tex := SpriteCache.get_tex(BABKA_PORTRAIT)
	if tex == null or portrait_slot == null or portrait_slot.size.y <= 1.0:
		return
	var bob := sin(time_acc * 2.4) * 3.0
	var h := minf(portrait_slot.size.y * 0.96, sz.y * 0.34)
	var target := Vector2(h * 0.88, h)
	var p := Vector2(portrait_slot.global_position.x + portrait_slot.size.x * 0.5, portrait_slot.global_position.y + portrait_slot.size.y * 0.5 + bob)
	# Закатный ореол за персонажем, как в макете.
	draw_circle(p + Vector2(0.0, target.y * 0.04), target.x * 0.72, Color(0.98, 0.48, 0.18, 0.16))
	draw_circle(p + Vector2(0.0, target.y * 0.04), target.x * 0.52, Color(1.0, 0.68, 0.28, 0.10))
	SpriteCache.draw_fitted(self, tex, p, target, Color.WHITE, false)
