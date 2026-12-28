class_name GameOverUI
extends Control

## Экран гибели (воскрешение + удвоение талонов) и экран победы этапа (дальше по сюжету / бесконечный режим).

signal revive_ad_requested
signal revive_gold_requested
signal double_talony_requested
signal finish_run_requested
signal next_stage_requested
signal endless_requested

var lbl_title: Label
var lbl_summary: Label
var btn_revive_ad: Button
var btn_revive_gold: Button
var btn_double: Button
var btn_next_stage: Button
var btn_endless: Button
var btn_finish: Button

func _ready() -> void:
	var vb := SovietTheme.setup_modal(self, "", 460, SovietTheme.COL_CRIMSON, 0.84, SovietTheme.COL_CRIMSON_HOVER, 25, 12)
	lbl_title = SovietTheme.make_label("", 25, SovietTheme.COL_CRIMSON_HOVER, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(lbl_title)
	lbl_summary = SovietTheme.make_label("", 18, SovietTheme.COL_CREAM)
	vb.add_child(lbl_summary)

	btn_next_stage = SovietTheme.make_button("ДАЛЬШЕ ПО СЮЖЕТУ →", "gold", func(): next_stage_requested.emit(), 21)
	btn_endless = SovietTheme.make_button("ПРОДОЛЖИТЬ БЕСКОНЕЧНО", "primary", func(): endless_requested.emit(), 19)
	btn_revive_ad = SovietTheme.make_button("ВОСКРЕСНУТЬ (РЕКЛАМА)", "primary", func(): revive_ad_requested.emit(), 20)
	btn_revive_gold = SovietTheme.make_button("ВОСКРЕСНУТЬ (1 ЗОЛ. ТАЛОН)", "gold", func(): revive_gold_requested.emit(), 18)
	btn_double = SovietTheme.make_button("УДВОИТЬ ТАЛОНЫ (РЕКЛАМА)", "gold", func(): double_talony_requested.emit(), 18)
	btn_finish = SovietTheme.make_button("ЗАБРАТЬ ТАЛОНЫ → В МЕНЮ", "secondary", func(): finish_run_requested.emit(), 19)

	for b in [btn_next_stage, btn_endless, btn_revive_ad, btn_revive_gold, btn_double, btn_finish]:
		vb.add_child(b)

func update_screen(victory: bool, stage_title: String, _outro_id: String, next_stage_id: String, elapsed: float, kills: int, level: int, run_talony: int, revives_used: int, max_revives: int, doubled: bool) -> void:
	if victory:
		lbl_title.text = "★ ЭТАП ПРОЙДЕН! ★"
		lbl_title.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	else:
		lbl_title.text = "БАБКА ПАЛА В БОЮ С ХТОНЬЮ"
		lbl_title.add_theme_color_override("font_color", SovietTheme.COL_CRIMSON_HOVER)

	lbl_summary.text = "%s\nПродержалась: %s\nПобито нечисти: %d  •  Уровень: %d\nСобрано талонов: %d" % [
		stage_title, GameState.format_time(elapsed), kills, level, run_talony
	]

	btn_next_stage.visible = victory and next_stage_id != ""
	btn_endless.visible = victory

	var revives_left := max_revives - revives_used
	btn_revive_ad.visible = not victory and revives_left > 0
	btn_revive_gold.visible = not victory and revives_left > 0 and not GameState.vip_no_ads
	btn_double.visible = not victory and run_talony > 0 and not doubled

	if revives_left > 0:
		btn_revive_ad.text = "ВОСКРЕСНУТЬ • %s (%d ост.)" % [("VIP" if GameState.vip_no_ads else "РЕКЛАМА"), revives_left]
		btn_revive_gold.disabled = GameState.gold_talony < 1
		btn_revive_gold.text = "ВОСКРЕСНУТЬ (1 ЗОЛ. ТАЛОН • ЕСТЬ %d)" % GameState.gold_talony

	if doubled:
		btn_double.text = "ТАЛОНЫ УДВОЕНЫ!"

	visible = true
