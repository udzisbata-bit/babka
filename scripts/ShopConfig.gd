class_name ShopConfig
extends RefCounted

## Конфигурация постоянной прокачки в «Киоске Союзпечать» (умеренная экономика).

const UPGRADES := [
	{
		"key": "hp",
		"title": "Тёплая телогрейка",
		"tag": "ЗДОРОВЬЕ",
		"color": Color(0.86, 0.28, 0.24, 1.0),
		"max_level": 6,
		"costs": [25, 45, 75, 115, 165, 230],
		"effect_short": "+15% макс. HP",
		"desc": "Крепкая советская подкладка — бабка выдерживает больше ударов хтони."
	},
	{
		"key": "dmg",
		"title": "Заточка для скалки",
		"tag": "УРОН",
		"color": Color(0.95, 0.56, 0.18, 1.0),
		"max_level": 6,
		"costs": [30, 55, 90, 135, 195, 270],
		"effect_short": "+10% урона",
		"desc": "Увеличивает урон от всего оружия бабки."
	},
	{
		"key": "spd",
		"title": "Валенки «Скороход»",
		"tag": "СКОРОСТЬ",
		"color": Color(0.32, 0.80, 0.96, 1.0),
		"max_level": 5,
		"costs": [25, 50, 85, 130, 190],
		"effect_short": "+6% скорости",
		"desc": "Помогают быстрее уходить от чертей и успевать к сундукам."
	},
	{
		"key": "armor",
		"title": "Стёганая ватка",
		"tag": "БРОНЯ",
		"color": Color(0.68, 0.58, 0.92, 1.0),
		"max_level": 4,
		"costs": [35, 70, 120, 185],
		"effect_short": "-1.5 урона",
		"desc": "Снижает урон от каждого укуса и плевка нечисти."
	},
	{
		"key": "greed",
		"title": "Авоська жадности",
		"tag": "ДОХОД",
		"color": Color(0.94, 0.76, 0.22, 1.0),
		"max_level": 5,
		"costs": [40, 75, 125, 185, 260],
		"effect_short": "+12% талонов",
		"desc": "Больше талонов с нечисти, сундуков и очковшек."
	},
	{
		"key": "revive",
		"title": "Валидол в кармане",
		"tag": "ЖИЗНИ",
		"color": Color(0.36, 0.86, 0.48, 1.0),
		"max_level": 1,
		"costs": [220],
		"effect_short": "+1 воскрем.",
		"desc": "Даёт +1 дополнительное воскрешение в каждом забеге."
	}
]

static func get_level(key: String) -> int:
	return GameState.get_meta_level(key)

static func get_next_cost(item: Dictionary) -> int:
	var lv: int = get_level(String(item["key"]))
	var costs: Array = item["costs"]
	if lv >= costs.size():
		return -1
	return int(costs[lv])

static func get_total_spent() -> int:
	var total := 0
	for item in UPGRADES:
		var lv: int = get_level(String(item["key"]))
		var costs: Array = item["costs"]
		for i in range(mini(lv, costs.size())):
			total += int(costs[i])
	return total
