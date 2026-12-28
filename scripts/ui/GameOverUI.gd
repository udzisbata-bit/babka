class_name GameOverUI
extends Control

## Экран гибели (воскрешение + бесплатные сундуки + удвоение x2 за рекламу)
## и экран победы этапа (дальше по сюжету / финал / удвоение сундуков x2 / бесконечный режим).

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
	var vb := SovietTheme.setup_modal(self, "", 460, SovietTheme.COL_CRIMSON, 0.84, SovietTheme.COL_CRIMSON_HOVER, 25, 11)
	lbl_title = SovietTheme.make_label("", 25, SovietTheme.COL_CRIMSON_HOVER, true, HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(lbl_title)
	lbl_summary = SovietTheme.make_label("", 17, SovietTheme.COL_CREAM, false, HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(lbl_summary)

	btn_next_stage = SovietTheme.make_button("ДАЛЬШЕ ПО СЮЖЕТУ →", "primary", func(): next_stage_requested.emit(), 20)
	btn_endless = SovietTheme.make_button("ПРОДОЛЖИТЬ БЕСКОНЕЧНО", "secondary", func(): endless_requested.emit(), 18)
	btn_revive_ad = SovietTheme.make_button("ВОСКРЕСНУТЬ (РЕКЛАМА)", "primary", func(): revive_ad_requested.emit(), 19)
	btn_revive_gold = SovietTheme.make_button("ВОСКРЕСНУТЬ (1 ЗОЛ. ТАЛОН)", "gold", func(): revive_gold_requested.emit(), 18)
	btn_double = SovietTheme.make_button("УДВОИТЬ СУНДУКИ И ТАЛОНЫ • РЕКЛАМА (x2)", "gold", func(): double_talony_requested.emit(), 17, "")
	btn_finish = SovietTheme.make_button("ЗАБРАТЬ НАГРАДУ → В МЕНЮ", "secondary", func(): finish_run_requested.emit(), 19)

	for b in [btn_next_stage, btn_endless, btn_revive_ad, btn_revive_gold, btn_double, btn_finish]:
		vb.add_child(b)

func update_screen(victory: bool, stage_title: String, next_stage_id: String, is_cycle_finale: bool, elapsed: float, kills: int, level: int, run_talony: int, free_chests: int, chest_talony: int, chest_gold: int, revives_used: int, max_revives: int, doubled: bool) -> void:
	if victory:
		lbl_title.text = "★ ЭТАП ПРОЙДЕН! ★"
		lbl_title.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	else:
		lbl_title.text = "БАБКА ПАЛА В БОЮ С ХТОНЬЮ"
		lbl_title.add_theme_color_override("font_color", SovietTheme.COL_CRIMSON_HOVER)

	var total_talony := run_talony + chest_talony
	var gold_str := ("\nБонус: +%d золотых тал." % chest_gold) if chest_gold > 0 else ""
	var double_badge := " (УДВОЕНО x2!)" if doubled else ""
	lbl_summary.text = "%s\nПродержалась: %s  •  Хтонь: %d  •  Ур. %d\nТалоны с боя: %d\nБесплатные сундуки: %d шт. (+%d тал.)%s\nИтого к получению: %d тал.%s" % [
		stage_title, GameState.format_time(elapsed), kills, level, run_talony, free_chests, chest_talony, gold_str, total_talony, double_badge
	]

	if victory and is_cycle_finale:
		btn_next_stage.text = "ДОМОЙ К КОТУ (ДЕНЬ %d →) →" % (GameState.story_day + 1)
	elif victory and next_stage_id == "":
		btn_next_stage.text = "СМОТРЕТЬ ФИНАЛ ИСТОРИИ →"
	else:
		btn_next_stage.text = "ДАЛЬШЕ ПО СЮЖЕТУ →"
	btn_next_stage.visible = victory
	btn_endless.visible = victory

	var revives_left := max_revives - revives_used
	btn_revive_ad.visible = not victory and revives_left > 0
	btn_revive_gold.visible = not victory and revives_left > 0 and not GameState.vip_no_ads

	# Полезное необязательное удвоение сундуков и талонов за рекламу — доступно и при победе, и при смерти
	btn_double.visible = total_talony > 0
	btn_double.disabled = doubled
	if doubled:
		btn_double.text = "✓ СУНДУКИ И ТАЛОНЫ УДВОЕНЫ (x2)"
	else:
		var ad_lbl := "VIP БЕСПЛАТНО" if GameState.vip_no_ads else "РЕКЛАМА"
		btn_double.text = "УДВОИТЬ СУНДУКИ И ТАЛОНЫ • %s (x2)" % ad_lbl

	if revives_left > 0:
		btn_revive_ad.text = "ВОСКРЕСНУТЬ • %s (%d ост.)" % [("VIP" if GameState.vip_no_ads else "РЕКЛАМА"), revives_left]
		btn_revive_gold.disabled = GameState.gold_talony < 1
		btn_revive_gold.text = "ВОСКРЕСНУТЬ (1 ЗОЛ. ТАЛОН • ЕСТЬ %d)" % GameState.gold_talony

	btn_finish.text = "ЗАБРАТЬ НАГРАДУ (%d тал.) → В МЕНЮ" % total_talony
	visible = true
