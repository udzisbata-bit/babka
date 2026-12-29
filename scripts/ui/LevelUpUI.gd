class_name LevelUpUI
extends Control

## Окно выбора 1 из 3 карточек при повышении уровня Бабы Зины + реролл.

signal card_chosen(upgrade_id: String, upgrade_kind: String)
signal reroll_requested

var title_lbl: Label
var cards_box: VBoxContainer
var btn_reroll: Button

func _ready() -> void:
	var vb := SovietTheme.setup_modal(self, "", 476, SovietTheme.COL_CRIMSON, 0.80, SovietTheme.COL_GOLD, 24, 14)
	title_lbl = SovietTheme.make_label("НОВЫЙ УРОВЕНЬ! ВЫБЕРИ УСИЛЕНИЕ", 24, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(title_lbl)

	cards_box = SovietTheme.make_vbox(12)
	vb.add_child(cards_box)

	btn_reroll = SovietTheme.make_button("ПЕРЕБРОСИТЬ", "gold", func(): reroll_requested.emit(), 18)
	vb.add_child(btn_reroll)

func show_choices(level: int, cards: Array, free_rerolls: int, can_ad_reroll: bool) -> void:
	title_lbl.text = "УРОВЕНЬ %d — ВЫБЕРИ УСИЛЕНИЕ" % level
	SovietTheme.clear_children(cards_box)

	for card in cards:
		var card_id := String(card["id"])
		var card_kind := String(card["kind"])
		var col: Color = card["color"]

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 112)
		btn.add_theme_stylebox_override("normal", SovietTheme.make_box(Color(0.18, 0.16, 0.21, 1.0), col, 2, 10, 14))
		btn.add_theme_stylebox_override("hover", SovietTheme.make_box(Color(0.24, 0.20, 0.27, 1.0), SovietTheme.COL_GOLD, 3, 10, 14))
		btn.add_theme_stylebox_override("pressed", SovietTheme.make_box(Color(0.30, 0.15, 0.18, 1.0), SovietTheme.COL_CREAM, 3, 10, 14))
		btn.pressed.connect(func():
			AudioSynth.play_sfx("click", 0.02, 0.0)
			card_chosen.emit(card_id, card_kind)
		)

		var vb := SovietTheme.make_vbox(4)
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 14.0
		vb.offset_right = -14.0
		vb.offset_top = 10.0
		vb.offset_bottom = -10.0
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vb)

		var top := SovietTheme.make_hbox(8)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tag_l := SovietTheme.make_label("[%s]" % String(card["tag"]), 13, col, true, HORIZONTAL_ALIGNMENT_LEFT)
		var lv_l := SovietTheme.make_label(String(card["level_text"]), 14, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)
		lv_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lv_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if card_kind == "weapon":
			var icon_tex := SpriteCache.get_tex(card_id + ".png", "res://assets/sprites/weapons/")
			if icon_tex != null:
				top.add_child(SovietTheme.make_icon(icon_tex, 32.0))
		top.add_child(tag_l)
		top.add_child(lv_l)
		vb.add_child(top)

		var name_l := SovietTheme.make_label(String(card["title"]), 21, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_LEFT)
		var desc_l := SovietTheme.make_label(String(card["desc"]), 15, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, true)
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(name_l)
		vb.add_child(desc_l)
		cards_box.add_child(btn)

	if free_rerolls > 0:
		btn_reroll.disabled = false
		btn_reroll.text = "ПЕРЕБРОСИТЬ (БЕСПЛАТНО: %d)" % free_rerolls
	elif can_ad_reroll:
		btn_reroll.disabled = false
		btn_reroll.text = "ПЕРЕБРОСИТЬ (VIP БЕСПЛАТНО)" if GameState.vip_no_ads else "ПЕРЕБРОСИТЬ (ЗА РЕКЛАМУ)"
	else:
		btn_reroll.disabled = true
		btn_reroll.text = "ПЕРЕБРОСОВ НЕТ"

	visible = true
