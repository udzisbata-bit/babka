class_name BaseData
extends RefCounted

## Мета-база Бабки Зины в стиле Clash of Clans: две локации (Квартира и Дача),
## постройки с уровнями и пассивными боевыми/экономическими бонусами.
## Поле build_sec заложено как заделка под будущие таймеры стройки (сейчас постройка мгновенная).

const MAX_LEVEL := 5

const LOCATIONS := [
	{
		"id": "apartment",
		"title": "КВАРТИРА",
		"subtitle": "Родная панелька • Улучшай комнаты для силы и уюта"
	},
	{
		"id": "dacha",
		"title": "ДАЧА",
		"subtitle": "6 соток за городом • Огород, баня и запасы на Сабес"
	}
]

const BUILDINGS := [
	# === КВАРТИРА ===
	{
		"id": "kitchen",
		"location": "apartment",
		"title": "Кухня и плита",
		"tag": "ЗДОРОВЬЕ",
		"desc": "Сытный борщ и пирожки перед выходом на Сабес.",
		"effect": "+15 к макс. HP за уровень",
		"costs": [40, 90, 160, 260, 400],
		"build_sec": [0, 60, 300, 900, 1800],
		"bonus": {"max_hp": 15.0}
	},
	{
		"id": "stash",
		"location": "apartment",
		"title": "Кладовка с банками",
		"tag": "ДОБЫЧА",
		"desc": "Закатки, огурцы и аккуратные запасы на чёрный день.",
		"effect": "+10% талонов и +12% радиус подбора",
		"costs": [50, 110, 190, 300, 460],
		"build_sec": [15, 120, 480, 1200, 2400],
		"bonus": {"talony_pct": 0.10, "pickup_pct": 0.12}
	},
	{
		"id": "cat_corner",
		"location": "apartment",
		"title": "Лежанка Кота Барсика",
		"tag": "УДАЧА",
		"desc": "Сытый кот мурчит — притягивает лишние сундуки после боя!",
		"effect": "+1 сундук (на 1/3/5 ур.) и +6% урона",
		"costs": [60, 130, 220, 340, 500],
		"build_sec": [30, 180, 600, 1500, 3000],
		"bonus": {"dmg_pct": 0.06}
	},
	{
		"id": "tv_set",
		"location": "apartment",
		"title": "Телевизор «Рубин» и ковёр",
		"tag": "МОЩЬ",
		"desc": "Боевой настрой под вечерние новости и тёплый настенный ковёр.",
		"effect": "+9% урона и +5% перезарядки",
		"costs": [70, 150, 260, 400, 580],
		"build_sec": [30, 240, 720, 1800, 3600],
		"bonus": {"dmg_pct": 0.09, "cdr_pct": 0.05}
	},

	# === ДАЧА ===
	{
		"id": "garden",
		"location": "dacha",
		"title": "Огород и теплица",
		"tag": "ЛЕЧЕНИЕ",
		"desc": "Свежие огурцы, помидоры и зелень прямо с грядки.",
		"effect": "+12% к лечению и +12 к макс. HP",
		"costs": [80, 170, 290, 440, 620],
		"build_sec": [45, 240, 720, 1800, 3600],
		"bonus": {"heal_pct": 0.12, "max_hp": 12.0}
	},
	{
		"id": "shed",
		"location": "dacha",
		"title": "Сарай с инструментом",
		"tag": "СКОРОСТЬ",
		"desc": "Валенки, тележка и крепкая дачная закалка.",
		"effect": "+7% скорости бега и +1.5 брони",
		"costs": [90, 190, 320, 480, 680],
		"build_sec": [60, 300, 900, 2100, 4200],
		"bonus": {"speed_pct": 0.07, "armor": 1.5}
	},
	{
		"id": "banya",
		"location": "dacha",
		"title": "Баня по-чёрному",
		"tag": "ЗАЩИТА",
		"desc": "Пар с берёзовым веником — хтонь зубами не возьмёт!",
		"effect": "+2.5 брони и +8% к лечению",
		"costs": [120, 240, 400, 600, 850],
		"build_sec": [90, 360, 1200, 2400, 4800],
		"bonus": {"armor": 2.5, "heal_pct": 0.08}
	},
	{
		"id": "cellar",
		"location": "dacha",
		"title": "Погреб с соленьями",
		"tag": "ТАКТИКА",
		"desc": "Стратегический запас на любой сезон и Сабес.",
		"effect": "+1 реролл (с 1 ур.) и +12% урона",
		"costs": [140, 280, 460, 680, 950],
		"build_sec": [120, 420, 1500, 3000, 5400],
		"bonus": {"dmg_pct": 0.12}
	}
]

static func get_building(building_id: String) -> Dictionary:
	for b in BUILDINGS:
		if String(b["id"]) == building_id:
			return b
	return {}

static func get_buildings_for(location_id: String) -> Array:
	var res: Array = []
	for b in BUILDINGS:
		if String(b["location"]) == location_id:
			res.append(b)
	return res

static func get_upgrade_cost(building_id: String, current_level: int) -> int:
	var b := get_building(building_id)
	var costs: Array = b.get("costs", [])
	if current_level < 0 or current_level >= costs.size():
		return -1
	return int(costs[current_level])

static func get_cat_extra_chests(cat_level: int) -> int:
	if cat_level >= 5:
		return 3
	if cat_level >= 3:
		return 2
	if cat_level >= 1:
		return 1
	return 0

static func compute_bonuses(levels: Dictionary) -> Dictionary:
	var out := {
		"max_hp": 0.0,
		"dmg_pct": 0.0,
		"speed_pct": 0.0,
		"cdr_pct": 0.0,
		"armor": 0.0,
		"pickup_pct": 0.0,
		"heal_pct": 0.0,
		"talony_pct": 0.0,
		"bonus_chests": 0,
		"bonus_rerolls": 0
	}
	for b in BUILDINGS:
		var bid := String(b["id"])
		var lv := int(levels.get(bid, 0))
		if lv <= 0:
			continue
		var bon: Dictionary = b.get("bonus", {})
		for k in bon.keys():
			out[k] = float(out[k]) + float(bon[k]) * float(lv)
		if bid == "cat_corner":
			out["bonus_chests"] = int(out["bonus_chests"]) + get_cat_extra_chests(lv)
		elif bid == "cellar" and lv >= 1:
			out["bonus_rerolls"] = int(out["bonus_rerolls"]) + 1
	out["cdr_pct"] = minf(0.35, float(out["cdr_pct"]))
	return out

static func get_total_levels(levels: Dictionary) -> int:
	var total := 0
	for b in BUILDINGS:
		total += int(levels.get(String(b["id"]), 0))
	return total

static func get_max_total_levels() -> int:
	return BUILDINGS.size() * MAX_LEVEL
