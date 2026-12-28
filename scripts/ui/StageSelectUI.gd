class_name StageSelectUI
extends Control

## Выбор этапов (Арена, Беговая дорожка и будущие уровни) + просмотр сюжетных катсцен.
## Этап 2 и его катсцена открываются после прохождения Этапа 1 (если закрыто — можно открыть и выйти по крестику).

signal closed
signal stage_selected(stage_id: String, with_intro: bool)
signal cutscene_requested(cutscene_id: String, stage_id: String, locked: bool)

var list_box: VBoxContainer

func _ready() -> void:
	var vb := SovietTheme.setup_modal(self, "★ ЭТАПЫ И СЮЖЕТ ★", 488, SovietTheme.COL_GOLD, 0.88, SovietTheme.COL_GOLD, 23, 10)
	var hint := "Пройди 1-й этап, чтобы открыть дорогу на Сабес и 2-ю главу!" if GameState.story_day <= 1 else "Текущий цикл: ДЕНЬ %d • после 2-го этапа — домой к Коту Барсику!" % GameState.story_day
	vb.add_child(SovietTheme.make_label(hint, 13, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true))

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

	for i in range(StagesData.STAGES.size()):
		var st: Dictionary = StagesData.STAGES[i]
		var stage_id := String(st["id"])
		var unlocked := GameState.is_stage_unlocked(stage_id)
		var next_id := String(st.get("next_stage", ""))
		var cleared := (next_id != "" and GameState.is_stage_unlocked(next_id)) or (bool(st.get("is_cycle_finale", false)) and GameState.max_day_reached >= 2)
		var accent: Color = st.get("accent", SovietTheme.COL_CRIMSON) if unlocked else Color(0.38, 0.36, 0.42, 0.8)
		var card := SovietTheme.make_card(accent, Color(0.16, 0.14, 0.19, 0.96) if unlocked else Color(0.13, 0.12, 0.16, 0.92), 2, 10, 12)
		list_box.add_child(card)

		var cv := SovietTheme.make_vbox(6)
		card.add_child(cv)

		var top := SovietTheme.make_hbox(8)
		var title_lbl := SovietTheme.make_label(String(st["title"]), 19, SovietTheme.COL_CREAM if unlocked else SovietTheme.COL_MUTED, true, HORIZONTAL_ALIGNMENT_LEFT)
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title_lbl)

		var badge := "★ ПРОЙДЕН" if cleared else ("ОТКРЫТ" if unlocked else "ЗАКРЫТО")
		var badge_col := SovietTheme.COL_GOLD if (unlocked or cleared) else SovietTheme.COL_MUTED
		top.add_child(SovietTheme.make_label(badge, 12, badge_col, true, HORIZONTAL_ALIGNMENT_RIGHT))
		cv.add_child(top)

		var sub := String(st.get("subtitle", "")) if unlocked else "Закрыто: пройди Этап 1 «Двор панелек», чтобы выбраться на дорогу к Сабесу."
		cv.add_child(SovietTheme.make_label(sub, 13, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, true))

		var row := SovietTheme.make_hbox(8)
		var intro_id := String(st.get("intro_cutscene", ""))
		var btn_play := SovietTheme.make_button("В БОЙ" if unlocked else "ПРОЙДИ 1-Й ЭТАП", "primary" if unlocked else "secondary", func(): stage_selected.emit(stage_id, intro_id != ""), 18)
		btn_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_play.disabled = not unlocked
		row.add_child(btn_play)

		if intro_id != "":
			var story_label := "КАТСЦЕНА" if unlocked else "КАТСЦЕНА (ЗАКР.)"
			var btn_story := SovietTheme.make_button(story_label, "gold" if unlocked else "secondary", func(): cutscene_requested.emit(intro_id, stage_id, not unlocked), 14)
			btn_story.custom_minimum_size = Vector2(146, 52)
			row.add_child(btn_story)
		cv.add_child(row)
