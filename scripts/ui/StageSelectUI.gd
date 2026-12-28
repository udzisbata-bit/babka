class_name StageSelectUI
extends Control

## Выбор этапов (Арена, Беговая дорожка и будущие уровни) + просмотр сюжетных катсцен.
## Автоматически строит карточки из StagesData.STAGES — новый уровень не требует правки этого файла!

signal closed
signal stage_selected(stage_id: String, with_intro: bool)
signal cutscene_requested(cutscene_id: String)

var list_box: VBoxContainer

func _ready() -> void:
	var vb := SovietTheme.setup_modal(self, "★ ЭТАПЫ И СЮЖЕТ ★", 488, SovietTheme.COL_GOLD, 0.88, SovietTheme.COL_GOLD, 23, 10)
	vb.add_child(SovietTheme.make_label("Проходи по порядку или выбери любой режим для теста!", 13, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 500)
	vb.add_child(scroll)

	list_box = SovietTheme.make_vbox(10)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list_box)

	vb.add_child(SovietTheme.make_button("НАЗАД В МЕНЮ", "secondary", func(): closed.emit(), 19))
	GameState.changed.connect(refresh)
	refresh()

func refresh() -> void:
	if list_box == null:
		return
	SovietTheme.clear_children(list_box)

	for st in StagesData.STAGES:
		var stage_id := String(st["id"])
		var accent: Color = st.get("accent", SovietTheme.COL_CRIMSON)
		var cleared := GameState.is_stage_unlocked(String(st.get("next_stage", "__none__")))
		var card := SovietTheme.make_card(accent, Color(0.16, 0.14, 0.19, 0.96), 2, 10, 12)
		list_box.add_child(card)

		var cv := SovietTheme.make_vbox(6)
		card.add_child(cv)

		var top := SovietTheme.make_hbox(8)
		var title_lbl := SovietTheme.make_label(String(st["title"]), 19, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_LEFT)
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title_lbl)
		top.add_child(SovietTheme.make_label("★ ПРОЙДЕН" if cleared else String(st.get("mode", "arena")).to_upper(), 12, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT))
		cv.add_child(top)

		cv.add_child(SovietTheme.make_label(String(st.get("subtitle", "")), 13, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, true))

		var row := SovietTheme.make_hbox(8)
		var intro_id := String(st.get("intro_cutscene", ""))
		var btn_play := SovietTheme.make_button("В БОЙ", "primary", func(): stage_selected.emit(stage_id, intro_id != ""), 18)
		btn_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(btn_play)

		if intro_id != "":
			var btn_story := SovietTheme.make_button("КАТСЦЕНА", "secondary", func(): cutscene_requested.emit(intro_id), 16)
			btn_story.custom_minimum_size = Vector2(130, 52)
			row.add_child(btn_story)
		cv.add_child(row)
