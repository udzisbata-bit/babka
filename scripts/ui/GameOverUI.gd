class_name GameOverUI
extends Control

## Экран гибели с воскрешением за рекламу / золотой талон и удвоением талонов.

signal revive_ad_requested
signal revive_gold_requested
signal double_talony_requested
signal finish_run_requested

var lbl_summary: Label
var btn_revive_ad: Button
var btn_revive_gold: Button
var btn_double: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.create_theme()
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.06, 0.02, 0.04, 0.84)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	panel.add_theme_stylebox_override("panel", SovietTheme.make_box(Color(0.13, 0.10, 0.14, 0.97), SovietTheme.COL_CRIMSON, 3, 12, 20))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "БАБКА ПАЛА В БОЮ С ХТОНЬЮ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", SovietTheme.get_font_bold())
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", SovietTheme.COL_CRIMSON_HOVER)
	vb.add_child(title)

	lbl_summary = Label.new()
	lbl_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_summary.add_theme_font_size_override("font_size", 19)
	lbl_summary.add_theme_color_override("font_color", SovietTheme.COL_CREAM)
	vb.add_child(lbl_summary)

	btn_revive_ad = Button.new()
	btn_revive_ad.text = "ВОСКРЕСНУТЬ (РЕКЛАМА)"
	SovietTheme.style_primary_button(btn_revive_ad, 21)
	btn_revive_ad.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		revive_ad_requested.emit()
	)
	vb.add_child(btn_revive_ad)

	btn_revive_gold = Button.new()
	btn_revive_gold.text = "ВОСКРЕСНУТЬ (1 ЗОЛОТОЙ ТАЛОН)"
	SovietTheme.style_gold_button(btn_revive_gold, 19)
	btn_revive_gold.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		revive_gold_requested.emit()
	)
	vb.add_child(btn_revive_gold)

	btn_double = Button.new()
	btn_double.text = "УДВОИТЬ ТАЛОНЫ (РЕКЛАМА)"
	SovietTheme.style_gold_button(btn_double, 19)
	btn_double.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		double_talony_requested.emit()
	)
	vb.add_child(btn_double)

	var btn_finish := Button.new()
	btn_finish.text = "ЗАБРАТЬ ТАЛОНЫ → В КИОСК"
	SovietTheme.style_secondary_button(btn_finish, 20)
	btn_finish.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		finish_run_requested.emit()
	)
	vb.add_child(btn_finish)

func update_screen(elapsed: float, kills: int, level: int, run_talony: int, revives_used: int, max_revives: int, doubled: bool) -> void:
	lbl_summary.text = "Продержалась: %s\nПобито нечисти: %d\nУровень бабки: %d\nСобрано талонов: %d" % [
		GameState.format_time(elapsed),
		kills,
		level,
		run_talony
	]

	var revives_left := max_revives - revives_used
	if revives_left > 0:
		btn_revive_ad.visible = true
		if GameState.vip_no_ads:
			btn_revive_ad.text = "ВОСКРЕСНУТЬ • VIP (%d ост.)" % revives_left
		else:
			btn_revive_ad.text = "ВОСКРЕСНУТЬ • РЕКЛАМА (%d ост.)" % revives_left

		btn_revive_gold.visible = not GameState.vip_no_ads
		btn_revive_gold.disabled = GameState.gold_talony < 1
		btn_revive_gold.text = "ВОСКРЕСНУТЬ (1 ЗОЛ. ТАЛОН • ЕСТЬ %d)" % GameState.gold_talony
	else:
		btn_revive_ad.visible = false
		btn_revive_gold.visible = false

	btn_double.visible = run_talony > 0 and not doubled
	if doubled:
		btn_double.text = "ТАЛОНЫ УДВОЕНЫ!"

	visible = true
