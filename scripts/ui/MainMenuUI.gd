class_name MainMenuUI
extends Control

## Главное меню: двор на закате, металлические кнопки, бабка со скалкой.
## Всё расставлено в координатах макета 756x1344 и масштабируется под экран.

const DESIGN := Vector2(756, 1344)
const ART := "res://assets/ui/%s.png"

signal play_pressed
signal stages_pressed
signal base_pressed
signal kiosk_pressed
signal shop_pressed
signal achievements_pressed

var stage: Control
var fx_layer: Control
var lbl: Dictionary = {}
var btn_play: Button
var btn_base: Button
var btn_ach: Button
var time_acc: float = 0.0
var embers: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.get_theme()
	for i in range(26):
		embers.append({"x": randf(), "y": randf(), "spd": randf_range(0.03, 0.09), "size": randf_range(2.0, 4.5), "phase": randf() * TAU})
	_build_ui()
	resized.connect(_fit)
	GameState.changed.connect(refresh_stats)
	_fit()
	refresh_stats()

func _fit() -> void:
	var k := minf(size.x / DESIGN.x, size.y / DESIGN.y)
	stage.scale = Vector2(k, k)
	stage.position = (size - DESIGN * k) * 0.5

func _tex(name: String) -> Texture2D:
	return load(ART % name) as Texture2D

func _image(name: String, rect: Rect2) -> void:
	var r := TextureRect.new()
	r.texture = _tex(name)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(r)
	r.position = rect.position
	r.size = rect.size

func _text(rect: Rect2, font_size: int, color: Color, text: String = "") -> Label:
	var l := SovietTheme.make_label(text, font_size, color, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.05))
	l.add_theme_constant_override("outline_size", 6)
	stage.add_child(l)
	l.position = rect.position
	l.size = rect.size
	return l

## Кнопка из картинки: края не растягиваются (side — ширина левого и правого края).
func _button(art: String, rect: Rect2, side: int, font_size: int, action: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	var looks := {"normal": Color.WHITE, "hover": Color(1.08, 1.08, 1.08), "pressed": Color(0.75, 0.72, 0.72)}
	for state in looks:
		var box := StyleBoxTexture.new()
		box.texture = _tex(art)
		box.texture_margin_left = side
		box.texture_margin_right = side
		box.modulate_color = looks[state]
		b.add_theme_stylebox_override(state, box)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.05))
	b.add_theme_constant_override("outline_size", 8)
	b.clip_text = true
	b.pressed.connect(action)
	stage.add_child(b)
	b.position = rect.position
	b.size = rect.size
	return b

func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.texture = SpriteCache.get_bg("menu_yard.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	stage = Control.new()
	stage.size = DESIGN
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)

	# Бабка, круги и искры рисуются под кнопками.
	fx_layer = Control.new()
	fx_layer.size = DESIGN
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.draw.connect(_draw_fx)
	stage.add_child(fx_layer)

	_image("hud", Rect2(37, 35, 682, 118))
	var cream := SovietTheme.COL_CREAM
	var gold := SovietTheme.COL_GOLD
	lbl["day"] = _text(Rect2(66, 52, 158, 42), 26, cream)
	_image("icon_ticket", Rect2(268, 54, 38, 38))
	lbl["talony"] = _text(Rect2(306, 52, 176, 42), 24, gold)
	_image("icon_coin", Rect2(490, 54, 38, 38))
	lbl["coins"] = _text(Rect2(528, 52, 158, 42), 24, gold)
	lbl["info"] = _text(Rect2(60, 108, 468, 36), 17, cream)
	_image("icon_skull", Rect2(534, 111, 30, 30))
	lbl["kills"] = _text(Rect2(564, 108, 140, 36), 17, Color(1.0, 0.5, 0.45))

	_text(Rect2(40, 196, 676, 36), 20, gold, "★ СОВЕТСКОЕ АНИМЕ • ПОСТ-ПАНК ВЫЖИВАНИЕ ★")
	_image("title", Rect2(123, 232, 510, 172))
	_text(Rect2(30, 412, 696, 36), 21, cream, "Баба Зина против хтонической славянской нечисти")

	btn_play = _button("btn_red", Rect2(37, 855, 682, 108), 80, 34, func(): play_pressed.emit())
	btn_base = _button("btn_yellow", Rect2(37, 985, 402, 78), 34, 22, func(): base_pressed.emit())
	_button("btn_yellow", Rect2(457, 985, 262, 78), 34, 22, func(): stages_pressed.emit()).text = "ЭТАПЫ / СЮЖЕТ"
	_button("btn_grey", Rect2(37, 1089, 216, 95), 34, 21, func(): kiosk_pressed.emit()).text = "КИОСК\nУлучшения"
	btn_ach = _button("btn_grey", Rect2(270, 1089, 216, 95), 20, 19, func(): achievements_pressed.emit())
	_button("btn_grey", Rect2(503, 1089, 216, 95), 34, 21, func(): shop_pressed.emit()).text = "ЛАРЁК\n(Тест)"

	_button("player", Rect2(37, 1205, 682, 68), 100, 16, func():
		AudioSynth.cycle_track()
		refresh_stats())
	lbl["music"] = _text(Rect2(140, 1217, 480, 44), 17, cream)
	_text(Rect2(30, 1290, 696, 30), 14, SovietTheme.COL_MUTED, "v0.6 • Цикл дней и Кот Барсик • Коммуналка, квартира, дача")

func refresh_stats() -> void:
	if stage == null:
		return
	var rank := GameState.get_rank_title()
	lbl["day"].text = "ДЕНЬ %d" % GameState.story_day
	lbl["talony"].text = "%d ТАЛ." % GameState.talony
	lbl["coins"].text = "%d ЗОЛОТЫХ" % GameState.gold_talony
	lbl["info"].text = "%s: Ур. %d / %d  •  РЕКОРД: %s" % [rank.to_upper(), GameState.get_base_total_level(), GameState.get_base_max_level(), GameState.format_time(GameState.best_time)]
	lbl["kills"].text = "ХТОНЬ: %d" % GameState.best_kills
	lbl["music"].text = "♪ МУЗЫКА: %s" % AudioSynth.get_track_label().to_upper()
	btn_play.text = "В БОЙ — ДЕНЬ %d (ДВОР)" % GameState.story_day
	btn_base.text = "БАЗА: %s ★" % rank.to_upper()
	btn_ach.text = "ДОСКА ПОЧЁТА\n%d / %d" % [GameState.get_unlocked_count(), GameData.ACHIEVEMENTS.size()]

func _process(delta: float) -> void:
	time_acc += delta
	for e in embers:
		e["y"] = float(e["y"]) - float(e["spd"]) * delta
		if float(e["y"]) < -0.05:
			e["y"] = 1.05
			e["x"] = randf()
	fx_layer.queue_redraw()

func _draw_fx() -> void:
	var center := Vector2(378, 660)
	for r in [120.0, 148.0, 176.0]:
		fx_layer.draw_arc(center, r + sin(time_acc * 1.6) * 3.0, 0.0, TAU, 72, Color(1.0, 0.82, 0.5, 0.16), 3.0, true)
	var tex := SpriteCache.get_tex("babka_attack_5.png")  # кадр со скалкой в руках
	if tex != null:
		SpriteCache.draw_fitted(fx_layer, tex, center + Vector2(0, sin(time_acc * 2.4) * 4.0), Vector2(360, 360), Color.WHITE, false)
	for e in embers:
		var p := Vector2(float(e["x"]) * DESIGN.x + sin(time_acc * 2.0 + float(e["phase"])) * 12.0, float(e["y"]) * DESIGN.y)
		fx_layer.draw_circle(p, float(e["size"]), Color(0.95, 0.45, 0.20, 0.38))
