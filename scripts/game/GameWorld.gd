class_name GameWorld
extends Node2D

## Основная боевая сцена — Уровень 1: «Двор между панельками» (v0.2.0).
## Камера приближена (1.28x), добавлены разрушаемые сундуки, баффы, Очковшки и ачивки.

signal exit_to_menu

enum State { PLAYING, LEVEL_UP, PAUSED, GAME_OVER }

const BASE_MAX_ENEMIES := 65
const CAP_MAX_ENEMIES := 135
const MAX_REVIVES := 2
const CAMERA_ZOOM := 1.28

var state: State = State.PLAYING
var elapsed: float = 0.0
var kills: int = 0
var run_talony: int = 0
var doubled_talony: bool = false
var revives_used: int = 0
var max_revives_run: int = MAX_REVIVES
var chests_broken_run: int = 0

var level: int = 1
var xp: int = 0
var xp_needed: int = 30
var free_rerolls: int = 1
var ad_reroll_used: bool = false

var current_wave: int = 1
var spawn_timer: float = 0.5
var surge_timer: float = 40.0
var surge_active_timer: float = 0.0
var chest_spawn_timer: float = 9.0
var powerup_timer: float = 15.0
var glasses_timer: float = 18.0

var shake_strength: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO

var courtyard: CourtyardBg
var player: PlayerBabka
var camera: Camera2D
var fx_layer: Node2D
var enemies: Array[Enemy] = []
var projectiles: Array[Projectile] = []
var pickups: Array[Pickup] = []
var chests: Array[WorldChest] = []

var damage_texts: Array[Dictionary] = []
var particles: Array[Dictionary] = []

var joystick: TouchJoystick
var hud: HudUI
var level_up_ui: LevelUpUI
var game_over_ui: GameOverUI
var pause_ui: PauseUI
var ad_toast_lbl: Label

func _ready() -> void:
	max_revives_run = MAX_REVIVES + GameState.get_meta_level("revive")
	_build_world()
	_build_ui()
	MonetizationManager.ad_started.connect(_on_ad_started)
	MonetizationManager.ad_finished.connect(_on_ad_finished)
	GameState.achievement_unlocked.connect(_on_achievement_unlocked)
	hud.show_wave_banner("ВОЛНА 1: УПЫРИ ВЫШЛИ ИЗ ПОДЪЕЗДОВ")

func _exit_tree() -> void:
	if MonetizationManager.ad_started.is_connected(_on_ad_started):
		MonetizationManager.ad_started.disconnect(_on_ad_started)
	if MonetizationManager.ad_finished.is_connected(_on_ad_finished):
		MonetizationManager.ad_finished.disconnect(_on_ad_finished)
	if GameState.achievement_unlocked.is_connected(_on_achievement_unlocked):
		GameState.achievement_unlocked.disconnect(_on_achievement_unlocked)

func _build_world() -> void:
	courtyard = CourtyardBg.new()
	courtyard.z_index = -10
	add_child(courtyard)

	player = PlayerBabka.new()
	player.position = Vector2.ZERO
	add_child(player)

	camera = Camera2D.new()
	camera.position = Vector2.ZERO
	camera.zoom = Vector2(CAMERA_ZOOM, CAMERA_ZOOM)
	add_child(camera)

	fx_layer = Node2D.new()
	fx_layer.z_index = 8
	fx_layer.draw.connect(_draw_fx)
	add_child(fx_layer)

func _build_ui() -> void:
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	joystick = TouchJoystick.new()
	ui_layer.add_child(joystick)

	hud = HudUI.new()
	hud.pause_pressed.connect(_on_pause_pressed)
	ui_layer.add_child(hud)

	level_up_ui = LevelUpUI.new()
	level_up_ui.visible = false
	level_up_ui.card_chosen.connect(_on_upgrade_chosen)
	level_up_ui.reroll_requested.connect(_on_reroll_requested)
	ui_layer.add_child(level_up_ui)

	pause_ui = PauseUI.new()
	pause_ui.visible = false
	pause_ui.resume_pressed.connect(_on_resume_pressed)
	pause_ui.quit_pressed.connect(_on_quit_run)
	ui_layer.add_child(pause_ui)

	game_over_ui = GameOverUI.new()
	game_over_ui.visible = false
	game_over_ui.revive_ad_requested.connect(_on_revive_ad)
	game_over_ui.revive_gold_requested.connect(_on_revive_gold)
	game_over_ui.double_talony_requested.connect(_on_double_talony)
	game_over_ui.finish_run_requested.connect(_on_quit_run)
	ui_layer.add_child(game_over_ui)

	ad_toast_lbl = Label.new()
	ad_toast_lbl.set_anchors_preset(Control.PRESET_CENTER)
	ad_toast_lbl.offset_left = -200
	ad_toast_lbl.offset_right = 200
	ad_toast_lbl.offset_top = -36
	ad_toast_lbl.offset_bottom = 36
	ad_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ad_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ad_toast_lbl.text = "ТЕСТ: идёт реклама за награду..."
	ad_toast_lbl.theme = SovietTheme.create_theme()
	ad_toast_lbl.add_theme_font_override("font", SovietTheme.get_font_bold())
	ad_toast_lbl.add_theme_stylebox_override("normal", SovietTheme.make_box(Color(0.75, 0.16, 0.15, 0.95), SovietTheme.COL_GOLD, 2, 8, 12))
	ad_toast_lbl.visible = false
	ui_layer.add_child(ad_toast_lbl)

func _process(delta: float) -> void:
	var vp_size: Vector2 = get_viewport_rect().size
	courtyard.view_size = vp_size / CAMERA_ZOOM

	if state != State.PLAYING:
		joystick.reset_stick()
		return

	elapsed += delta
	_check_wave_progression(delta)
	_update_world_events(delta)

	player.step_player(delta, joystick.get_move_vector())
	player.weapons.update(delta, player, self)

	_update_spawner(delta)
	_update_enemies(delta)
	_update_chests(delta)
	_update_projectiles(delta)
	_update_pickups(delta)
	_update_fx(delta)
	_update_camera(delta)
	courtyard.focus_pos = camera.global_position

	hud.update_hud(player, level, xp, xp_needed, elapsed, kills, run_talony, get_threat_multiplier())

func _on_achievement_unlocked(_ach_id: String, title: String, reward: int) -> void:
	AudioSynth.play_sfx("levelup", 0.04, -1.0)
	hud.show_achievement_toast(title, reward)

func get_threat_multiplier() -> float:
	# Хтонь усиливается одновременно от: времени, уровня бабки, покупок в Киоске и числа убитых тварей!
	var time_threat: float = (elapsed / 42.0) * 0.34 + pow(elapsed / 120.0, 1.32) * 0.45
	var level_threat: float = float(level - 1) * 0.16
	var meta_threat: float = float(GameState.get_total_meta_levels()) * 0.08
	var kill_threat: float = minf(1.25, float(kills) * 0.0032)
	return 1.0 + time_threat + level_threat + meta_threat + kill_threat

func _check_wave_progression(delta: float) -> void:
	var new_wave: int = 1 + int(elapsed / 40.0)
	if new_wave > current_wave:
		current_wave = new_wave
		var banners: Array[String] = [
			"",
			"ВОЛНА 1: УПЫРИ ВЫШЛИ ИЗ ПОДЪЕЗДОВ",
			"ВОЛНА 2: ИЗ ПОДВАЛА ЛЕЗУТ КИКИМОРЫ!",
			"ВОЛНА 3: ХТОНЬ ОЗВЕРЕЛА — МОНСТРОВ БОЛЬШЕ!",
			"ВОЛНА 4: НЕЧИСТЬ ИДЕТ СТЕНА ИЗ ГАРАЖЕЙ!",
			"ВОЛНА 5: СУМЕРКИ СГУЩАЮТСЯ — ДЕРЖИСЬ!"
		]
		var msg: String = banners[mini(current_wave, banners.size() - 1)] if current_wave <= 5 else ("ВОЛНА %d: БЕСКОНЕЧНАЯ ХТОНЬ УСИЛИВАЕТСЯ!" % current_wave)
		hud.show_wave_banner(msg)

	# Периодический «НАБЕГ ХТОНИ» каждые 40 секунд (8 сек бурного натиска + элита)
	if surge_active_timer > 0.0:
		surge_active_timer = maxf(0.0, surge_active_timer - delta)
	surge_timer -= delta
	if surge_timer <= 0.0:
		surge_timer = 40.0
		surge_active_timer = 8.0
		_trigger_chton_surge()

	if elapsed >= 180.0:
		GameState.unlock_achievement("survivor_3m")

func _trigger_chton_surge() -> void:
	var threat: float = get_threat_multiplier()
	var extra_elites: int = mini(3, 1 + int(threat / 2.2))
	hud.show_wave_banner("НАБЕГ ХТОНИ! НЕЧИСТЬ СТАЛА ЗЛЕЕ (x%.1f)!" % threat)
	var vp: Vector2 = get_viewport_rect().size / CAMERA_ZOOM
	var base_dist: float = maxf(vp.x, vp.y) * 0.64
	for i in range(extra_elites):
		var ang: float = (TAU * float(i) / float(extra_elites)) + randf_range(-0.3, 0.3)
		var etype: String = "upyr" if i == 0 else ("chert" if i == 1 else "kikimora")
		spawn_enemy(etype, player.global_position + Vector2(cos(ang), sin(ang)) * base_dist, true)

func _update_world_events(delta: float) -> void:
	# 1. Периодический спавн разрушаемых сундуков/ящиков
	chest_spawn_timer -= delta
	if chest_spawn_timer <= 0.0:
		chest_spawn_timer = randf_range(21.0, 29.0)
		if chests.size() < 4:
			var ang: float = randf() * TAU
			var dist: float = randf_range(250.0, 410.0)
			spawn_chest(player.global_position + Vector2(cos(ang), sin(ang)) * dist)

	# 2. Периодический спавн временных усилений и кефира на карте
	powerup_timer -= delta
	if powerup_timer <= 0.0:
		powerup_timer = randf_range(16.0, 23.0)
		var pool: Array[String] = ["buff_power", "buff_speed", "buff_shield", "kefir"]
		var chosen: String = pool[randi() % pool.size()]
		var ang_p: float = randf() * TAU
		var dist_p: float = randf_range(210.0, 360.0)
		spawn_pickup(chosen, player.global_position + Vector2(cos(ang_p), sin(ang_p)) * dist_p, 35)

	# 3. Периодический спавн редких «Очковшек» (очковые находки!)
	glasses_timer -= delta
	if glasses_timer <= 0.0:
		glasses_timer = randf_range(28.0, 38.0)
		var ang_g: float = randf() * TAU
		var dist_g: float = randf_range(280.0, 450.0)
		spawn_pickup("glasses", player.global_position + Vector2(cos(ang_g), sin(ang_g)) * dist_g, 15)

func spawn_chest(pos: Vector2) -> void:
	var c := WorldChest.new()
	c.setup(pos, 42.0 + float(current_wave - 1) * 10.0)
	c.broken.connect(_on_chest_broken)
	add_child(c)
	chests.append(c)

func _update_chests(delta: float) -> void:
	var alive: Array[WorldChest] = []
	for c in chests:
		if not is_instance_valid(c) or c.hp <= 0.0:
			continue
		# Если бабка ушла слишком далеко, переносим сундук поближе по курсу
		var offset: Vector2 = c.global_position - player.global_position
		if offset.length() > 950.0:
			var ang: float = randf() * TAU
			c.global_position = player.global_position + Vector2(cos(ang), sin(ang)) * 340.0
		c.step_chest(delta)
		alive.append(c)
	chests = alive

func _on_chest_broken(c: WorldChest) -> void:
	var pos: Vector2 = c.global_position
	chests_broken_run += 1
	GameState.total_chests += 1
	GameState.save_game()

	AudioSynth.play_sfx("revive", 0.05, -4.0)
	add_screen_shake(6.0)
	_spawn_hit_particles(pos, SovietTheme.COL_GOLD, 18)
	_spawn_hit_particles(pos, Color(0.75, 0.54, 0.28, 1.0), 12)

	# Награда из сундука: +12 талонов (с учётом Авоськи жадности) + случайное усиление + немного HP
	var chest_talony: int = maxi(1, int(round(12.0 * GameState.get_talon_bonus_mult())))
	spawn_pickup("talon", pos + Vector2(14.0, -10.0), chest_talony)
	var bonus_pool: Array[String] = ["buff_power", "buff_speed", "buff_shield", "kefir"]
	var bonus_kind: String = bonus_pool[randi() % bonus_pool.size()]
	spawn_pickup(bonus_kind, pos + Vector2(-14.0, 10.0), 35)
	player.hp = minf(player.max_hp, player.hp + 15.0)

	hud.show_wave_banner("СУНДУК РАЗБИТ! +%d ТАЛОНОВ И БОНУС!" % chest_talony)
	if GameState.total_chests >= 5:
		GameState.unlock_achievement("chest_breaker")

func _update_spawner(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return

	var threat: float = get_threat_multiplier()
	var cap: int = mini(CAP_MAX_ENEMIES, BASE_MAX_ENEMIES + int(threat * 14.0))

	var active_count := 0
	for e in enemies:
		if is_instance_valid(e):
			active_count += 1

	var surge_factor: float = 0.62 if surge_active_timer > 0.0 else 1.0
	var interval: float = maxf(0.18, (1.38 / (1.0 + (threat - 1.0) * 0.52)) * surge_factor)
	spawn_timer = interval

	if active_count >= cap:
		return

	var batch: int = 1 + int((threat - 1.0) * 1.15) + (1 if surge_active_timer > 0.0 else 0)
	batch = mini(batch, 7)

	for i in range(batch):
		if active_count >= cap:
			break
		var angle: float = randf() * TAU
		var vp: Vector2 = get_viewport_rect().size / CAMERA_ZOOM
		var spawn_dist: float = maxf(vp.x, vp.y) * 0.64 + randf_range(35.0, 95.0)
		var pos: Vector2 = player.global_position + Vector2(cos(angle), sin(angle)) * spawn_dist

		var roll: float = randf()
		var etype := "upyr"
		if elapsed > 35.0 and roll < minf(0.32, 0.18 + threat * 0.04):
			etype = "kikimora"
		elif roll < minf(0.62, 0.42 + threat * 0.06):
			etype = "chert"

		var elite_chance: float = clampf(0.03 + (threat - 1.0) * 0.065, 0.03, 0.30)
		var is_elite: bool = elapsed > 30.0 and randf() < elite_chance

		spawn_enemy(etype, pos, is_elite)
		active_count += 1

func spawn_enemy(etype: String, pos: Vector2, is_elite: bool = false) -> Enemy:
	var e := Enemy.new()
	var threat: float = get_threat_multiplier()
	var dmg_scale: float = 1.0 + (threat - 1.0) * 0.28
	var spd_scale: float = 1.0 + minf(0.55, (threat - 1.0) * 0.12)
	e.setup(etype, pos, threat, 1.0, is_elite, dmg_scale, spd_scale)
	e.died.connect(_on_enemy_died)
	add_child(e)
	enemies.append(e)
	return e

func spawn_enemy_spit(pos: Vector2, dir: Vector2, dmg: float) -> void:
	var proj := Projectile.new()
	proj.setup_enemy_spit(pos, dir, dmg)
	add_child(proj)
	projectiles.append(proj)

func spawn_player_bolt(pos: Vector2, dir: Vector2, dmg: float, target: Node2D, pierce: int = 0) -> void:
	var proj := Projectile.new()
	proj.setup_player_bolt(pos, dir, dmg, target, pierce)
	add_child(proj)
	projectiles.append(proj)

func _update_enemies(delta: float) -> void:
	var alive: Array[Enemy] = []
	for e in enemies:
		if is_instance_valid(e) and e.hp > 0.0:
			alive.append(e)
	enemies = alive

	for e in enemies:
		var offset: Vector2 = e.global_position - player.global_position
		if offset.length() > 1100.0:
			var ang: float = randf() * TAU
			e.global_position = player.global_position + Vector2(cos(ang), sin(ang)) * 560.0

		e.step_enemy(delta, player.global_position, self)

		if e.global_position.distance_to(player.global_position) <= e.radius + 16.0:
			if player.take_damage(e.damage):
				add_screen_shake(6.0)
				_spawn_hit_particles(player.global_position, Color(0.90, 0.18, 0.18, 1.0), 8)
				if player.hp <= 0.0:
					_trigger_game_over()
					return

	# Лёгкое расталкивание нечисти, чтобы толпа окружала бабку живой волной, а не слипалась в точку
	var n: int = enemies.size()
	for i in range(n):
		var a: Enemy = enemies[i]
		var check_limit: int = mini(n, i + 6)
		for j in range(i + 1, check_limit):
			var b: Enemy = enemies[j]
			var diff: Vector2 = a.global_position - b.global_position
			var min_sep: float = (a.radius + b.radius) * 0.85
			var d2: float = diff.length_squared()
			if d2 > 0.01 and d2 < min_sep * min_sep:
				var d: float = sqrt(d2)
				var push: Vector2 = (diff / d) * (min_sep - d) * 0.35
				a.global_position += push
				b.global_position -= push

func _update_projectiles(delta: float) -> void:
	var kept: Array[Projectile] = []
	for p in projectiles:
		if not is_instance_valid(p):
			continue
		if not p.step_projectile(delta):
			p.queue_free()
			continue

		var remove_it := false
		if p.from_player:
			for e in enemies:
				if not is_instance_valid(e) or e.hp <= 0.0:
					continue
				if p.hit_ids.has(e.enemy_id):
					continue
				if p.global_position.distance_to(e.global_position) <= p.radius + e.radius:
					var knock: Vector2 = p.velocity.normalized()
					e.take_damage(p.damage, knock, 110.0)
					p.hit_ids[e.enemy_id] = true
					spawn_damage_text(e.global_position, p.damage, false)
					_spawn_hit_particles(p.global_position, Color(0.96, 0.78, 0.25, 1.0), 4)
					if p.pierce > 0:
						p.pierce -= 1
					else:
						remove_it = true
						break
			if not remove_it:
				for c in chests:
					if not is_instance_valid(c) or c.hp <= 0.0:
						continue
					if p.global_position.distance_to(c.global_position) <= p.radius + c.radius:
						c.take_damage(p.damage)
						remove_it = true
						break
		else:
			if p.global_position.distance_to(player.global_position) <= p.radius + 15.0:
				if player.take_damage(p.damage):
					add_screen_shake(5.0)
					_spawn_hit_particles(player.global_position, Color(0.45, 0.88, 0.28, 1.0), 6)
					remove_it = true
					if player.hp <= 0.0:
						p.queue_free()
						_trigger_game_over()
						return

		if remove_it:
			p.queue_free()
		else:
			kept.append(p)

	projectiles = kept

func _on_enemy_died(e: Enemy) -> void:
	kills += 1
	var pos: Vector2 = e.global_position
	_spawn_hit_particles(pos, Color(0.84, 0.18, 0.18, 1.0) if e.is_elite else Color(0.45, 0.80, 0.36, 1.0), 12 if e.is_elite else 6)

	var xp_val: int = 28 if e.is_elite else (14 if e.enemy_type == "kikimora" else 10)
	spawn_pickup("xp", pos, xp_val)

	var talon_mult: float = GameState.get_talon_bonus_mult()
	if e.is_elite:
		spawn_pickup("talon", pos + Vector2(14.0, -10.0), maxi(1, int(round(10.0 * talon_mult))))
		# Элита часто роняет полезный бафф или кефир
		var elite_loot: Array[String] = ["kefir", "buff_power", "buff_speed", "buff_shield"]
		spawn_pickup(elite_loot[randi() % elite_loot.size()], pos + Vector2(-14.0, 10.0), 35)
	elif e.enemy_type == "kikimora" and randf() < 0.28:
		spawn_pickup("talon", pos + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)), maxi(1, int(round(3.0 * talon_mult))))
	elif randf() < 0.22:
		spawn_pickup("talon", pos + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)), maxi(1, int(round(2.0 * talon_mult))))
	elif randf() < 0.02:
		var rare_loot: Array[String] = ["kefir", "buff_power", "buff_speed", "buff_shield"]
		spawn_pickup(rare_loot[randi() % rare_loot.size()], pos, 35)

	if kills >= 10:
		GameState.unlock_achievement("first_blood")
	if kills >= 100:
		GameState.unlock_achievement("yard_cleaner")

func spawn_pickup(kind: String, pos: Vector2, value: int) -> void:
	if pickups.size() > 140 and kind == "xp":
		return
	var p := Pickup.new()
	p.setup(kind, pos, value)
	add_child(p)
	pickups.append(p)

func _update_pickups(delta: float) -> void:
	var kept: Array[Pickup] = []
	var map_magnet: bool = player.has_map_wide_magnet()
	for p in pickups:
		if not is_instance_valid(p):
			continue
		var dist: float = p.global_position.distance_to(player.global_position)
		if dist <= player.pickup_radius or (map_magnet and p.kind in ["xp", "talon"]):
			p.magnetized = true
		if p.magnetized:
			var dir: Vector2 = (player.global_position - p.global_position).normalized()
			p.global_position += dir * 380.0 * delta

		if dist <= 26.0:
			match p.kind:
				"xp":
					AudioSynth.play_sfx("xp", 0.12, -4.0)
					_gain_xp(p.value)
				"talon":
					AudioSynth.play_sfx("talon", 0.06, -3.0)
					run_talony += p.value
					spawn_damage_text(p.global_position, float(p.value), true, "+%d тал." % p.value)
				"kefir":
					var heal_amt: float = player.max_hp * 0.35
					player.hp = minf(player.max_hp, player.hp + heal_amt)
					AudioSynth.play_sfx("levelup", 0.05, -3.0)
					spawn_damage_text(p.global_position, heal_amt, false, "+%d HP" % int(heal_amt))
					hud.show_wave_banner("КЕФИР! +35% ЗДОРОВЬЯ")
				"buff_power":
					player.power_buff_timer = 10.0
					AudioSynth.play_sfx("levelup", 0.06, -2.0)
					_spawn_hit_particles(p.global_position, Color(1.0, 0.52, 0.16, 1.0), 14)
					hud.show_wave_banner("СГУЩЁНКА! УРОН x1.4 И СКОРОСТРЕЛЬНОНОСТЬ (10с)")
				"buff_speed":
					player.speed_buff_timer = 8.0
					AudioSynth.play_sfx("levelup", 0.08, -2.0)
					_spawn_hit_particles(p.global_position, Color(0.28, 0.88, 1.0, 1.0), 14)
					hud.show_wave_banner("ТУРБО-ВАЛЕНКИ! СКОРОСТЬ + МАГНИТ НА ВСЮ КАРТУ (8с)")
				"buff_shield":
					player.shield_buff_timer = 6.0
					AudioSynth.play_sfx("revive", 0.06, -4.0)
					_spawn_hit_particles(p.global_position, SovietTheme.COL_CRIMSON, 14)
					hud.show_wave_banner("КРАСНЫЙ ОБЕРЕГ! НЕУЯЗВИМОСТЬ (6с)")
				"glasses":
					player.apply_glasses_pickup()
					var g_talony: int = maxi(1, int(round(10.0 * GameState.get_talon_bonus_mult())))
					run_talony += g_talony
					GameState.total_glasses += 1
					GameState.save_game()
					AudioSynth.play_sfx("talon", 0.02, 0.0)
					_spawn_hit_particles(p.global_position, SovietTheme.COL_GOLD, 18)
					hud.show_wave_banner("ОЧКОВШКИ НАЙДЕНЫ! +10% УРОНА И +%d ТАЛОНОВ!" % g_talony)
					if GameState.total_glasses >= 3:
						GameState.unlock_achievement("glasses_hunter")
			p.queue_free()
		else:
			kept.append(p)
	pickups = kept

func _gain_xp(amount: int) -> void:
	xp += amount
	if xp >= xp_needed:
		xp -= xp_needed
		level += 1
		xp_needed = int(round(30.0 + float(level - 1) * 22.0 + pow(float(level - 1), 1.35) * 6.0))
		if level >= 10:
			GameState.unlock_achievement("level_10")
		_open_level_up()

func _open_level_up() -> void:
	state = State.LEVEL_UP
	joystick.reset_stick()
	AudioSynth.play_sfx("levelup", 0.02, 0.0)
	var cards := _roll_upgrade_cards()
	level_up_ui.show_choices(level, cards, free_rerolls, not ad_reroll_used)

func _roll_upgrade_cards() -> Array:
	var catalog := Weapons.get_upgrade_catalog()
	var pool: Array = []
	for id in catalog.keys():
		var info: Dictionary = catalog[id]
		var kind: String = String(info["kind"])
		if kind == "weapon":
			var cur_lv: int = int(player.weapon_levels.get(id, 0))
			if cur_lv >= 6:
				continue
			var lvl_txt: String = "НОВОЕ!" if cur_lv == 0 else ("УР. %d → %d" % [cur_lv, cur_lv + 1])
			pool.append({
				"id": String(id),
				"kind": kind,
				"title": String(info["title"]),
				"tag": String(info["tag"]),
				"color": info["color"],
				"desc": String(info["desc"]),
				"level_text": lvl_txt
			})
		else:
			var cur_lv: int = int(player.passive_levels.get(id, 0))
			if cur_lv >= 5:
				continue
			pool.append({
				"id": String(id),
				"kind": kind,
				"title": String(info["title"]),
				"tag": String(info["tag"]),
				"color": info["color"],
				"desc": String(info["desc"]),
				"level_text": "УР. %d → %d" % [cur_lv, cur_lv + 1]
			})

	pool.shuffle()
	var picked: Array = []
	for i in range(mini(3, pool.size())):
		picked.append(pool[i])
	return picked

func _on_upgrade_chosen(id: String, kind: String) -> void:
	player.apply_upgrade(id, kind)
	# Проверка ачивки на все 4 оружия
	var has_all := true
	for wk in ["skalka", "avoska", "magnitofon", "zagovor"]:
		if int(player.weapon_levels.get(wk, 0)) <= 0:
			has_all = false
			break
	if has_all:
		GameState.unlock_achievement("full_arsenal")
	level_up_ui.visible = false
	state = State.PLAYING

func _on_reroll_requested() -> void:
	if free_rerolls > 0:
		free_rerolls -= 1
		level_up_ui.show_choices(level, _roll_upgrade_cards(), free_rerolls, not ad_reroll_used)
		return
	if not ad_reroll_used:
		var rewarded: bool = await MonetizationManager.request_rewarded_ad("reroll")
		if rewarded:
			ad_reroll_used = true
			level_up_ui.show_choices(level, _roll_upgrade_cards(), free_rerolls, false)

func _trigger_game_over() -> void:
	state = State.GAME_OVER
	joystick.reset_stick()
	AudioSynth.play_sfx("gameover", 0.02, 0.0)
	game_over_ui.update_screen(elapsed, kills, level, run_talony, revives_used, max_revives_run, doubled_talony)

func _on_revive_ad() -> void:
	if revives_used >= max_revives_run:
		return
	var rewarded: bool = await MonetizationManager.request_rewarded_ad("revive")
	if rewarded:
		_perform_revive()

func _on_revive_gold() -> void:
	if revives_used >= max_revives_run:
		return
	if MonetizationManager.request_purchase("gold_talony"):
		_perform_revive()

func _perform_revive() -> void:
	revives_used += 1
	GameState.unlock_achievement("revived_fury")
	game_over_ui.visible = false
	player.revive_with_shockwave()
	AudioSynth.play_sfx("revive", 0.02, 0.0)
	hud.show_wave_banner("БАБКА ВЕРНУЛАСЬ В СТРОЙ!")

	for e in enemies:
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		var offset: Vector2 = e.global_position - player.global_position
		var dist: float = offset.length()
		if dist < 320.0:
			var dir: Vector2 = offset / maxf(0.001, dist)
			e.take_damage(45.0 + float(level) * 8.0, dir, 420.0)
	_spawn_hit_particles(player.global_position, SovietTheme.COL_GOLD, 24)
	add_screen_shake(10.0)
	state = State.PLAYING

func _on_double_talony() -> void:
	if doubled_talony or run_talony <= 0:
		return
	var rewarded: bool = await MonetizationManager.request_rewarded_ad("double_talony")
	if rewarded:
		doubled_talony = true
		run_talony *= 2
		game_over_ui.update_screen(elapsed, kills, level, run_talony, revives_used, max_revives_run, doubled_talony)

func _on_pause_pressed() -> void:
	if state != State.PLAYING:
		return
	state = State.PAUSED
	pause_ui.refresh_labels()
	pause_ui.visible = true

func _on_resume_pressed() -> void:
	pause_ui.visible = false
	state = State.PLAYING

func _on_quit_run() -> void:
	if run_talony > 0:
		GameState.add_talony(run_talony)
	GameState.record_run(elapsed, kills)
	exit_to_menu.emit()

func find_nearest_enemy(pos: Vector2, max_dist: float) -> Enemy:
	var best: Enemy = null
	var best_d2: float = max_dist * max_dist
	for e in enemies:
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		var d2: float = pos.distance_squared_to(e.global_position)
		if d2 < best_d2:
			best_d2 = d2
			best = e
	return best

func find_nearest_enemies(pos: Vector2, max_dist: float, limit: int) -> Array:
	var candidates: Array = []
	var max_d2: float = max_dist * max_dist
	for e in enemies:
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		var d2: float = pos.distance_squared_to(e.global_position)
		if d2 <= max_d2:
			candidates.append({"enemy": e, "d2": d2})
	candidates.sort_custom(func(a, b): return float(a["d2"]) < float(b["d2"]))
	var res: Array = []
	for i in range(mini(limit, candidates.size())):
		res.append(candidates[i]["enemy"])
	return res

func add_screen_shake(amount: float) -> void:
	shake_strength = minf(14.0, shake_strength + amount)

func spawn_damage_text(pos: Vector2, amount: float, is_gold: bool = false, custom_text: String = "") -> void:
	if damage_texts.size() > 36:
		damage_texts.pop_front()
	var txt: String = custom_text if custom_text != "" else str(int(round(amount)))
	var col: Color = SovietTheme.COL_GOLD if is_gold else SovietTheme.COL_CREAM
	damage_texts.append({
		"pos": pos + Vector2(randf_range(-10.0, 10.0), -18.0),
		"text": txt,
		"color": col,
		"life": 0.65,
		"max_life": 0.65
	})

func _spawn_hit_particles(pos: Vector2, col: Color, count: int) -> void:
	for i in range(count):
		if particles.size() > 70:
			particles.pop_front()
		var ang: float = randf() * TAU
		var spd: float = randf_range(45.0, 155.0)
		particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"color": col,
			"size": randf_range(2.8, 5.6),
			"life": randf_range(0.22, 0.45),
			"max_life": 0.45
		})

func _update_fx(delta: float) -> void:
	var kept_p: Array[Dictionary] = []
	for p in particles:
		var lf: float = float(p["life"]) - delta
		if lf > 0.0:
			p["life"] = lf
			p["pos"] = p["pos"] + p["vel"] * delta
			p["vel"] = p["vel"] * maxf(0.0, 1.0 - delta * 4.5)
			kept_p.append(p)
	particles = kept_p

	var kept_t: Array[Dictionary] = []
	for dt in damage_texts:
		var lf: float = float(dt["life"]) - delta
		if lf > 0.0:
			dt["life"] = lf
			dt["pos"] = dt["pos"] + Vector2(0.0, -48.0 * delta)
			kept_t.append(dt)
	damage_texts = kept_t

	fx_layer.queue_redraw()

func _on_ad_started(_placement: String) -> void:
	ad_toast_lbl.visible = true

func _on_ad_finished(_placement: String, _rewarded: bool) -> void:
	ad_toast_lbl.visible = false

func _update_camera(delta: float) -> void:
	camera.global_position = player.global_position + shake_offset
	if shake_strength > 0.1:
		shake_offset = Vector2(randf_range(-shake_strength, shake_strength), randf_range(-shake_strength, shake_strength))
		shake_strength = maxf(0.0, shake_strength - delta * 28.0)
	else:
		shake_offset = Vector2.ZERO
		shake_strength = 0.0

func _draw_offscreen_pointer(target_pos: Vector2, label: String, col: Color) -> void:
	var diff: Vector2 = target_pos - player.global_position
	var half_vp: Vector2 = (get_viewport_rect().size / CAMERA_ZOOM) * 0.44
	if absf(diff.x) <= half_vp.x and absf(diff.y) <= half_vp.y:
		return
	var dir: Vector2 = diff.normalized()
	var edge_dist: float = minf(half_vp.x / maxf(0.01, absf(dir.x)), half_vp.y / maxf(0.01, absf(dir.y)))
	var pt: Vector2 = camera.global_position + dir * (edge_dist - 12.0)
	var perp: Vector2 = Vector2(-dir.y, dir.x)

	var tri := PackedVector2Array([
		pt + dir * 13.0,
		pt - dir * 7.0 + perp * 8.0,
		pt - dir * 7.0 - perp * 8.0
	])
	fx_layer.draw_colored_polygon(tri, col)
	fx_layer.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0.05, 0.04, 0.06, 1.0), 2.0, true)
	var font := SovietTheme.get_font_bold()
	fx_layer.draw_string(font, pt - dir * 24.0 + Vector2(-36.0, 4.0), label, HORIZONTAL_ALIGNMENT_CENTER, 72.0, 12, col)

func _draw_fx() -> void:
	# Частицы крови/хтони и искр
	for p in particles:
		var a: float = clampf(float(p["life"]) / maxf(0.01, float(p["max_life"])), 0.0, 1.0)
		var c: Color = p["color"]
		fx_layer.draw_circle(p["pos"], float(p["size"]) * a, Color(c.r, c.g, c.b, a))

	# Всплывающие цифры урона
	var font := SovietTheme.get_font_bold()
	for dt in damage_texts:
		var a: float = clampf(float(dt["life"]) / maxf(0.01, float(dt["max_life"])), 0.0, 1.0)
		var c: Color = dt["color"]
		var pos: Vector2 = dt["pos"]
		var s: String = dt["text"]
		fx_layer.draw_string(font, pos + Vector2(1.5, 1.5), s, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(0.05, 0.04, 0.06, a * 0.9))
		fx_layer.draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(c.r, c.g, c.b, a))

	# Стрелки-указатели к сундукам и «Очковшкам» за краем экрана
	for c in chests:
		if is_instance_valid(c) and c.hp > 0.0:
			_draw_offscreen_pointer(c.global_position, "СУНДУК", SovietTheme.COL_GOLD)
	for pk in pickups:
		if is_instance_valid(pk) and pk.kind == "glasses":
			_draw_offscreen_pointer(pk.global_position, "ОЧКИ", Color(0.32, 0.94, 1.0, 1.0))
