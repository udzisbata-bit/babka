class_name LevelUpUI
extends Control

## Окно выбора 1 из 3 карточек при повышении уровня Бабы Зины + реролл.

signal card_chosen(upgrade_id: String, upgrade_kind: String)
signal reroll_requested

var title_lbl: Label
var cards_box: VBoxContainer
var btn_reroll: Button
var current_cards: Array = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.create_theme()
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.04, 0.07, 0.80)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(476, 0)
	panel.add_theme_stylebox_override("panel", SovietTheme.make_box(Color(0.13, 0.11, 0.15, 0.97), SovietTheme.COL_CRIMSON, 3, 12, 18))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	title_lbl = Label.new()
	title_lbl.text = "НОВЫЙ УРОВЕНЬ! ВЫБЕРИ УСИЛЕНИЕ"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	vbox.add_child(title_lbl)

	cards_box = VBoxContainer.new()
	cards_box.add_theme_constant_override("separation", 12)
	vbox.add_child(cards_box)

	btn_reroll = Button.new()
	btn_reroll.text = "ПЕРЕБРОСИТЬ (БЕСПЛАТНО: 1)"
	SovietTheme.style_gold_button(btn_reroll, 18)
	btn_reroll.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		reroll_requested.emit()
	)
	vbox.add_child(btn_reroll)

func show_choices(level: int, cards: Array, free_rerolls: int, can_ad_reroll: bool) -> void:
	current_cards = cards
	title_lbl.text = "УРОВЕНЬ %d — ВЫБЕРИ УСИЛЕНИЕ" % level
	for ch in cards_box.get_children():
		ch.queue_free()

	for card in cards:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 112)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_stylebox_override("normal", SovietTheme.make_box(Color(0.18, 0.16, 0.21, 1.0), card["color"], 2, 10, 14))
		btn.add_theme_stylebox_override("hover", SovietTheme.make_box(Color(0.24, 0.20, 0.27, 1.0), SovietTheme.COL_GOLD, 3, 10, 14))
		btn.add_theme_stylebox_override("pressed", SovietTheme.make_box(Color(0.30, 0.15, 0.18, 1.0), SovietTheme.COL_CREAM, 3, 10, 14))

		var card_id: String = card["id"]
		var card_kind: String = card["kind"]
		btn.pressed.connect(func():
			AudioSynth.play_sfx("click", 0.02, 0.0)
			card_chosen.emit(card_id, card_kind)
		)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 14
		vb.offset_right = -14
		vb.offset_top = 10
		vb.offset_bottom = -10
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 4)
		btn.add_child(vb)

		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(top)

		var tag_lbl := Label.new()
		tag_lbl.text = "[%s]" % card["tag"]
		tag_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
		tag_lbl.add_theme_font_size_override("font_size", 13)
		tag_lbl.add_theme_color_override("font_color", card["color"])
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(tag_lbl)

		var lvl_lbl := Label.new()
		lvl_lbl.text = card["level_text"]
		lvl_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lvl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lvl_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
		lvl_lbl.add_theme_font_size_override("font_size", 14)
		lvl_lbl.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
		lvl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(lvl_lbl)

		var name_lbl := Label.new()
		name_lbl.text = card["title"]
		name_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
		name_lbl.add_theme_font_size_override("font_size", 21)
		name_lbl.add_theme_color_override("font_color", SovietTheme.COL_CREAM)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = card["desc"]
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 15)
		desc_lbl.add_theme_color_override("font_color", SovietTheme.COL_MUTED)
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(desc_lbl)

		cards_box.add_child(btn)

	if free_rerolls > 0:
		btn_reroll.disabled = false
		btn_reroll.text = "ПЕРЕБРОСИТЬ (БЕСПЛАТНО: %d)" % free_rerolls
	elif can_ad_reroll:
		btn_reroll.disabled = false
		btn_reroll.text = "ПЕРЕБРОСИТЬ (ЗА РЕКЛАМУ)" if not GameState.vip_no_ads else "ПЕРЕБРОСИТЬ (VIP БЕСПЛАТНО)"
	else:
		btn_reroll.disabled = true
		btn_reroll.text = "ПЕРЕБРОСОВ НЕТ"

	visible = true
