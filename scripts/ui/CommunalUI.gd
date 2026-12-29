class_name CommunalUI
extends Control

## Коммуналка: кухня и кладовка (доход, стройка по времени) и отдельное окно выбора персонажа.
## Новый персонаж = одна запись в HEROES.

signal closed
signal play_pressed
signal other_pressed

const HEROES := [
	{"id": "zina", "name": "Бабка Зина", "info": "Скалка", "portrait": "babka_walk_4.png", "open": true},
	{"id": "kazak", "name": "Дед-казак", "info": "Скоро", "portrait": "", "open": false}
]

var lbl_money: Label
var rows: Dictionary = {}
var hero_pic: TextureRect
var picker: Control
var picker_row: HBoxContainer
var _t: float = 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.get_theme()
	var bg := _picture(SpriteCache.get_bg("kitchen.jpg"), Vector2.ZERO)
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.45, 0.42, 0.45)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var vb := SovietTheme.make_vbox(10)
	margin.add_child(vb)
	vb.add_child(SovietTheme.make_label("КОММУНАЛКА", 24, SovietTheme.COL_GOLD, true))
	lbl_money = SovietTheme.make_label("", 16, SovietTheme.COL_CREAM, true)
	vb.add_child(lbl_money)

	var room := SovietTheme.make_hbox(10)
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(room)
	for id in BaseData.ENDLESS.keys():
		room.add_child(_make_building(String(id)))

	hero_pic = _picture(null, Vector2(0, 150))
	vb.add_child(hero_pic)
	vb.add_child(_button("ВЫБОР ПЕРСОНАЖА", "gold", func(): picker.visible = true))
	vb.add_child(_button("КВАРТИРА И ДАЧА", "secondary", func(): other_pressed.emit()))
	var bottom := SovietTheme.make_hbox(8)
	bottom.add_child(_button("В МЕНЮ", "secondary", func(): closed.emit()))
	bottom.add_child(_button("В БОЙ →", "primary", func(): play_pressed.emit()))
	vb.add_child(bottom)
	_build_picker()
	refresh()

func _button(text: String, style: String, action: Callable) -> Button:
	var b := SovietTheme.make_button(text, style, action, 16)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

func _picture(tex: Texture2D, min_size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.custom_minimum_size = min_size
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _make_building(id: String) -> Control:
	var card := SovietTheme.make_card(SovietTheme.COL_GOLD, Color(0.12, 0.10, 0.16, 0.92), 2, 10, 8)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cv := SovietTheme.make_vbox(6)
	card.add_child(cv)
	cv.add_child(SovietTheme.make_label(String(BaseData.get_building(id)["title"]), 14, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_CENTER, true))
	var pic := _picture(SpriteCache.get_tex("base/%s.png" % id), Vector2(0, 110))
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(pic)
	var info := SovietTheme.make_label("", 12, SovietTheme.COL_CREAM, false, HORIZONTAL_ALIGNMENT_CENTER, true)
	cv.add_child(info)
	var collect := _button("", "gold", func():
		if GameState.collect_income(id) > 0:
			AudioSynth.play_sfx("levelup", 0.03, 0.0)
		refresh())
	var build := _button("", "primary", func():
		GameState.start_build(id)
		refresh())
	cv.add_child(collect)
	cv.add_child(build)
	rows[id] = {"info": info, "collect": collect, "build": build}
	return card

func _build_picker() -> void:
	picker = Control.new()
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.visible = false
	add_child(picker)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.06, 0.94)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.add_child(dim)
	var vb := SovietTheme.make_vbox(14)
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	picker.add_child(vb)
	vb.add_child(SovietTheme.make_label("ВЫБОР ПЕРСОНАЖА", 22, SovietTheme.COL_GOLD, true))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 330)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	picker_row = SovietTheme.make_hbox(12)
	scroll.add_child(picker_row)
	vb.add_child(_button("ЗАКРЫТЬ", "secondary", func(): picker.visible = false))

func _fill_picker() -> void:
	SovietTheme.clear_children(picker_row)
	for h in HEROES:
		var chosen: bool = h["id"] == GameState.selected_hero
		var card := SovietTheme.make_card(SovietTheme.COL_GOLD if chosen else Color(0.4, 0.38, 0.45), Color(0.13, 0.11, 0.17), 4 if chosen else 2, 10, 8)
		card.custom_minimum_size = Vector2(220, 0)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		var cv := SovietTheme.make_vbox(8)
		card.add_child(cv)
		var open: bool = h["open"]
		# Закрытый персонаж — тёмный силуэт (пока вместо арта деда берётся силуэт бабки).
		var pic := _picture(SpriteCache.get_tex(h["portrait"] if open else "babka_walk_4.png"), Vector2(0, 200))
		if not open:
			pic.modulate = Color(0, 0, 0, 0.85)
		cv.add_child(pic)
		cv.add_child(SovietTheme.make_label(h["name"], 17, SovietTheme.COL_CREAM, true))
		cv.add_child(SovietTheme.make_label(h["info"], 13, SovietTheme.COL_MUTED))
		var id: String = h["id"]
		var b := _button("ВЫБРАН" if chosen else ("ВЫБРАТЬ" if open else "ЗАКРЫТ"), "gold" if open else "secondary", func():
			GameState.selected_hero = id
			GameState.save_game()
			refresh())
		b.disabled = not open
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		cv.add_child(b)
		picker_row.add_child(card)

func refresh() -> void:
	if lbl_money == null:
		return
	GameState.tick_base()
	for h in HEROES:
		if h["id"] == GameState.selected_hero:
			hero_pic.texture = SpriteCache.get_tex(h["portrait"])
	_fill_picker()
	_update_rows()

func _update_rows() -> void:
	lbl_money.text = "Талоны: %d" % GameState.talony
	for id in rows.keys():
		var lv := GameState.get_base_level(id)
		var cfg: Dictionary = BaseData.ENDLESS[id]
		var r: Dictionary = rows[id]
		var perk := "Награда 5-го уровня получена" if lv >= BaseData.PERK_LEVEL else String(cfg["perk"])
		r["info"].text = "Уровень %d  •  %d тал./час\n%s" % [lv, int(cfg["income"]) * lv, perk]
		var pending := GameState.get_pending_income(id)
		r["collect"].text = "ЗАБРАТЬ %d" % pending
		r["collect"].disabled = pending <= 0
		var left := GameState.get_build_left(id)
		var cost := GameState.get_base_upgrade_cost(id)
		if left > 0:
			r["build"].text = "СТРОИТСЯ %d:%02d:%02d" % [left / 3600, (left / 60) % 60, left % 60]
			r["build"].disabled = true
		else:
			r["build"].text = "УЛУЧШИТЬ • %d" % cost
			r["build"].disabled = GameState.talony < cost

func _process(delta: float) -> void:
	_t += delta
	if visible and _t >= 0.5:
		_t = 0.0
		GameState.tick_base()
		_update_rows()
