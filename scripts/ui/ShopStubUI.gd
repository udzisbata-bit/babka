class_name ShopStubUI
extends Control

## Тестовый донат-ларёк «Валютчик» (MonetizationManager.test_mode = true).

signal closed

var lbl_balance: Label
var lbl_status: Label
var btn_vip: Button

func _ready() -> void:
	var vb := SovietTheme.setup_modal(self, "ЛАРЁК «ВАЛЮТЧИК» (ТЕСТ-РЕЖИМ)", 470, SovietTheme.COL_GOLD, 0.85, SovietTheme.COL_GOLD, 22, 12)
	lbl_balance = SovietTheme.make_label("", 17, SovietTheme.COL_CREAM)
	vb.add_child(lbl_balance)

	btn_vip = SovietTheme.make_button("", "primary", func(): _buy("vip_no_ads", "ТЕСТ: Реклама отключена навсегда! Все бонусы мгновенные."), 19, "talon")
	vb.add_child(btn_vip)
	vb.add_child(SovietTheme.make_button("НАБОР БАБУЛИ (+1500 талонов, +25 зол.) • ТЕСТ", "gold", func(): _buy("starter_pack", "ТЕСТ: Получен «Набор бабули»!"), 17, "talon"))
	vb.add_child(SovietTheme.make_button("50 ЗОЛОТЫХ ТАЛОНОВ • ТЕСТ", "gold", func(): _buy("gold_pack_small", "ТЕСТ: Начислено +50 золотых талонов!"), 18, "talon"))

	lbl_status = SovietTheme.make_label("Включён тестовый режим. На Этапе 5 подключим реальные SDK RuStore / Google Play.", 14, SovietTheme.COL_MUTED, false, HORIZONTAL_ALIGNMENT_CENTER, true)
	vb.add_child(lbl_status)
	vb.add_child(SovietTheme.make_button("НАЗАД", "secondary", func(): closed.emit(), 20))

	GameState.changed.connect(refresh)
	refresh()

func _buy(product_id: String, msg: String) -> void:
	MonetizationManager.request_purchase(product_id)
	lbl_status.text = msg
	refresh()

func refresh() -> void:
	if lbl_balance == null:
		return
	lbl_balance.text = "Талоны: %d   |   Золотые: %d   |   VIP: %s" % [GameState.talony, GameState.gold_talony, ("ДА" if GameState.vip_no_ads else "НЕТ")]
	btn_vip.disabled = GameState.vip_no_ads
	btn_vip.text = "РЕКЛАМА ОТКЛЮЧЕНА (VIP АКТИВЕН)" if GameState.vip_no_ads else "ОТКЛЮЧИТЬ РЕКЛАМУ + 30 ЗОЛ. • ТЕСТ"
