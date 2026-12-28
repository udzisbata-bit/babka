class_name UpgradeSystem
extends RefCounted

## Система опыта, уровней, генерации 3 карточек улучшений и реролла.

var level: int = 1
var xp: int = 0
var xp_needed: int = 30
var free_rerolls: int = 1
var ad_reroll_used: bool = false

func gain_xp(amount: int, world: GameWorld) -> void:
	xp += amount
	if xp < xp_needed:
		return
	xp -= xp_needed
	level += 1
	xp_needed = int(round(30.0 + float(level - 1) * 22.0 + pow(float(level - 1), 1.35) * 6.0))
	if level >= 10:
		GameState.unlock_achievement("level_10")
	open_level_up(world)

func open_level_up(world: GameWorld) -> void:
	world.state = GameWorld.State.LEVEL_UP
	world.joystick.reset_stick()
	AudioSynth.play_sfx("levelup", 0.02, 0.0)
	world.level_up_ui.show_choices(level, roll_cards(world), free_rerolls, not ad_reroll_used)

func roll_cards(world: GameWorld) -> Array:
	var allowed: Array = world.stage_cfg.get("allowed_weapons", [])
	var catalog := GameData.get_upgrade_catalog(allowed)
	var pool: Array = []
	for id in catalog.keys():
		var info: Dictionary = catalog[id]
		var kind := String(info["kind"])
		var cur_lv := int((world.player.weapon_levels if kind == "weapon" else world.player.passive_levels).get(id, 0))
		var max_lv := int(info.get("max_level", 6 if kind == "weapon" else 5))
		if cur_lv >= max_lv:
			continue
		pool.append({
			"id": String(id),
			"kind": kind,
			"title": String(info["title"]),
			"tag": String(info["tag"]),
			"color": info["color"],
			"desc": String(info["desc"]),
			"level_text": ("НОВОЕ!" if cur_lv == 0 else "УР. %d → %d" % [cur_lv, cur_lv + 1])
		})
	pool.shuffle()
	return pool.slice(0, mini(3, pool.size()))

func apply_choice(id: String, kind: String, world: GameWorld) -> void:
	world.player.apply_upgrade(id, kind)
	var all_ok := true
	for wk in GameData.get_standard_weapon_ids():
		if int(world.player.weapon_levels.get(wk, 0)) <= 0:
			all_ok = false
			break
	if all_ok:
		GameState.unlock_achievement("full_arsenal")
	world.level_up_ui.visible = false
	world.state = GameWorld.State.PLAYING
