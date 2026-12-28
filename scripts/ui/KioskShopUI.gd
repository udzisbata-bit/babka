class_name KioskShopUI
extends Control

## «Киоск Союзпечать» — магазин постоянной прокачки за талоны.
## Карточки строятся автоматически из ShopConfig.UPGRADES.

signal closed
signal play_from_shop

var lbl_balance: Label
var lbl_feedback: Label
var list_box: VBoxContainer
var btn_reset: Button

func _ready() -> void:
	var vb := SovietTheme.setup_modal(self, "★ КИОСК «СОЮЗПЕЧАТЬ» ★", 490, SovietTheme.COL_CRIMSON, 0.90, SovietTheme.COL_GOLD, 25, 10)
	lbl_balance = SovietTheme.make_label("", 18, SovietTheme.COL_CREAM, true)
	vb.add_child(lbl_balance)

	lbl_feedback = SovietTheme.make_label("Постоянные улучшения действуют во всех следующих забегах!", 13, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(lbl_feedback)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 520)
	vb.add_child(scroll)

	list_box = SovietTheme.make_vbox(10)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list_box)

	var bottom := SovietTheme.make_hbox(10)
	btn_reset = SovietTheme.make_button("СБРОС", "secondary", _on_reset_pressed, 18, "")
	btn_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(btn_reset)

	var btn_back := SovietTheme.make_button("НАЗАД", "secondary", func(): closed.emit(), 18)
	btn_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(btn_back)
	vb.add_child(bottom)

	vb.add_child(SovietTheme.make_button("В БОЙ С УЛУЧШЕНИЯМИ!", "primary", func(): play_from_shop.emit(), 21))

	GameState.changed.connect(refresh)
	refresh()

func _on_reset_pressed() -> void:
	var refunded := GameState.reset_meta_upgrades()
	if refunded > 0:
		AudioSynth.play_sfx("talon", 0.04, 0.0)
		lbl_feedback.text = "Улучшения сброшены! Возвращено %d талонов." % refunded
		refresh()

func _on_buy(item: Dictionary) -> void:
	var key := String(item["key"])
	if GameState.buy_meta_upgrade(key, ShopConfig.get_next_cost(item), int(item["max_level"])):
		AudioSynth.play_sfx("talon", 0.03, 0.0)
		lbl_feedback.text = "Куплено: %s (Ур. %d)!" % [String(item["title"]), GameState.get_meta_level(key)]
		refresh()

func refresh() -> void:
	if list_box == null:
		return
	lbl_balance.text = "ТАЛОНЫ: %d   •   Золотые: %d" % [GameState.talony, GameState.gold_talony]
	btn_reset.disabled = ShopConfig.get_total_spent() <= 0
	SovietTheme.clear_children(list_box)

	for item in ShopConfig.UPGRADES:
		var key := String(item["key"])
		var lv := GameState.get_meta_level(key)
		var max_lv := int(item["max_level"])
		var cost := ShopConfig.get_next_cost(item)
		var accent: Color = item["color"]

		var card := SovietTheme.make_card(accent if lv < max_lv else SovietTheme.COL_TOXIC, Color(0.17, 0.15, 0.20, 0.96), 2, 10, 12)
		list_box.add_child(card)

		var row := SovietTheme.make_hbox(10)
		card.add_child(row)

		var info := SovietTheme.make_vbox(3)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var top := SovietTheme.make_hbox(8)
		var pips := ""
		for i in range(max_lv):
			pips += "■" if i < lv else "□"
		top.add_child(SovietTheme.make_label("[%s]" % String(item["tag"]), 12, accent, true, HORIZONTAL_ALIGNMENT_LEFT))
		top.add_child(SovietTheme.make_label(pips, 14, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_LEFT))
		info.add_child(top)

		info.add_child(SovietTheme.make_label("%s (%d/%d)" % [String(item["title"]), lv, max_lv], 18, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_LEFT))
		info.add_child(SovietTheme.make_label("%s за ур.  •  Сейчас: %s" % [String(item["effect_short"]), ShopConfig.format_current_bonus(item, lv)], 13, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, true))

		var can_afford := GameState.talony >= cost
		var btn := SovietTheme.make_button("МАКС." if lv >= max_lv else "%d\nТАЛ." % cost, "gold" if (lv < max_lv and can_afford) else "secondary", func(): _on_buy(item), 17, "")
		btn.custom_minimum_size = Vector2(118, 56)
		btn.disabled = lv >= max_lv or not can_afford
		row.add_child(btn)
