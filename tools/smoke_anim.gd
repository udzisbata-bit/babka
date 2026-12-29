#!/usr/bin/env godot
## Smoke-тест покадровых атак/смерти боссов и мини-копий: без редактора и без ручного прогона боя.
## Запуск: godot --headless --path . tools/smoke_anim.tscn --quit-after 8000
extends Node

var fails: int = 0

func chk(cond: bool, msg: String) -> void:
	if not cond:
		fails += 1
		print("  FAIL: ", msg)
	else:
		print("  ok: ", msg)

func wait_frames(world: GameWorld, n: int) -> void:
	for i in range(n):
		world._process(0.016)
		await get_tree().process_frame

func _ready() -> void:
	await get_tree().process_frame
	var world := GameWorld.new()
	world.stage_id = "courtyard"
	add_child(world)
	await get_tree().process_frame
	await get_tree().process_frame

	# 1) кадры лежат и грузятся
	for pair in [["leshiy_walk_", 8], ["leshiy_attack_", 6], ["leshiy_death_", 6], ["upyr_boss_walk_", 8], ["upyr_boss_attack_", 6], ["upyr_boss_death_", 6]]:
		var fr := SpriteCache.get_frames(String(pair[0]), int(pair[1]))
		chk(fr.size() == int(pair[1]), "%s -> %d кадров" % [pair[0], fr.size()])

	# 2) мини-копии: обычный враг, не босс, но со своей атакой и смертью
	for mid in ["upyr_small", "leshiy_small"]:
		var m: Enemy = world.spawn_enemy(mid, world.player.global_position + Vector2(60, 0), false)
		chk(not m.is_boss and m.ai_mode == "chase", "%s — обычный chase-враг" % mid)
		chk(m.attack_count == 6 and m.death_count == 6 and m.attack_prefix != "" and m.death_prefix != "", "%s подключил обе серии" % mid)
		chk(m.attack_len >= 0.4 and m.death_len >= 0.8, "%s окна: attack %.2f с, death %.2f с" % [mid, m.attack_len, m.death_len])
		chk(m.radius < 20.0 and m.sprite_scale < 3.0, "%s маленький: r=%.1f scale=%.1f" % [mid, m.radius, m.sprite_scale])

	# 3) стреляющий босс: взмах в момент залпа
	var boss: Enemy = world.spawn_enemy("upyr_boss", world.player.global_position + Vector2(320, 0), true)
	var n_spits: int = world.projectiles.size()
	var shot_attack := false
	for i in range(1200):
		boss.step_enemy(0.016, world.player.global_position, world)
		if world.projectiles.size() > n_spits:
			shot_attack = boss.attack_timer > 0.0
			break
		n_spits = world.projectiles.size()
	chk(shot_attack, "Упырь-Участковый махнул когтями вместе с залпом")

	# 4) таранящий босс: взмах синхронно с рывком
	var boss2: Enemy = world.spawn_enemy("leshiy", world.player.global_position + Vector2(300, 0), true)
	var charged := false
	for i in range(1200):
		boss2.step_enemy(0.016, world.player.global_position, world)
		if boss2.charge_timer > 0.0 and boss2.attack_timer > 0.0:
			charged = true
			break
	chk(charged, "Леший махнул вместе с тараном")

	# 5) контактный удар мини-копии
	var mini_e: Enemy = world.spawn_enemy("leshiy_small", world.player.global_position + Vector2(18, 0), false)
	var melee := false
	for i in range(300):
		mini_e.step_enemy(0.016, world.player.global_position, world)
		if mini_e.attack_timer > 0.0:
			melee = true
			break
	chk(melee, "Леший-малыш бьёт в упор (melee_anim = %.2f с)" % mini_e.melee_anim)

	# 6) смерть: труп живёт, не бьёт, не целируется, затем освобождается
	var victim: Enemy = world.spawn_enemy("upyr_small", world.player.global_position + Vector2(20, 0), false)
	var kills_before: int = world.kills
	victim.take_damage(victim.hp * 2.0, Vector2.RIGHT, 200.0)
	chk(victim.is_dying and victim.hp <= 0.0, "после добивания включён каскад смерти")
	chk(victim.death_timer > 0.5, "death_timer = %.2f с" % victim.death_timer)
	chk(world.kills == kills_before + 1, "зачёт/лут начислены сразу (kills = %d)" % world.kills)
	var dt_before := victim.death_timer
	for i in range(20):
		victim._process(0.016)
	victim.take_damage(50.0)
	chk(victim.death_timer < dt_before and victim.death_timer > 0.0, "труп не получает урон, каскад идёт дальше (%.2f)" % victim.death_timer)
	chk(world.find_nearest_enemy(victim.global_position, 500.0) != victim, "труп не является целью оружия")
	await wait_frames(world, 2)
	var in_list := false
	for e in world.enemies:
		if e == victim:
			in_list = true
	chk(not in_list, "труп исключён из боевого списка врагов на следующем шаге мира")
	await wait_frames(world, 25)
	chk(is_instance_valid(victim), "каскад ещё идёт через ~0.4 с")
	var guard := 0
	while guard < 300 and is_instance_valid(victim):
		guard += 1
		await get_tree().process_frame
	chk(not is_instance_valid(victim), "каскад доигран -> узел освобождён (+%d кадров)" % guard)

	# 7) победа: экран держим, камеру ведём на босса
	var boss3: Enemy = world.spawn_enemy("upyr_boss", world.player.global_position + Vector2(700, 0), true)
	world.state = GameWorld.State.PLAYING
	boss3.take_damage(boss3.hp * 2.0)
	chk(world.state == GameWorld.State.VICTORY, "смерть босса -> VICTORY")
	chk(world._victory_ui_t > 0.0, "экран победы отложен на %.2f с" % world._victory_ui_t)
	var anchor: Vector2 = world.camera_anchor()
	chk(anchor.distance_to(boss3.global_position) < anchor.distance_to(world.player.global_position) + 1.0, "камера сместилась к падающему боссу")
	await wait_frames(world, 90)
	chk(world._victory_ui_t <= 0.0, "таймер победы истёк (%.2f)" % world._victory_ui_t)
	var guard2 := 0
	while guard2 < 400 and is_instance_valid(boss3):
		guard2 += 1
		await get_tree().process_frame
	chk(not is_instance_valid(boss3), "босс освобождён после каскада (+%d кадров)" % guard2)

	print("SMOKE: %s (%d проблем)" % ["OK" if fails == 0 else "FAIL", fails])
	get_tree().quit(0 if fails == 0 else 1)
