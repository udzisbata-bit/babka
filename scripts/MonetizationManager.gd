extends Node

## Единый менеджер рекламы за награду (Rewarded Ads) и донат-покупок (IAP).
## Сейчас работает в тестовом режиме (test_mode = true), чтобы можно было проверить всю экономику.
## На Этапе 5 сюда подключаются реальные SDK: Яндекс Реклама / AdMob и RuStore / Google Play Billing.

signal ad_started(placement: String)
signal ad_finished(placement: String, rewarded: bool)
signal purchase_finished(product_id: String, success: bool)
signal mode_changed

var test_mode: bool = true
var is_ad_playing: bool = false

func request_rewarded_ad(placement: String) -> bool:
	if is_ad_playing:
		return false

	# Если куплено «Отключить рекламу навсегда» — выдаём награду мгновенно
	if GameState.vip_no_ads:
		ad_finished.emit(placement, true)
		return true

	if test_mode:
		is_ad_playing = true
		ad_started.emit(placement)
		await get_tree().create_timer(0.7).timeout
		is_ad_playing = false
		ad_finished.emit(placement, true)
		return true

	# === ЭТАП 5: ЗДЕСЬ БУДЕТ ВЫЗОВ YANDEX MOBILE ADS / ADMOB ===
	return false

func request_purchase(product_id: String) -> bool:
	if product_id == "gold_talony":
		if GameState.gold_talony < 1:
			return false
		GameState.spend_gold_talony(1)
		purchase_finished.emit(product_id, true)
		return true

	if test_mode:
		match product_id:
			"vip_no_ads":
				GameState.set_vip_no_ads(true)
				GameState.add_gold_talony(30)
				purchase_finished.emit(product_id, true)
				return true
			"starter_pack":
				GameState.add_talony(1500)
				GameState.add_gold_talony(25)
				purchase_finished.emit(product_id, true)
				return true
			"gold_pack_small":
				GameState.add_gold_talony(50)
				purchase_finished.emit(product_id, true)
				return true

	# === ЭТАП 5: ЗДЕСЬ БУДЕТ ВЫЗОВ RUSTORE BILLING / GOOGLE PLAY BILLING ===
	return false
