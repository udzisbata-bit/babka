class_name AchievementsUI
extends Control

## «Доска почёта» — очки/ачивки Бабы Зины (Очковшки, Сундуки, подвиги двора).

signal closed

var lbl_stats: Label
var list_box: VBoxContainer

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.create_theme()
	_build_ui()
	GameState.changed.connect(refresh)
	refresh()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.04, 0.07, 0.86)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(480, 0)
	panel.add_theme_stylebox_override("panel", SovietTheme.make_box(Color(0.13, 0.11, 0.15, 0.98), SovietTheme.COL_GOLD, 3, 12, 16))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "★ ДОСКА ПОЧЁТА (ОЧКОВШКИ) ★"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", SovietTheme.get_font_bold())
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	vb.add_child(title)

	lbl_stats = Label.new()
	lbl_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_stats.add_theme_font_size_override("font_size", 15)
	lbl_stats.add_theme_color_override("font_color", SovietTheme.COL_MUTED)
	vb.add_child(lbl_stats)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 480)
	vb.add_child(scroll)

	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(list_box)

	var btn_close := Button.new()
	btn_close.text = "НАЗАД В МЕНЮ"
	SovietTheme.style_secondary_button(btn_close, 20)
	btn_close.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		closed.emit()
	)
	vb.add_child(btn_close)

func refresh() -> void:
	if list_box == null:
		return
	lbl_stats.text = "Открыто: %d / %d   •   Очковшек: %d   •   Сундуков: %d" % [
		GameState.get_unlocked_count(),
		GameState.ACHIEVEMENTS.size(),
		GameState.total_glasses,
		GameState.total_chests
	]

	for ch in list_box.get_children():
		ch.queue_free()

	for a in GameState.ACHIEVEMENTS:
		var ach_id: String = String(a["id"])
		var unlocked: bool = GameState.is_achievement_unlocked(ach_id)

		var card := PanelContainer.new()
		var bg: Color = Color(0.20, 0.17, 0.13, 0.96) if unlocked else Color(0.15, 0.14, 0.17, 0.88)
		var border: Color = SovietTheme.COL_GOLD if unlocked else Color(0.32, 0.30, 0.35, 0.65)
		card.add_theme_stylebox_override("panel", SovietTheme.make_box(bg, border, 2, 8, 10))
		list_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var icon_lbl := Label.new()
		icon_lbl.text = "★" if unlocked else "☆"
		icon_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
		icon_lbl.add_theme_font_size_override("font_size", 24)
		icon_lbl.add_theme_color_override("font_color", SovietTheme.COL_GOLD if unlocked else SovietTheme.COL_MUTED)
		row.add_child(icon_lbl)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		row.add_child(info_vb)

		var t_lbl := Label.new()
		t_lbl.text = String(a["title"])
		t_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
		t_lbl.add_theme_font_size_override("font_size", 17)
		t_lbl.add_theme_color_override("font_color", SovietTheme.COL_CREAM if unlocked else SovietTheme.COL_MUTED)
		info_vb.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.text = String(a["desc"])
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_size_override("font_size", 14)
		d_lbl.add_theme_color_override("font_color", SovietTheme.COL_MUTED)
		info_vb.add_child(d_lbl)

		var rew_lbl := Label.new()
		rew_lbl.text = ("+%d тал." % int(a["reward"])) if unlocked else ("Награда:\n%d тал." % int(a["reward"]))
		rew_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rew_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
		rew_lbl.add_theme_font_size_override("font_size", 14)
		rew_lbl.add_theme_color_override("font_color", SovietTheme.COL_TOXIC if unlocked else SovietTheme.COL_GOLD)
		row.add_child(rew_lbl)
