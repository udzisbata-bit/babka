extends Node

## Глобальное состояние, сохранение прогресса, талоны, дни цикла, база (Квартира/Дача), ачивки и открытые этапы.

signal changed
signal achievement_unlocked(ach_id: String, title: String, reward: int)

const SAVE_PATH := "user://poslednyaya_pyatiletka_save.json"

var talony: int = 0
var gold_talony: int = 10
var best_time: float = 0.0
var best_kills: int = 0
var total_runs: int = 0
var total_glasses: int = 0
var total_chests: int = 0
var story_day: int = 1
var max_day_reached: int = 1

var vip_no_ads: bool = false
var music_enabled: bool = true
var music_track: String = "auto"
var sfx_enabled: bool = true

var unlocked_achievements: Dictionary = {}
var unlocked_stages: Dictionary = {"courtyard": true}

var meta_upgrades: Dictionary = {
	"hp": 0,
	"dmg": 0,
	"spd": 0,
	"armor": 0,
	"greed": 0,
	"revive": 0
}

var base_levels: Dictionary = {
	"kitchen": 1
}
## Ранг жилплощади: 0 = коммуналка, 1 = своя квартира, 2 = дача (BaseData.RANKS).
var base_rank: int = 0

func _ready() -> void:
	load_game()

func advance_story_day() -> void:
	story_day += 1
	max_day_reached = maxi(max_day_reached, story_day)
	save_game()
	changed.emit()

func get_base_level(building_id: String) -> int:
	return int(base_levels.get(building_id, 0))

func get_base_upgrade_cost(building_id: String, current_level: int = -1) -> int:
	if current_level < 0:
		current_level = get_base_level(building_id)
	return BaseData.get_upgrade_cost(building_id, current_level)

func can_upgrade_base(building_id: String) -> bool:
	var cost := get_base_upgrade_cost(building_id)
	return cost > 0 and talony >= cost

func upgrade_base(building_id: String) -> bool:
	if not is_building_unlocked(building_id):
		return false
	var cost := get_base_upgrade_cost(building_id)
	if cost <= 0 or talony < cost:
		return false
	talony -= cost
	base_levels[building_id] = get_base_level(building_id) + 1
	save_game()
	changed.emit()
	return true

func get_base_bonuses() -> Dictionary:
	return BaseData.compute_bonuses(base_levels, base_rank)

func get_base_total_level() -> int:
	return BaseData.get_total_levels(base_levels)

func get_base_max_level() -> int:
	return BaseData.get_max_total_levels(base_rank)

# ---------- Ранги: коммуналка → своя квартира → дача ----------

func get_rank_title() -> String:
	return BaseData.get_rank_title(base_rank)

func is_building_unlocked(building_id: String) -> bool:
	return BaseData.is_building_available(building_id, base_rank)

func get_next_rank() -> Dictionary:
	return BaseData.get_next_rank(base_rank)

func get_next_rank_cost() -> int:
	return int(get_next_rank().get("cost", 0))

func can_buy_next_rank() -> bool:
	var nxt := get_next_rank()
	return not nxt.is_empty() and talony >= int(nxt.get("cost", 0))

func buy_next_rank() -> bool:
	var nxt := get_next_rank()
	if nxt.is_empty():
		return false
	var cost := int(nxt.get("cost", 0))
	if talony < cost:
		return false
	talony -= cost
	base_rank = clampi(base_rank + 1, 0, BaseData.get_max_rank())
	save_game()
	changed.emit()
	return true

func unlock_achievement(ach_id: String) -> bool:
	if bool(unlocked_achievements.get(ach_id, false)):
		return false
	for a in GameData.ACHIEVEMENTS:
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
	for a in GameData.ACHIEVEMENTS:
		if is_achievement_unlocked(String(a["id"])):
			cnt += 1
	return cnt

func is_stage_unlocked(stage_id: String) -> bool:
	return stage_id == "courtyard" or bool(unlocked_stages.get(stage_id, false))

func unlock_stage(stage_id: String) -> void:
	if stage_id == "" or is_stage_unlocked(stage_id):
		return
	unlocked_stages[stage_id] = true
	save_game()
	changed.emit()

func get_meta_level(key: String) -> int:
	return int(meta_upgrades.get(key, 0))

func get_total_meta_levels() -> int:
	var total := 0
	for k in meta_upgrades.keys():
		total += int(meta_upgrades[k])
	return total

func buy_meta_upgrade(key: String, cost: int, max_level: int) -> bool:
	var cur := get_meta_level(key)
	if cur >= max_level or talony < cost:
		return false
	talony -= cost
	meta_upgrades[key] = cur + 1
	save_game()
	changed.emit()
	return true

func reset_meta_upgrades() -> int:
	var refund := ShopConfig.get_total_spent()
	if refund <= 0:
		return 0
	for k in meta_upgrades.keys():
		meta_upgrades[k] = 0
	talony += refund
	save_game()
	changed.emit()
	return refund

func get_talon_bonus_mult() -> float:
	var base_b := get_base_bonuses()
	return 1.0 + float(get_meta_level("greed")) * 0.12 + float(base_b.get("talony_pct", 0.0))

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
	best_time = maxf(best_time, survived_sec)
	best_kills = maxi(best_kills, kills)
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

func set_music_track(track_id: String) -> void:
	music_track = track_id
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
		"story_day": story_day,
		"max_day_reached": max_day_reached,
		"vip_no_ads": vip_no_ads,
		"music_enabled": music_enabled,
		"music_track": music_track,
		"sfx_enabled": sfx_enabled,
		"unlocked_achievements": unlocked_achievements,
		"unlocked_stages": unlocked_stages,
		"meta_upgrades": meta_upgrades,
		"base_levels": base_levels,
		"base_rank": base_rank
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
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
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
	story_day = maxi(1, int(data.get("story_day", 1)))
	max_day_reached = maxi(story_day, int(data.get("max_day_reached", 1)))
	vip_no_ads = bool(data.get("vip_no_ads", false))
	music_enabled = bool(data.get("music_enabled", true))
	music_track = String(data.get("music_track", "auto"))
	sfx_enabled = bool(data.get("sfx_enabled", true))
	if typeof(data.get("unlocked_achievements")) == TYPE_DICTIONARY:
		unlocked_achievements = (data["unlocked_achievements"] as Dictionary).duplicate()
	if typeof(data.get("unlocked_stages")) == TYPE_DICTIONARY:
		unlocked_stages.merge(data["unlocked_stages"], true)
	if typeof(data.get("meta_upgrades")) == TYPE_DICTIONARY:
		for k in (data["meta_upgrades"] as Dictionary).keys():
			meta_upgrades[k] = int(data["meta_upgrades"][k])
	if typeof(data.get("base_levels")) == TYPE_DICTIONARY:
		for k in (data["base_levels"] as Dictionary).keys():
			base_levels[k] = int(data["base_levels"][k])
	base_rank = clampi(int(data.get("base_rank", 0)), 0, BaseData.get_max_rank())
	# старое сохранение, где дача/комнаты уже были построены до системы рангов
	if base_rank < 2:
		for bid in BaseData.MIN_RANK.keys():
			if int(base_levels.get(bid, 0)) > 0:
				base_rank = maxi(base_rank, int(BaseData.MIN_RANK[bid]))

static func format_time(sec: float) -> String:
	var total := maxi(0, int(sec))
	return "%02d:%02d" % [total / 60, total % 60]
