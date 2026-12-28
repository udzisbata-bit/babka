extends Node

signal changed
signal achievement_unlocked(ach_id: String, title: String, reward: int)

const SAVE_PATH := "user://poslednyaya_pyatiletka_save.json"

const ACHIEVEMENTS := [
	{"id": "first_blood", "title": "Первая кровь", "desc": "Победить 10 нечисти за один бой", "reward": 25},
	{"id": "yard_cleaner", "title": "Зачистка двора", "desc": "Победить 100 нечисти за один бой", "reward": 55},
	{"id": "glasses_hunter", "title": "Очковшкин клад", "desc": "Найти 3 пары очков на карте", "reward": 45},
	{"id": "chest_breaker", "title": "Гроза гаражей", "desc": "Разбить 5 ящиков или сундуков", "reward": 45},
	{"id": "survivor_3m", "title": "Ветеран двора", "desc": "Продержаться 3 минуты в бою", "reward": 65},
	{"id": "full_arsenal", "title": "Полный комплект", "desc": "Собрать все 4 оружия за один бой", "reward": 40},
	{"id": "level_10", "title": "Пятилетка за 3 года", "desc": "Достичь 10-го уровня Бабы Зины", "reward": 80},
	{"id": "revived_fury", "title": "Живучая бабка", "desc": "Воскреснуть в разгар боя", "reward": 30}
]

var talony: int = 0
var gold_talony: int = 10
var best_time: float = 0.0
var best_kills: int = 0
var total_runs: int = 0
var total_glasses: int = 0
var total_chests: int = 0

var vip_no_ads: bool = false
var music_enabled: bool = true
var sfx_enabled: bool = true

var unlocked_achievements: Dictionary = {}

var meta_upgrades: Dictionary = {
	"hp": 0,
	"dmg": 0,
	"spd": 0,
	"armor": 0,
	"greed": 0,
	"revive": 0
}

func _ready() -> void:
	load_game()

func unlock_achievement(ach_id: String) -> bool:
	if bool(unlocked_achievements.get(ach_id, false)):
		return false
	for a in ACHIEVEMENTS:
		if String(a["id"]) == ach_id:
			unlocked_achievements[ach_id] = true
			var reward: int = int(a["reward"])
			talony += reward
			save_game()
			changed.emit()
			achievement_unlocked.emit(ach_id, String(a["title"]), reward)
			return true
	return false

func is_achievement_unlocked(ach_id: String) -> bool:
	return bool(unlocked_achievements.get(ach_id, false))

func get_unlocked_count() -> int:
	var cnt := 0
	for a in ACHIEVEMENTS:
		if is_achievement_unlocked(String(a["id"])):
			cnt += 1
	return cnt

func get_meta_level(key: String) -> int:
	return int(meta_upgrades.get(key, 0))

func get_total_meta_levels() -> int:
	var total := 0
	for k in meta_upgrades.keys():
		total += int(meta_upgrades[k])
	return total

func buy_meta_upgrade(key: String, cost: int, max_level: int) -> bool:
	var cur: int = get_meta_level(key)
	if cur >= max_level:
		return false
	if talony < cost:
		return false
	talony -= cost
	meta_upgrades[key] = cur + 1
	save_game()
	changed.emit()
	return true

func reset_meta_upgrades() -> int:
	var refund: int = ShopConfig.get_total_spent()
	if refund <= 0:
		return 0
	for k in meta_upgrades.keys():
		meta_upgrades[k] = 0
	talony += refund
	save_game()
	changed.emit()
	return refund

func get_talon_bonus_mult() -> float:
	return 1.0 + float(get_meta_level("greed")) * 0.12

func add_talony(amount: int) -> void:
	talony = maxi(0, talony + amount)
	save_game()
	changed.emit()

func spend_talony(amount: int) -> bool:
	if talony < amount:
		return false
	talony -= amount
	save_game()
	changed.emit()
	return true

func add_gold_talony(amount: int) -> void:
	gold_talony = maxi(0, gold_talony + amount)
	save_game()
	changed.emit()

func spend_gold_talony(amount: int) -> bool:
	if gold_talony < amount:
		return false
	gold_talony -= amount
	save_game()
	changed.emit()
	return true

func record_run(survived_sec: float, kills: int) -> void:
	total_runs += 1
	if survived_sec > best_time:
		best_time = survived_sec
	if kills > best_kills:
		best_kills = kills
	save_game()
	changed.emit()

func set_vip_no_ads(enabled: bool) -> void:
	vip_no_ads = enabled
	save_game()
	changed.emit()

func set_music_enabled(enabled: bool) -> void:
	music_enabled = enabled
	save_game()
	changed.emit()

func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled
	save_game()
	changed.emit()

func save_game() -> void:
	var data := {
		"talony": talony,
		"gold_talony": gold_talony,
		"best_time": best_time,
		"best_kills": best_kills,
		"total_runs": total_runs,
		"total_glasses": total_glasses,
		"total_chests": total_chests,
		"vip_no_ads": vip_no_ads,
		"music_enabled": music_enabled,
		"sfx_enabled": sfx_enabled,
		"unlocked_achievements": unlocked_achievements,
		"meta_upgrades": meta_upgrades
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	talony = int(data.get("talony", 0))
	gold_talony = int(data.get("gold_talony", 10))
	best_time = float(data.get("best_time", 0.0))
	best_kills = int(data.get("best_kills", 0))
	total_runs = int(data.get("total_runs", 0))
	total_glasses = int(data.get("total_glasses", 0))
	total_chests = int(data.get("total_chests", 0))
	vip_no_ads = bool(data.get("vip_no_ads", false))
	music_enabled = bool(data.get("music_enabled", true))
	sfx_enabled = bool(data.get("sfx_enabled", true))
	var saved_ach = data.get("unlocked_achievements", {})
	if typeof(saved_ach) == TYPE_DICTIONARY:
		unlocked_achievements = saved_ach.duplicate()
	var saved_meta = data.get("meta_upgrades", {})
	if typeof(saved_meta) == TYPE_DICTIONARY:
		for k in saved_meta.keys():
			meta_upgrades[k] = int(saved_meta[k])

static func format_time(sec: float) -> String:
	var total := maxi(0, int(sec))
	var mins := total / 60
	var secs := total % 60
	return "%02d:%02d" % [mins, secs]
