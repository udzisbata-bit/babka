class_name ShopStubUI
extends Control

## Временное окно донат-магазина (Этап 1 — тестовый режим MonetizationManager).
## На Этапе 2 добавится «Киоск Союзпечать» (постоянные апгрейды за талоны),
## а на Этапе 5 сюда подключатся реальные RuStore / Google Play Billing.

signal closed

var lbl_balance: Label
var lbl_status: Label
var btn_vip: Button
var btn_starter: Button
var btn_gold: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.create_theme()
	_build_ui()
	GameState.changed.connect(refresh)
	refresh()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.04, 0.07, 0.85)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(470, 0)
	panel.add_theme_stylebox_override("panel", SovietTheme.make_box(Color(0.13, 0.11, 0.15, 0.98), SovietTheme.COL_GOLD, 3, 12, 18))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "ЛАРЁК «ВАЛЮТЧИК» (ТЕСТ-РЕЖИМ)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_override("font", SovietTheme.get_font_bold())
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	vb.add_child(title)

	lbl_balance = Label.new()
	lbl_balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_balance.add_theme_font_size_override("font_size", 17)
	vb.add_child(lbl_balance)

	btn_vip = Button.new()
	SovietTheme.style_primary_button(btn_vip, 19)
	btn_vip.pressed.connect(func():
		AudioSynth.play_sfx("talon", 0.02, 0.0)
		MonetizationManager.request_purchase("vip_no_ads")
		lbl_status.text = "ТЕСТ: Реклама отключена навсегда! Все бонусы теперь мгновенные."
		refresh()
	)
	vb.add_child(btn_vip)

	btn_starter = Button.new()
	btn_starter.text = "НАБОР БАБУЛИ (+1500 талонов, +25 зол.) • ТЕСТ"
	SovietTheme.style_gold_button(btn_starter, 17)
	btn_starter.pressed.connect(func():
		AudioSynth.play_sfx("talon", 0.02, 0.0)
		MonetizationManager.request_purchase("starter_pack")
		lbl_status.text = "ТЕСТ: Получен «Набор бабули»!"
		refresh()
	)
	vb.add_child(btn_starter)

	btn_gold = Button.new()
	btn_gold.text = "50 ЗОЛОТЫХ ТАЛОНОВ • ТЕСТ"
	SovietTheme.style_gold_button(btn_gold, 18)
	btn_gold.pressed.connect(func():
		AudioSynth.play_sfx("talon", 0.02, 0.0)
		MonetizationManager.request_purchase("gold_pack_small")
		lbl_status.text = "ТЕСТ: Начислено +50 золотых талонов!"
		refresh()
	)
	vb.add_child(btn_gold)

	lbl_status = Label.new()
	lbl_status.text = "Сейчас включён тестовый режим. На Этапе 2 откроется «Киоск Союзпечать» (постоянная прокачка), а на Этапе 5 подключим RuStore / Google Play."
	lbl_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_status.add_theme_font_size_override("font_size", 14)
	lbl_status.add_theme_color_override("font_color", SovietTheme.COL_MUTED)
	vb.add_child(lbl_status)

	var btn_close := Button.new()
	btn_close.text = "НАЗАД"
	SovietTheme.style_secondary_button(btn_close, 20)
	btn_close.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		closed.emit()
	)
	vb.add_child(btn_close)

func refresh() -> void:
	if lbl_balance == null:
		return
	lbl_balance.text = "Талоны: %d   |   Золотые: %d   |   VIP: %s" % [
		GameState.talony,
		GameState.gold_talony,
		("ДА" if GameState.vip_no_ads else "НЕТ")
	]
	if GameState.vip_no_ads:
		btn_vip.disabled = true
		btn_vip.text = "РЕКЛАМА ОТКЛЮЧЕНА (VIP АКТИВЕН)"
	else:
		btn_vip.disabled = false
		btn_vip.text = "ОТКЛЮЧИТЬ РЕКЛАМУ + 30 ЗОЛ. • ТЕСТ"
