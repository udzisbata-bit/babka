class_name BaseData
extends RefCounted

## Мета-база Бабки Зины в стиле Clash of Clans: две локации (Квартира и Дача),
## постройки с уровнями и пассивными боевыми/экономическими бонусами.
## Поле build_sec заложено как заделка под будущие таймеры стройки (сейчас постройка мгновенная).

const MAX_LEVEL := 5

## Коммуналка: постройки без потолка уровней, с доходом и стройкой по времени.
## base_cost — цена 1-го уровня, дальше x COST_GROWTH; income — талонов в час за уровень.
const ENDLESS := {
	"kitchen": {"base_cost": 40.0, "income": 4.0, "perk": "Уровень 5: пирожок раз за забег лечит 40% HP"},
	"stash": {"base_cost": 50.0, "income": 6.0, "perk": "Уровень 5: банка бьёт по нечисти в начале боя"}
}
const COST_GROWTH := 1.5
const INCOME_CAP_HOURS := 8.0
const PERK_LEVEL := 5

## Секунды стройки до уровня target_level: 1-2 сразу, дальше 1, 2, 4... минут, максимум 4 часа.
static func get_build_seconds(target_level: int) -> int:
	if target_level <= 2:
		return 0
	return int(minf(60.0 * pow(2.0, target_level - 3), 14400.0))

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

## Ранги жилплощади — прогрессия «как в кликерах»: сначала угол в коммуналке,
## потом выкуп своей квартиры, и только потом — очень дорогая дача.
const RANKS := [
	{
		"id": "communal", "title": "КОММУНАЛКА", "cost": 0,
		"note": "Уголок у соседей-упырей: кухня и кладовка с закатками.",
		"bonus": {}
	},
	{
		"id": "apartment", "title": "СВОЯ КВАРТИРА", "cost": 1500,
		"note": "Выкупишь комнаты у хтони — откроются лежанка Барсика, телевизор «Рубин» и ковёр.",
		"bonus": {"max_hp": 25.0, "dmg_pct": 0.04, "talony_pct": 0.10}
	},
	{
		"id": "dacha", "title": "ДАЧА НА 6 СОТКАХ", "cost": 12000,
		"note": "Свой дом, огород, баня и погреб. Цена кусается — зато хтонь там не живёт.",
		"bonus": {"max_hp": 20.0, "dmg_pct": 0.10, "heal_pct": 0.08}
	}
]

## Минимальный ранг, на котором постройка вообще доступна.
const MIN_RANK := {
	"kitchen": 0, "stash": 0, "cat_corner": 1, "tv_set": 1,
	"garden": 2, "shed": 2, "banya": 2, "cellar": 2
}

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
		"costs": [90, 170, 280, 440, 660],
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
		"costs": [110, 210, 350, 540, 800],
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
		"costs": [420, 780, 1400, 2400, 4000],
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
		"costs": [500, 900, 1600, 2700, 4500],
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
		"costs": [680, 1200, 2100, 3600, 6000],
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
		"costs": [850, 1500, 2700, 4600, 7800],
		"build_sec": [120, 420, 1500, 3000, 5400],
		"bonus": {"dmg_pct": 0.12}
	}
]

# ================= РАНГИ: коммуналка → своя квартира → дача =================

static func get_max_rank() -> int:
	return RANKS.size() - 1

static func get_rank(rank: int) -> Dictionary:
	return RANKS[clampi(rank, 0, RANKS.size() - 1)]

static func get_rank_title(rank: int) -> String:
	return String(get_rank(rank).get("title", "КОММУНАЛКА"))

## Ранг, который можно купить следующим; {} — если дальше расти некуда.
static func get_next_rank(rank: int) -> Dictionary:
	if rank >= RANKS.size() - 1:
		return {}
	return RANKS[rank + 1]

## Кумулятивный бонус за купленные ранги (поверх бонусов построек).
static func compute_rank_bonuses(rank: int) -> Dictionary:
	var out := {}
	for i in range(1, clampi(rank + 1, 0, RANKS.size())):
		var bon: Dictionary = RANKS[i].get("bonus", {})
		for k in bon.keys():
			out[k] = float(out.get(k, 0.0)) + float(bon[k])
	return out

static func is_building_available(building_id: String, rank: int) -> bool:
	return int(MIN_RANK.get(building_id, 0)) <= rank

## Какой ранг нужен, чтобы открыть постройку (для подсказки в UI).
static func get_required_rank_title(building_id: String) -> String:
	return get_rank_title(int(MIN_RANK.get(building_id, 0)))

static func get_building(building_id: String) -> Dictionary:
	for b in BUILDINGS:
		if String(b["id"]) == building_id:
			return b
	return {}

static func get_upgrade_cost(building_id: String, current_level: int) -> int:
	if ENDLESS.has(building_id):
		return int(round(float(ENDLESS[building_id]["base_cost"]) * pow(COST_GROWTH, maxi(current_level, 0))))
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

static func compute_bonuses(levels: Dictionary, rank: int = 0) -> Dictionary:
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
			# HP растёт без потолка, остальное у бесконечных построек — до 10-го уровня.
			var eff := mini(lv, 10) if (ENDLESS.has(bid) and k != "max_hp") else lv
			out[k] = float(out[k]) + float(bon[k]) * float(eff)
		if bid == "cat_corner":
			out["bonus_chests"] = int(out["bonus_chests"]) + get_cat_extra_chests(lv)
		elif bid == "cellar" and lv >= 1:
			out["bonus_rerolls"] = int(out["bonus_rerolls"]) + 1
	out["cdr_pct"] = minf(0.35, float(out["cdr_pct"]))
	# Бонусы за купленные ранги (своя квартира, дача) — начисляются поверх построек
	var rb := compute_rank_bonuses(rank)
	for k in rb.keys():
		out[k] = float(out.get(k, 0.0)) + float(rb[k])
	return out

static func get_total_levels(levels: Dictionary) -> int:
	var total := 0
	for b in BUILDINGS:
		total += mini(int(levels.get(String(b["id"]), 0)), MAX_LEVEL)
	return total

static func get_max_total_levels(rank: int = 99) -> int:
	var cnt := 0
	for b in BUILDINGS:
		if is_building_available(String(b["id"]), rank):
			cnt += 1
	return cnt * MAX_LEVEL

## Список построек локации с пометкой available — для UI (закрытые показываем серыми).
static func get_buildings_for(location_id: String, rank: int = 99) -> Array:
	var res: Array = []
	for b in BUILDINGS:
		if String(b["location"]) != location_id:
			continue
		var copy: Dictionary = b.duplicate(true)
		copy["available"] = is_building_available(String(b["id"]), rank)
		copy["required_rank"] = int(MIN_RANK.get(String(b["id"]), 0))
		res.append(copy)
	res.sort_custom(func(a, c): return bool(a["available"]) and not bool(c["available"]))
	return res
