class_name AchievementsUI
extends Control

## «Доска почёта» — ачивки из GameData.ACHIEVEMENTS.

signal closed

var lbl_stats: Label
var list_box: VBoxContainer

func _ready() -> void:
	var vb := SovietTheme.setup_modal(self, "★ ДОСКА ПОЧЁТА (ОЧКОВШКИ) ★", 480, SovietTheme.COL_GOLD, 0.86, SovietTheme.COL_GOLD, 23, 10)
	lbl_stats = SovietTheme.make_label("", 15, SovietTheme.COL_MUTED)
	vb.add_child(lbl_stats)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 480)
	vb.add_child(scroll)

	list_box = SovietTheme.make_vbox(8)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list_box)

	vb.add_child(SovietTheme.make_button("НАЗАД В МЕНЮ", "secondary", func(): closed.emit(), 20))
	GameState.changed.connect(refresh)
	refresh()

func refresh() -> void:
	if list_box == null:
		return
	lbl_stats.text = "Открыто: %d / %d   •   Очковшек: %d   •   Сундуков: %d" % [
		GameState.get_unlocked_count(), GameData.ACHIEVEMENTS.size(), GameState.total_glasses, GameState.total_chests
	]
	SovietTheme.clear_children(list_box)

	for a in GameData.ACHIEVEMENTS:
		var unlocked := GameState.is_achievement_unlocked(String(a["id"]))
		var card := SovietTheme.make_card(
			SovietTheme.COL_GOLD if unlocked else Color(0.32, 0.30, 0.35, 0.65),
			Color(0.20, 0.17, 0.13, 0.96) if unlocked else Color(0.15, 0.14, 0.17, 0.88),
			2, 8, 10
		)
		list_box.add_child(card)

		var row := SovietTheme.make_hbox(10)
		card.add_child(row)

		row.add_child(SovietTheme.make_label("★" if unlocked else "☆", 24, SovietTheme.COL_GOLD if unlocked else SovietTheme.COL_MUTED, true))

		var info := SovietTheme.make_vbox(2)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(SovietTheme.make_label(String(a["title"]), 17, SovietTheme.COL_CREAM if unlocked else SovietTheme.COL_MUTED, true, HORIZONTAL_ALIGNMENT_LEFT))
		info.add_child(SovietTheme.make_label(String(a["desc"]), 14, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_LEFT, true))
		row.add_child(info)

		row.add_child(SovietTheme.make_label(
			("+%d тал." % int(a["reward"])) if unlocked else ("Награда:\n%d тал." % int(a["reward"])),
			14, SovietTheme.COL_TOXIC if unlocked else SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT
		))
