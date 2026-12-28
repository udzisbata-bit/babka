class_name MainMenuUI
extends Control

## Главное меню «Последняя пятилетка» с живым фоном советских панелек и портретом Бабы Зины.

signal play_pressed
signal kiosk_pressed
signal shop_pressed
signal achievements_pressed

var lbl_stats: Label
var btn_ach: Button
var time_acc: float = 0.0
var embers: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.create_theme()
	_init_embers()
	_build_ui()
	GameState.changed.connect(refresh_stats)
	refresh_stats()

func _init_embers() -> void:
	embers.clear()
	for i in range(28):
		embers.append({
			"x": randf(),
			"y": randf(),
			"spd": randf_range(0.03, 0.09),
			"size": randf_range(2.0, 4.5),
			"phase": randf() * TAU
		})

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var badge := Label.new()
	badge.text = "★  СОВЕТСКОЕ АНИМЕ • ПОСТ-ПАНК ВЫЖИВАНИЕ  ★"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_override("font", SovietTheme.get_font_bold())
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	vb.add_child(badge)

	var title := Label.new()
	title.text = "ПОСЛЕДНЯЯ\nПЯТИЛЕТКА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", SovietTheme.get_font_bold())
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", SovietTheme.COL_CREAM)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Баба Зина против хтонической славянской нечисти"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", SovietTheme.COL_MUTED)
	vb.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 175)
	vb.add_child(spacer)

	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", SovietTheme.make_box(Color(0.12, 0.10, 0.14, 0.88), Color(0.68, 0.18, 0.18, 0.85), 2, 10, 10))
	vb.add_child(stats_panel)

	lbl_stats = Label.new()
	lbl_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_stats.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_stats.add_theme_font_size_override("font_size", 16)
	stats_panel.add_child(lbl_stats)

	var btn_play := Button.new()
	btn_play.text = "В БОЙ — ДВОР ПАНЕЛЕК"
	SovietTheme.style_primary_button(btn_play, 24)
	btn_play.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		play_pressed.emit()
	)
	vb.add_child(btn_play)

	var btn_kiosk := Button.new()
	btn_kiosk.text = "КИОСК — УЛУЧШЕНИЯ БАБКИ"
	SovietTheme.style_gold_button(btn_kiosk, 21)
	btn_kiosk.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		kiosk_pressed.emit()
	)
	vb.add_child(btn_kiosk)

	btn_ach = Button.new()
	SovietTheme.style_secondary_button(btn_ach, 18)
	btn_ach.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		achievements_pressed.emit()
	)
	vb.add_child(btn_ach)

	var btn_shop := Button.new()
	btn_shop.text = "ДОНАТ-ЛАРЁК (ТЕСТ)"
	SovietTheme.style_secondary_button(btn_shop, 18)
	btn_shop.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		shop_pressed.emit()
	)
	vb.add_child(btn_shop)

	var hint := Label.new()
	hint.text = "v0.4.0 • Растущая угроза Хтони • Киоск • Сундуки • Очковшки"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", SovietTheme.COL_MUTED)
	vb.add_child(hint)

func refresh_stats() -> void:
	if lbl_stats == null:
		return
	lbl_stats.text = "Талоны: %d   •   Золотые: %d\nРекорд: %s   •   Макс. хтони: %d" % [
		GameState.talony,
		GameState.gold_talony,
		GameState.format_time(GameState.best_time),
		GameState.best_kills
	]
	if btn_ach != null:
		btn_ach.text = "ДОСКА ПОЧЁТА (%d / %d)" % [GameState.get_unlocked_count(), GameState.ACHIEVEMENTS.size()]

func _process(delta: float) -> void:
	time_acc += delta
	for e in embers:
		e["y"] = float(e["y"]) - float(e["spd"]) * delta
		if float(e["y"]) < -0.05:
			e["y"] = 1.05
			e["x"] = randf()
	queue_redraw()

func _draw() -> void:
	var sz: Vector2 = get_viewport_rect().size
	var cx: float = sz.x * 0.5
	var cy: float = sz.y * 0.42

	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.09, 0.08, 0.12, 1.0), true)
	draw_rect(Rect2(Vector2(0.0, sz.y * 0.32), Vector2(sz.x, sz.y * 0.68)), Color(0.13, 0.10, 0.14, 1.0), true)

	var sun_y: float = cy + 20.0
	draw_circle(Vector2(cx, sun_y), 146.0, Color(0.78, 0.16, 0.15, 0.16))
	draw_circle(Vector2(cx, sun_y), 112.0, Color(0.82, 0.19, 0.16, 0.28))
	draw_circle(Vector2(cx, sun_y), 80.0, Color(0.88, 0.23, 0.18, 0.45))

	var bldgs: Array[Rect2] = [
		Rect2(0.0, sun_y - 86.0, 84.0, 310.0),
		Rect2(72.0, sun_y - 28.0, 60.0, 250.0),
		Rect2(sz.x - 88.0, sun_y - 110.0, 90.0, 335.0),
		Rect2(sz.x - 136.0, sun_y - 40.0, 62.0, 265.0)
	]
	for b in bldgs:
		draw_rect(b, Color(0.11, 0.10, 0.14, 0.95), true)
		var rows: int = int(b.size.y / 26.0)
		var cols: int = int(b.size.x / 20.0)
		for r in range(1, rows):
			for c in range(1, cols):
				if (r * 7 + c * 13 + int(b.position.x)) % 5 == 0:
					var wp: Vector2 = b.position + Vector2(float(c) * 18.0 - 4.0, float(r) * 24.0)
					draw_rect(Rect2(wp, Vector2(9.0, 12.0)), Color(0.92, 0.65, 0.24, 0.48), true)

	var p := Vector2(cx, cy + 30.0)
	var bob: float = sin(time_acc * 2.4) * 3.0
	draw_circle(p, 78.0, Color(0.12, 0.10, 0.14, 0.95))
	draw_arc(p, 78.0, 0.0, TAU, 48, SovietTheme.COL_CRIMSON, 4.0, true)
	draw_arc(p, 84.0, 0.0, TAU, 48, Color(0.90, 0.71, 0.24, 0.45), 1.8, true)

	draw_colored_polygon(PackedVector2Array([
		p + Vector2(-48.0, 68.0),
		p + Vector2(48.0, 68.0),
		p + Vector2(34.0, 24.0 + bob),
		p + Vector2(-34.0, 24.0 + bob)
	]), Color(0.22, 0.28, 0.40, 1.0))

	draw_colored_polygon(PackedVector2Array([
		p + Vector2(0.0, -52.0 + bob),
		p + Vector2(-44.0, 32.0 + bob),
		p + Vector2(0.0, 52.0 + bob),
		p + Vector2(44.0, 32.0 + bob)
	]), Color(0.84, 0.15, 0.15, 1.0))
	draw_circle(p + Vector2(0.0, 36.0 + bob), 9.5, Color(0.92, 0.20, 0.18, 1.0))

	draw_circle(p + Vector2(0.0, -8.0 + bob), 29.0, Color(0.94, 0.86, 0.79, 1.0))
	draw_colored_polygon(PackedVector2Array([
		p + Vector2(-24.0, -19.0 + bob),
		p + Vector2(0.0, -32.0 + bob),
		p + Vector2(24.0, -19.0 + bob),
		p + Vector2(8.0, -23.0 + bob),
		p + Vector2(-8.0, -23.0 + bob)
	]), Color(0.68, 0.70, 0.75, 1.0))

	draw_rect(Rect2(p + Vector2(-26.0, -13.0 + bob), Vector2(22.0, 13.0)), Color(0.96, 0.98, 1.0, 1.0), true)
	draw_rect(Rect2(p + Vector2(4.0, -13.0 + bob), Vector2(22.0, 13.0)), Color(0.96, 0.98, 1.0, 1.0), true)
	draw_rect(Rect2(p + Vector2(-26.0, -13.0 + bob), Vector2(22.0, 13.0)), Color(0.10, 0.08, 0.12, 1.0), false, 2.5)
	draw_rect(Rect2(p + Vector2(4.0, -13.0 + bob), Vector2(22.0, 13.0)), Color(0.10, 0.08, 0.12, 1.0), false, 2.5)
	draw_line(p + Vector2(-4.0, -7.0 + bob), p + Vector2(4.0, -7.0 + bob), Color(0.10, 0.08, 0.12, 1.0), 2.5)
	draw_line(p + Vector2(-20.0, -11.0 + bob), p + Vector2(-11.0, -2.0 + bob), Color(0.86, 0.16, 0.16, 1.0), 2.2)
	draw_line(p + Vector2(9.0, -11.0 + bob), p + Vector2(18.0, -2.0 + bob), Color(0.86, 0.16, 0.16, 1.0), 2.2)

	draw_line(p + Vector2(-24.0, -19.0 + bob), p + Vector2(-6.0, -14.0 + bob), Color(0.14, 0.12, 0.16, 1.0), 3.0)
	draw_line(p + Vector2(24.0, -19.0 + bob), p + Vector2(6.0, -14.0 + bob), Color(0.14, 0.12, 0.16, 1.0), 3.0)
	draw_line(p + Vector2(-9.0, 11.0 + bob), p + Vector2(9.0, 11.0 + bob), Color(0.18, 0.14, 0.16, 1.0), 2.5)

	for e in embers:
		var ep: Vector2 = Vector2(float(e["x"]) * sz.x + sin(time_acc * 2.0 + float(e["phase"])) * 12.0, float(e["y"]) * sz.y)
		draw_circle(ep, float(e["size"]), Color(0.92, 0.34, 0.20, 0.45))
