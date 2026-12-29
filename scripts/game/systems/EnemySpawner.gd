class_name EnemySpawner
extends RefCounted

## Спавнер волн, динамическая эскалация «ХТОНЬ», набеги, врата x2/x3 и боссы этапов.

var current_wave: int = 1
var spawn_timer: float = 0.5
var surge_timer: float = 40.0
var surge_active_timer: float = 0.0
var boss_spawned: bool = false
var boss_defeated: bool = false
var endless_mode: bool = false
var mid_index: int = 0
var warning_active: bool = false

const WARNING_TIME := 5.0

func get_threat_multiplier(elapsed: float, level: int, kills: int) -> float:
	var time_threat := (elapsed / 42.0) * 0.34 + pow(elapsed / 120.0, 1.32) * 0.45
	var level_threat := float(level - 1) * 0.16
	var meta_threat := float(GameState.get_total_meta_levels()) * 0.08
	var base_threat := float(GameState.get_base_total_level()) * 0.03
	var day_threat := float(maxi(0, GameState.story_day - 1)) * 0.30
	var kill_threat := minf(1.25, float(kills) * 0.0032)
	return 1.0 + time_threat + level_threat + meta_threat + base_threat + day_threat + kill_threat

func update(delta: float, world: GameWorld) -> void:
	var cfg := world.stage_cfg
	var threat := world.get_threat_multiplier()
	_check_wave_banner(world)

	# Периодический «НАБЕГ ХТОНИ» каждые 40 секунд
	if surge_active_timer > 0.0:
		surge_active_timer = maxf(0.0, surge_active_timer - delta)
	surge_timer -= delta
	if surge_timer <= 0.0:
		surge_timer = 40.0
		surge_active_timer = 8.0
		_trigger_chton_surge(world, threat)

	_update_mid_bosses(world)
	_update_boss_warning(world)

	# Спавн босса этапа (по времени в арене или по дистанции на дорожке)
	if not boss_spawned and not endless_mode:
		var boss_id := String(cfg.get("boss_id", ""))
		var boss_time := float(cfg.get("boss_time", 0.0))
		var target_dist := float(cfg.get("target_distance", 0.0))
		var trigger_boss := (boss_time > 0.0 and world.elapsed >= boss_time) or (target_dist > 0.0 and world.stage_mode.distance >= target_dist)
		if boss_id != "" and trigger_boss:
			boss_spawned = true
			warning_active = false
			AudioSynth.set_context("boss", world.stage_id)
			world.hud.show_wave_banner("ВНИМАНИЕ: БОСС — %s!" % String(GameData.get_enemy(boss_id).get("name", boss_id)).to_upper())
			world.spawn_enemy(boss_id, world.stage_mode.get_spawn_pos(world.player.global_position, world.get_viewport_size(), GameWorld.CAMERA_ZOOM, true), true)

	# Обычный спавнер монстров
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return

	var cap := mini(GameWorld.CAP_MAX_ENEMIES, GameWorld.BASE_MAX_ENEMIES + int(threat * 14.0))
	var active_count := 0
	for e in world.enemies:
		if is_instance_valid(e):
			active_count += 1

	var surge_factor := 0.62 if surge_active_timer > 0.0 else 1.0
	spawn_timer = maxf(0.18, (1.38 / (1.0 + (threat - 1.0) * 0.52)) * surge_factor)
	if active_count >= cap:
		return

	var batch := mini(7, 1 + int((threat - 1.0) * 1.15) + (1 if surge_active_timer > 0.0 else 0))
	var pool: Array = cfg.get("enemy_pool", ["upyr", "chert", "kikimora"])
	for i in range(batch):
		if active_count >= cap:
			break
		var pos := world.stage_mode.get_spawn_pos(world.player.global_position, world.get_viewport_size(), GameWorld.CAMERA_ZOOM)
		var etype := _pick_enemy_type(pool, world.elapsed, threat)
		var elite := world.elapsed > 30.0 and randf() < clampf(0.03 + (threat - 1.0) * 0.065, 0.03, 0.30)
		world.spawn_enemy(etype, pos, elite)
		active_count += 1

## Время появления следующего босса по таймеру (или -1, если таких больше нет).
func _next_boss_time(cfg: Dictionary) -> float:
	if endless_mode or boss_spawned:
		return -1.0
	var mids: Array = cfg.get("mid_bosses", [])
	if mid_index < mids.size():
		return float(mids[mid_index]["time"])
	var t := float(cfg.get("boss_time", 0.0))
	return t if t > 0.0 else -1.0

func _update_boss_warning(world: GameWorld) -> void:
	if endless_mode or boss_spawned:
		return

	var progress := -1.0
	var t := _next_boss_time(world.stage_cfg)
	if t >= 0.0:
		var left := t - world.elapsed
		if left > 0.0 and left <= WARNING_TIME:
			progress = 1.0 - clampf(left / WARNING_TIME, 0.0, 1.0)
	else:
		## На беговом этапе босс появляется по дистанции, а не по таймеру.
		## 200 игровых единиц — примерно пять секунд до встречи при штатной скорости.
		var target_dist := float(world.stage_cfg.get("target_distance", 0.0))
		var warning_dist := float(world.stage_cfg.get("boss_warning_distance", 200.0))
		var dist_left := target_dist - world.stage_mode.distance
		if target_dist > 0.0 and dist_left > 0.0 and dist_left <= warning_dist:
			progress = 1.0 - clampf(dist_left / warning_dist, 0.0, 1.0)

	if progress < 0.0:
		return
	if not warning_active:
		warning_active = true
		AudioSynth.set_context("warning", world.stage_id)
		world.hud.show_wave_banner("БОСС ПРИБЛИЖАЕТСЯ...")
	## Лёгкая тряска нарастает по мере приближения босса.
	var power := lerpf(1.2, 3.5, progress)
	world.fx.shake_strength = maxf(world.fx.shake_strength, power)

func _update_mid_bosses(world: GameWorld) -> void:
	var mids: Array = world.stage_cfg.get("mid_bosses", [])
	if endless_mode or boss_spawned or mid_index >= mids.size():
		return
	var info: Dictionary = mids[mid_index]
	if world.elapsed < float(info["time"]):
		return
	mid_index += 1
	warning_active = false
	var boss_id := String(info["id"])
	AudioSynth.set_context("boss", world.stage_id)
	world.hud.show_wave_banner("ВНИМАНИЕ: БОСС — %s!" % String(GameData.get_enemy(boss_id).get("name", boss_id)).to_upper())
	var pos := world.stage_mode.get_spawn_pos(world.player.global_position, world.get_viewport_size(), GameWorld.CAMERA_ZOOM, true)
	var boss := world.spawn_enemy(boss_id, pos, true)
	boss.set_meta("mid_boss", true)
	boss.max_hp *= float(info.get("hp_mult", 0.4))
	boss.hp = boss.max_hp
	world.add_screen_shake(10.0)

func _check_wave_banner(world: GameWorld) -> void:
	var new_wave := 1 + int(world.elapsed / 40.0)
	if new_wave <= current_wave:
		return
	current_wave = new_wave
	var banners: Array = world.stage_cfg.get("wave_banners", [])
	var msg := ""
	if new_wave < banners.size():
		msg = String(banners[new_wave])
	else:
		msg = "ВОЛНА %d: БЕСКОНЕЧНАЯ ХТОНЬ УСИЛИВАЕТСЯ!" % new_wave
	if new_wave == 3 and not boss_spawned and world.stage_id == "courtyard":
		AudioSynth.set_context("stage_alt", world.stage_id)
	if msg != "":
		world.hud.show_wave_banner(msg)

func _trigger_chton_surge(world: GameWorld, threat: float) -> void:
	var extra_elites := mini(3, 1 + int(threat / 2.2))
	world.hud.show_wave_banner("НАБЕГ ХТОНИ! НЕЧИСТЬ СТАЛА ЗЛЕЕ (x%.1f)!" % threat)
	var pool: Array = world.stage_cfg.get("enemy_pool", ["upyr", "chert", "kikimora"])
	for i in range(extra_elites):
		var pos := world.stage_mode.get_spawn_pos(world.player.global_position, world.get_viewport_size(), GameWorld.CAMERA_ZOOM, i == 0)
		world.spawn_enemy(String(pool[i % pool.size()]), pos, true)
	## Набеги приводят мини-копию босса этапа — она всегда в пуле и сразу видна в толпе.
	var mini_id := String(world.stage_cfg.get("mini_boss_id", ""))
	if mini_id != "" and pool.has(mini_id):
		var mpos := world.stage_mode.get_spawn_pos(world.player.global_position, world.get_viewport_size(), GameWorld.CAMERA_ZOOM, true)
		world.spawn_enemy(mini_id, mpos, false)

func _pick_enemy_type(pool: Array, elapsed: float, threat: float) -> String:
	if pool.is_empty():
		return "upyr"
	var roll := randf()
	## Редкая «мелочь с характером»: мини-копии боссов с той же покадровой атакой и смертью.
	if pool.has("upyr_small") and elapsed > 45.0 and roll < minf(0.11, 0.05 + threat * 0.014):
		return "upyr_small"
	if pool.has("leshiy_small") and elapsed > 32.0 and roll < minf(0.13, 0.06 + threat * 0.016):
		return "leshiy_small"
	if pool.has("kikimora") and elapsed > 35.0 and roll < minf(0.32, 0.18 + threat * 0.04):
		return "kikimora"
	if pool.has("chert") and roll < minf(0.62, 0.42 + threat * 0.06):
		return "chert"
	return String(pool[0])
