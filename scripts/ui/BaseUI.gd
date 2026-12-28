class_name BaseUI
extends Control

## Мета-база Бабки Зины в стиле Clash of Clans: «Квартира» и «Дача».
## Игрок тратит талоны из боёв и сундуков на постройку и улучшение комнат/зданий,
## получая постоянные бонусы к силе, добыче, сундукам и выживаемости.

class BaseDiorama extends Control:
	var location_id: String = "apartment"
	var anim_t: float = 0.0

	func _process(delta: float) -> void:
		if not visible:
			return
		anim_t += delta
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if r.size.x < 10.0 or r.size.y < 10.0:
			return
		if location_id == "apartment":
			_draw_apartment(r)
		else:
			_draw_dacha(r)
		draw_rect(r, SovietTheme.COL_GOLD, false, 2.0)

	func _draw_apartment(r: Rect2) -> void:
		draw_rect(r, Color(0.11, 0.08, 0.17, 1.0), true)
		draw_rect(Rect2(Vector2(0, r.size.y * 0.56), Vector2(r.size.x, r.size.y * 0.44)), Color(0.30, 0.14, 0.16, 0.85), true)
		# Панелька
		var bld := Rect2(Vector2(22.0, 14.0), Vector2(186.0, r.size.y - 18.0))
		draw_rect(bld, Color(0.24, 0.22, 0.27, 1.0), true)
		draw_rect(bld, Color(0.62, 0.54, 0.48, 0.75), false, 2.0)
		var ids := ["kitchen", "stash", "cat_corner", "tv_set"]
		for i in range(4):
			var lv := GameState.get_base_level(ids[i])
			var lit := lv > 0
			var col := Color(1.0, 0.84, 0.36, 0.95) if lit else Color(0.09, 0.08, 0.13, 0.95)
			var wx := bld.position.x + 16.0 + float(i % 2) * 86.0
			var wy := bld.position.y + 10.0 + float(i / 2) * 44.0
			draw_rect(Rect2(Vector2(wx, wy), Vector2(66.0, 32.0)), col, true)
			draw_rect(Rect2(Vector2(wx, wy), Vector2(66.0, 32.0)), Color(0.08, 0.06, 0.10, 0.95), false, 2.0)
			if lit:
				draw_string(SovietTheme.get_font_bold(), Vector2(wx, wy + 20.0), "УР.%d" % lv, HORIZONTAL_ALIGNMENT_CENTER, 66.0, 12, Color(0.12, 0.08, 0.06, 1.0))
		# Луна, звёзды и подпись справа
		draw_circle(Vector2(r.size.x - 42.0, 28.0), 14.0, Color(0.98, 0.88, 0.56, 0.92))
		for st in [Vector2(255, 22), Vector2(295, 36), Vector2(340, 20), Vector2(385, 44)]:
			if st.x < r.size.x - 10.0:
				draw_circle(st, 2.0 + sin(anim_t * 3.0 + st.x) * 0.5, Color(0.98, 0.94, 0.82, 0.75))
		draw_string(SovietTheme.get_font_bold(), Vector2(222.0, r.size.y - 16.0), "ПАНЕЛЬКА БАБКИ ЗИНЫ", HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 230.0, 13, SovietTheme.COL_CREAM)

	func _draw_dacha(r: Rect2) -> void:
		draw_rect(r, Color(0.15, 0.22, 0.30, 1.0), true)
		draw_rect(Rect2(Vector2(0, r.size.y * 0.56), Vector2(r.size.x, r.size.y * 0.44)), Color(0.14, 0.26, 0.14, 1.0), true)
		draw_circle(Vector2(r.size.x - 36.0, 24.0), 12.0, Color(1.0, 0.78, 0.32, 0.85))
		var items := ["garden", "shed", "banya", "cellar"]
		var labels := ["ОГОРОД", "САРАЙ", "БАНЯ", "ПОГРЕБ"]
		var slot_w := (r.size.x - 40.0) / 4.0
		for i in range(4):
			var lv := GameState.get_base_level(items[i])
			var built := lv > 0
			var bx := 10.0 + float(i) * (slot_w + 6.0)
			var by := 30.0
			var col := Color(0.54, 0.36, 0.20, 0.96) if built else Color(0.16, 0.16, 0.20, 0.75)
			draw_rect(Rect2(Vector2(bx, by), Vector2(slot_w, 64.0)), col, built)
			draw_rect(Rect2(Vector2(bx, by), Vector2(slot_w, 64.0)), SovietTheme.COL_GOLD if built else Color(0.42, 0.40, 0.46, 0.55), false, 2.0)
			draw_string(SovietTheme.get_font_bold(), Vector2(bx, by + 28.0), labels[i], HORIZONTAL_ALIGNMENT_CENTER, slot_w, 12, SovietTheme.COL_CREAM if built else SovietTheme.COL_MUTED)
			draw_string(SovietTheme.get_font_bold(), Vector2(bx, by + 48.0), ("УР.%d" % lv) if built else "ПУСТО", HORIZONTAL_ALIGNMENT_CENTER, slot_w, 11, SovietTheme.COL_GOLD if built else SovietTheme.COL_MUTED)

signal closed
signal play_pressed

var active_location: String = "apartment"
var diorama: BaseDiorama
var lbl_currency: Label
var lbl_summary: Label
var tab_apartment: Button
var tab_dacha: Button
var list_box: VBoxContainer

func _ready() -> void:
	var vb := SovietTheme.setup_modal(self, "★ КВАРТИРА И ДАЧА ★", 492, SovietTheme.COL_GOLD, 0.88, SovietTheme.COL_GOLD, 22, 8)

	lbl_currency = SovietTheme.make_label("", 14, SovietTheme.COL_GOLD, true)
	vb.add_child(lbl_currency)

	diorama = BaseDiorama.new()
	diorama.custom_minimum_size = Vector2(0, 108)
	vb.add_child(diorama)

	var tabs := SovietTheme.make_hbox(8)
	tab_apartment = SovietTheme.make_button("КВАРТИРА", "gold", func(): _switch_location("apartment"), 16)
	tab_dacha = SovietTheme.make_button("ДАЧА (6 СОТОК)", "secondary", func(): _switch_location("dacha"), 16)
	tab_apartment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_dacha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(tab_apartment)
	tabs.add_child(tab_dacha)
	vb.add_child(tabs)

	var bonus_card := SovietTheme.make_card(SovietTheme.COL_CRIMSON, Color(0.12, 0.10, 0.16, 0.94), 2, 8, 8)
	lbl_summary = SovietTheme.make_label("", 13, SovietTheme.COL_CREAM, false, HORIZONTAL_ALIGNMENT_CENTER, true)
	bonus_card.add_child(lbl_summary)
	vb.add_child(bonus_card)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 320)
	vb.add_child(scroll)

	list_box = SovietTheme.make_vbox(8)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list_box)

	var bottom_row := SovietTheme.make_hbox(8)
	var btn_back := SovietTheme.make_button("В МЕНЮ", "secondary", func(): closed.emit(), 18)
	var btn_go := SovietTheme.make_button("В БОЙ →", "primary", func(): play_pressed.emit(), 18)
	btn_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_child(btn_back)
	bottom_row.add_child(btn_go)
	vb.add_child(bottom_row)

	GameState.changed.connect(refresh)
	refresh()

func _switch_location(loc_id: String) -> void:
	active_location = loc_id
	if diorama != null:
		diorama.location_id = loc_id
		diorama.queue_redraw()
	refresh()

func refresh() -> void:
	if list_box == null:
		return
	lbl_currency.text = "Талоны: %d  •  Золотые: %d  •  База: Ур. %d / %d" % [
		GameState.talony, GameState.gold_talony, GameState.get_base_total_level(), BaseData.get_max_total_levels()
	]
	var b := GameState.get_base_bonuses()
	lbl_summary.text = "Бонусы базы: +%d HP • +%d%% урон • +%d%% скорость • +%.1f броня\n+%d%% талоны • +%d сундуков после забега • +%d%% лечение" % [
		int(b["max_hp"]),
		int(round(float(b["dmg_pct"]) * 100.0)),
		int(round(float(b["speed_pct"]) * 100.0)),
		float(b["armor"]),
		int(round(float(b["talony_pct"]) * 100.0)),
		int(b["bonus_chests"]),
		int(round(float(b["heal_pct"]) * 100.0))
	]

	tab_apartment.text = "★ КВАРТИРА" if active_location == "apartment" else "КВАРТИРА"
	tab_dacha.text = "★ ДАЧА" if active_location == "dacha" else "ДАЧА (6 СОТОК)"

	SovietTheme.clear_children(list_box)
	for item in BaseData.get_buildings_for(active_location):
		list_box.add_child(_make_building_card(item))

func _make_building_card(item: Dictionary) -> Control:
	var bid := String(item["id"])
	var lv := GameState.get_base_level(bid)
	var max_lv := BaseData.MAX_LEVEL
	var cost := GameState.get_base_upgrade_cost(bid, lv)
	var is_max := cost < 0
	var accent := SovietTheme.COL_GOLD if lv > 0 else Color(0.45, 0.42, 0.50, 0.85)

	var card := SovietTheme.make_card(accent, Color(0.15, 0.13, 0.19, 0.96), 2, 10, 12)
	var cv := SovietTheme.make_vbox(6)
	card.add_child(cv)

	var top := SovietTheme.make_hbox(8)
	var title := SovietTheme.make_label(String(item["title"]), 17, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_LEFT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lvl_txt := "★ МАКС." if is_max else ("УР. %d / %d" % [lv, max_lv] if lv > 0 else "НЕ ПОСТРОЕНО")
	top.add_child(title)
	top.add_child(SovietTheme.make_label(lvl_txt, 12, SovietTheme.COL_GOLD if lv > 0 else SovietTheme.COL_MUTED, true, HORIZONTAL_ALIGNMENT_RIGHT))
	cv.add_child(top)

	cv.add_child(SovietTheme.make_label(String(item["desc"]), 12, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, true))
	cv.add_child(SovietTheme.make_label("Бонус: " + String(item["effect"]), 13, SovietTheme.COL_TOXIC, true, HORIZONTAL_ALIGNMENT_LEFT, true))

	var pips := SovietTheme.make_hbox(4)
	for i in range(max_lv):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(0, 7)
		pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip.color = SovietTheme.COL_GOLD if i < lv else Color(0.24, 0.22, 0.28, 0.9)
		pips.add_child(pip)
	cv.add_child(pips)

	if is_max:
		var btn_max := SovietTheme.make_button("★ ПОЛНОСТЬЮ УЛУЧШЕНО ★", "secondary", Callable(), 15)
		btn_max.disabled = true
		cv.add_child(btn_max)
	else:
		var can_buy := GameState.talony >= cost
		var action := "ПОСТРОИТЬ" if lv == 0 else ("УЛУЧШИТЬ ДО УР. %d" % (lv + 1))
		var btn := SovietTheme.make_button("%s • %d ТАЛ." % [action, cost], "gold" if can_buy else "secondary", func():
			if GameState.upgrade_base(bid):
				AudioSynth.play_sfx("levelup", 0.03, 0.0)
		, 16)
		btn.disabled = not can_buy
		cv.add_child(btn)
	return card
