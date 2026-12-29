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
var base_jobs: Dictionary = {}   # id -> unix-время окончания стройки
var base_bank: Dictionary = {}   # id -> накопленные, но не забранные талоны
var base_last: Dictionary = {}   # id -> unix-время последнего подсчёта дохода
var selected_hero: String = "zina"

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

# ================= Коммуналка: доход и стройка =================

## Досчитывает доход до момента until (не больше INCOME_CAP_HOURS часов в копилке).
func _accrue(id: String, until: float) -> void:
	var rate := float(BaseData.ENDLESS[id]["income"]) * float(get_base_level(id))
	var last := float(base_last.get(id, until))
	var bank := float(base_bank.get(id, 0.0)) + rate * maxf(0.0, until - last) / 3600.0
	base_bank[id] = minf(bank, rate * BaseData.INCOME_CAP_HOURS)
	base_last[id] = maxf(last, until)

## Вызывается экраном базы: копит доход и завершает готовые стройки.
func tick_base() -> void:
	var now := Time.get_unix_time_from_system()
	var finished := false
	for id in BaseData.ENDLESS.keys():
		if base_jobs.has(id) and now >= float(base_jobs[id]):
			_accrue(id, float(base_jobs[id]))
			base_levels[id] = get_base_level(id) + 1
			base_jobs.erase(id)
			finished = true
		_accrue(id, now)
	if finished:
		save_game()
		changed.emit()

func start_build(id: String) -> bool:
	tick_base()
	var cost := get_base_upgrade_cost(id)
	if base_jobs.has(id) or cost <= 0 or talony < cost:
		return false
	talony -= cost
	var sec := BaseData.get_build_seconds(get_base_level(id) + 1)
	base_jobs[id] = Time.get_unix_time_from_system() + sec
	tick_base()
	save_game()
	changed.emit()
	return true

func get_build_left(id: String) -> int:
	return maxi(0, int(ceil(float(base_jobs.get(id, 0.0)) - Time.get_unix_time_from_system())))

func get_pending_income(id: String) -> int:
	return int(float(base_bank.get(id, 0.0)))

func collect_income(id: String) -> int:
	tick_base()
	var sum := get_pending_income(id)
	if sum <= 0:
		return 0
	base_bank[id] = float(base_bank[id]) - sum
	add_talony(sum)
	save_game()
	return sum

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
		"base_rank": base_rank,
		"base_jobs": base_jobs,
		"base_bank": base_bank,
		"base_last": base_last,
		"selected_hero": selected_hero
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
	base_jobs = data.get("base_jobs", {})
	base_bank = data.get("base_bank", {})
	base_last = data.get("base_last", {})
	selected_hero = String(data.get("selected_hero", "zina"))
	# старое сохранение, где дача/комнаты уже были построены до системы рангов
	if base_rank < 2:
		for bid in BaseData.MIN_RANK.keys():
			if int(base_levels.get(bid, 0)) > 0:
				base_rank = maxi(base_rank, int(BaseData.MIN_RANK[bid]))

static func format_time(sec: float) -> String:
	var total := maxi(0, int(sec))
	return "%02d:%02d" % [total / 60, total % 60]
