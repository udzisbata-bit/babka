class_name KioskShopUI
extends Control

## «Киоск Союзпечать» — полноценный магазин постоянной прокачки Бабы Зины за талоны.

signal closed
signal play_from_shop

var lbl_balance: Label
var lbl_feedback: Label
var list_box: VBoxContainer
var btn_reset: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.create_theme()
	_build_ui()
	GameState.changed.connect(refresh)
	refresh()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.04, 0.07, 0.90)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(490, 0)
	panel.add_theme_stylebox_override("panel", SovietTheme.make_box(Color(0.13, 0.11, 0.15, 0.98), SovietTheme.COL_CRIMSON, 3, 12, 16))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "★ КИОСК «СОЮЗПЕЧАТЬ» ★"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", SovietTheme.get_font_bold())
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	vb.add_child(title)

	lbl_balance = Label.new()
	lbl_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_balance.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_balance.add_theme_font_size_override("font_size", 18)
	lbl_balance.add_theme_color_override("font_color", SovietTheme.COL_CREAM)
	vb.add_child(lbl_balance)

	lbl_feedback = Label.new()
	lbl_feedback.text = "Постоянные улучшения действуют во всех следующих забегах!"
	lbl_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_feedback.add_theme_font_size_override("font_size", 13)
	lbl_feedback.add_theme_color_override("font_color", SovietTheme.COL_MUTED)
	vb.add_child(lbl_feedback)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 520)
	vb.add_child(scroll)

	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 10)
	scroll.add_child(list_box)

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	vb.add_child(bottom_row)

	btn_reset = Button.new()
	btn_reset.text = "СБРОС"
	btn_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SovietTheme.style_secondary_button(btn_reset, 18)
	btn_reset.pressed.connect(_on_reset_pressed)
	bottom_row.add_child(btn_reset)

	var btn_back := Button.new()
	btn_back.text = "НАЗАД"
	btn_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SovietTheme.style_secondary_button(btn_back, 18)
	btn_back.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		closed.emit()
	)
	bottom_row.add_child(btn_back)

	var btn_go := Button.new()
	btn_go.text = "В БОЙ С УЛУЧШЕНИЯМИ!"
	SovietTheme.style_primary_button(btn_go, 21)
	btn_go.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		play_from_shop.emit()
	)
	vb.add_child(btn_go)

func _on_reset_pressed() -> void:
	var refunded: int = GameState.reset_meta_upgrades()
	if refunded > 0:
		AudioSynth.play_sfx("talon", 0.04, 0.0)
		lbl_feedback.text = "Улучшения сброшены! Возвращено %d талонов." % refunded
		refresh()

func _on_buy(item: Dictionary) -> void:
	var key: String = String(item["key"])
	var max_lv: int = int(item["max_level"])
	var cost: int = ShopConfig.get_next_cost(item)
	if GameState.buy_meta_upgrade(key, cost, max_lv):
		AudioSynth.play_sfx("talon", 0.03, 0.0)
		lbl_feedback.text = "Куплено: %s (Ур. %d)!" % [String(item["title"]), GameState.get_meta_level(key)]
		refresh()

func refresh() -> void:
	if list_box == null:
		return
	lbl_balance.text = "ТАЛОНЫ: %d   •   Золотые: %d" % [GameState.talony, GameState.gold_talony]
	btn_reset.disabled = ShopConfig.get_total_spent() <= 0

	for ch in list_box.get_children():
		ch.queue_free()

	for item in ShopConfig.UPGRADES:
		var key: String = String(item["key"])
		var lv: int = GameState.get_meta_level(key)
		var max_lv: int = int(item["max_level"])
		var cost: int = ShopConfig.get_next_cost(item)
		var accent: Color = item["color"]

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SovietTheme.make_box(Color(0.17, 0.15, 0.20, 0.96), accent if lv < max_lv else SovietTheme.COL_TOXIC, 2, 10, 12))
		list_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		row.add_child(info_vb)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 8)
		info_vb.add_child(top_line)

		var tag_lbl := Label.new()
		tag_lbl.text = "[%s]" % String(item["tag"])
		tag_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
		tag_lbl.add_theme_font_size_override("font_size", 12)
		tag_lbl.add_theme_color_override("font_color", accent)
		top_line.add_child(tag_lbl)

		var pips := ""
		for i in range(max_lv):
			pips += "■" if i < lv else "□"
		var pips_lbl := Label.new()
		pips_lbl.text = pips
		pips_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
		pips_lbl.add_theme_font_size_override("font_size", 14)
		pips_lbl.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
		top_line.add_child(pips_lbl)

		var name_lbl := Label.new()
		name_lbl.text = "%s (%d/%d)" % [String(item["title"]), lv, max_lv]
		name_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.add_theme_color_override("font_color", SovietTheme.COL_CREAM)
		info_vb.add_child(name_lbl)

		var bonus_lbl := Label.new()
		bonus_lbl.text = "%s за уровень  •  Сейчас: %s" % [String(item["effect_short"]), _current_bonus_text(key, lv)]
		bonus_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bonus_lbl.add_theme_font_size_override("font_size", 13)
		bonus_lbl.add_theme_color_override("font_color", SovietTheme.COL_MUTED)
		info_vb.add_child(bonus_lbl)

		var btn_buy := Button.new()
		btn_buy.custom_minimum_size = Vector2(118, 56)
		if lv >= max_lv:
			btn_buy.text = "МАКС."
			btn_buy.disabled = true
			SovietTheme.style_secondary_button(btn_buy, 17)
		else:
			var can_afford: bool = GameState.talony >= cost
			btn_buy.text = "%d\nТАЛ." % cost
			btn_buy.disabled = not can_afford
			if can_afford:
				SovietTheme.style_gold_button(btn_buy, 17)
			else:
				SovietTheme.style_secondary_button(btn_buy, 17)
			var captured_item: Dictionary = item
			btn_buy.pressed.connect(func(): _on_buy(captured_item))
		row.add_child(btn_buy)

func _current_bonus_text(key: String, lv: int) -> String:
	match key:
		"hp":
			return "+%d%% HP" % (lv * 15)
		"dmg":
			return "+%d%% урона" % (lv * 10)
		"spd":
			return "+%d%% скорости" % (lv * 6)
		"armor":
			return "-%.1f урона" % (float(lv) * 1.5)
		"greed":
			return "+%d%% талонов" % (lv * 12)
		"revive":
			return "+%d воскрем." % lv
	return "%d" % lv
