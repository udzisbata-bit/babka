class_name ShopConfig
extends RefCounted

## Конфигурация постоянной прокачки в «Киоске Союзпечать».
## Чтобы добавить апгрейд — добавьте 1 запись в UPGRADES и примените бонус в PlayerBabka.recalc_stats().

const UPGRADES := [
	{"key": "hp", "title": "Тёплая телогрейка", "tag": "ЗДОРОВЬЕ", "color": Color(0.86, 0.28, 0.24, 1.0), "max_level": 6, "costs": [25, 45, 75, 115, 165, 230], "step": 15.0, "unit": "%% HP", "effect_short": "+15% макс. HP"},
	{"key": "dmg", "title": "Заточка для скалки", "tag": "УРОН", "color": Color(0.95, 0.56, 0.18, 1.0), "max_level": 6, "costs": [30, 55, 90, 135, 195, 270], "step": 10.0, "unit": "%% урона", "effect_short": "+10% урона"},
	{"key": "spd", "title": "Валенки «Скороход»", "tag": "СКОРОСТЬ", "color": Color(0.32, 0.80, 0.96, 1.0), "max_level": 5, "costs": [25, 50, 85, 130, 190], "step": 6.0, "unit": "%% скорости", "effect_short": "+6% скорости"},
	{"key": "armor", "title": "Стёганая ватка", "tag": "БРОНЯ", "color": Color(0.68, 0.58, 0.92, 1.0), "max_level": 4, "costs": [35, 70, 120, 185], "step": 1.5, "sign": "-", "unit": " урона", "effect_short": "-1.5 урона"},
	{"key": "greed", "title": "Авоська жадности", "tag": "ДОХОД", "color": Color(0.94, 0.76, 0.22, 1.0), "max_level": 5, "costs": [40, 75, 125, 185, 260], "step": 12.0, "unit": "%% талонов", "effect_short": "+12% талонов"},
	{"key": "revive", "title": "Валидол в кармане", "tag": "ЖИЗНИ", "color": Color(0.36, 0.86, 0.48, 1.0), "max_level": 1, "costs": [220], "step": 1.0, "unit": " воскрем.", "effect_short": "+1 воскрем."}
]

static func get_level(key: String) -> int:
	return GameState.get_meta_level(key)

static func get_next_cost(item: Dictionary) -> int:
	var lv := get_level(String(item["key"]))
	var costs: Array = item["costs"]
	return -1 if lv >= costs.size() else int(costs[lv])

static func get_total_spent() -> int:
	var total := 0
	for item in UPGRADES:
		var lv := get_level(String(item["key"]))
		var costs: Array = item["costs"]
		for i in range(mini(lv, costs.size())):
			total += int(costs[i])
	return total

static func format_current_bonus(item: Dictionary, lv: int) -> String:
	var val: float = float(lv) * float(item.get("step", 1.0))
	var sign_str := String(item.get("sign", "+"))
	var unit := String(item.get("unit", ""))
	if is_equal_approx(val, roundf(val)):
		return "%s%d%s" % [sign_str, int(round(val)), unit]
	return "%s%.1f%s" % [sign_str, val, unit]
