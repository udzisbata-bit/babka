class_name MainMenuUI
extends Control

## Главное меню «Последняя пятилетка»: закатный двор + Баба Зина крупным планом.

const BG_PATH := "courtyard.jpg"
const BABKA_PORTRAIT := "babka_walk_3.png"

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
		embers.append({"x": randf(), "y": randf(), "spd": randf_range(0.03, 0.09), "size": randf_range(2.0, 4.5), "phase": randf() * TAU})
	_build_ui()
	GameState.changed.connect(refresh_stats)
	refresh_stats()

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var vb := SovietTheme.make_vbox(8)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vb)

	vb.add_child(SovietTheme.make_label("★  СОВЕТСКОЕ АНИМЕ • ПОСТ-ПАНК ВЫЖИВАНИЕ  ★", 12, SovietTheme.COL_GOLD, true))
	vb.add_child(SovietTheme.make_label("ПОСЛЕДНЯЯ\nПЯТИЛЕТКА", 38, SovietTheme.COL_CREAM, true))
	vb.add_child(SovietTheme.make_label("Баба Зина против хтонической славянской нечисти", 14, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))

	portrait_slot = Control.new()
	portrait_slot.custom_minimum_size = Vector2(0, 114)
	vb.add_child(portrait_slot)

	var stats_panel := SovietTheme.make_card(Color(0.68, 0.18, 0.18, 0.85), Color(0.12, 0.10, 0.14, 0.88), 2, 10, 8)
	lbl_stats = SovietTheme.make_label("", 14, SovietTheme.COL_CREAM, true)
	stats_panel.add_child(lbl_stats)
	vb.add_child(stats_panel)

	btn_play = SovietTheme.make_button("В БОЙ — ДВОР ПАНЕЛЕК", "primary", func(): play_pressed.emit(), 22)
	vb.add_child(btn_play)
	btn_base = SovietTheme.make_button("БАЗА", "gold", func(): base_pressed.emit(), 18)
	vb.add_child(btn_base)
	vb.add_child(SovietTheme.make_button("ЭТАПЫ И СЮЖЕТ (АРЕНА / ТРАССА)", "gold", func(): stages_pressed.emit(), 17))
	vb.add_child(SovietTheme.make_button("КИОСК — УЛУЧШЕНИЯ БАБКИ", "secondary", func(): kiosk_pressed.emit(), 17))

	btn_ach = SovietTheme.make_button("", "secondary", func(): achievements_pressed.emit(), 16)
	vb.add_child(btn_ach)
	vb.add_child(SovietTheme.make_button("ДОНАТ-ЛАРЁК (ТЕСТ)", "secondary", func(): shop_pressed.emit(), 15))
	btn_music = SovietTheme.make_button("", "secondary", func():
		AudioSynth.cycle_track()
		refresh_stats()
	, 14)
	vb.add_child(btn_music)

	vb.add_child(SovietTheme.make_label("v0.6 • Цикл дней и Кот Барсик • Квартира и Дача • Комикс-катсцены", 11, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))

func refresh_stats() -> void:
	if lbl_stats == null:
		return
	lbl_stats.text = "ДЕНЬ %d  •  Талоны: %d  •  Золотые: %d\n%s: Ур. %d / %d  •  Рекорд: %s  •  Хтонь: %d" % [
		GameState.story_day, GameState.talony, GameState.gold_talony, GameState.get_rank_title(), GameState.get_base_total_level(), GameState.get_base_max_level(), GameState.format_time(GameState.best_time), GameState.best_kills
	]
	if btn_play != null:
		btn_play.text = "В БОЙ — ДЕНЬ %d (ДВОР)" % GameState.story_day if GameState.story_day > 1 else "В БОЙ — ДВОР ПАНЕЛЕК"
	if btn_base != null:
		var nxt := GameState.get_next_rank()
		if nxt.is_empty():
			btn_base.text = "БАЗА: %s ★" % GameState.get_rank_title()
		else:
			btn_base.text = "БАЗА: %s → «%s» за %d ТАЛ." % [GameState.get_rank_title(), String(nxt.get("title", "")), int(nxt.get("cost", 0))]
	if btn_ach != null:
		btn_ach.text = "ДОСКА ПОЧЁТА (%d / %d)" % [GameState.get_unlocked_count(), GameData.ACHIEVEMENTS.size()]
	if btn_music != null:
		btn_music.text = "♪ МУЗЫКА: %s" % AudioSynth.get_track_label().to_upper()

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
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.03, 0.07, 0.44), true)
		_draw_portrait(sz)
	else:
		draw_rect(Rect2(Vector2.ZERO, sz), SovietTheme.COL_BG_DARK, true)
	for e in embers:
		var ep := Vector2(float(e["x"]) * sz.x + sin(time_acc * 2.0 + float(e["phase"])) * 12.0, float(e["y"]) * sz.y)
		draw_circle(ep, float(e["size"]), Color(0.95, 0.45, 0.20, 0.38))

func _draw_portrait(sz: Vector2) -> void:
	var tex := SpriteCache.get_tex(BABKA_PORTRAIT)
	if tex == null or portrait_slot == null or portrait_slot.size.y <= 1.0:
		return
	var bob := sin(time_acc * 2.4) * 4.0
	var h := minf(portrait_slot.size.y * 0.98, sz.y * 0.22)
	var target := Vector2(h * 380.0 / 460.0, h)
	var p := Vector2(portrait_slot.global_position.x + portrait_slot.size.x * 0.5, portrait_slot.global_position.y + portrait_slot.size.y * 0.5 + bob)
	draw_circle(p + Vector2(0.0, target.y * 0.10), target.x * 0.62, Color(0.98, 0.72, 0.30, 0.14))
	SpriteCache.draw_fitted(self, tex, p, target, Color.WHITE, false)
