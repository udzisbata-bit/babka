class_name GameWorld
extends Node2D

## Координатор боевого забега: состояния, связка модульных систем (StageMode, Spawner, PickupSystem, UpgradeSystem, CombatFX).
## Чтобы добавить новый режим или уровень — правьте StagesData.gd и scripts/game/modes/, не трогая GameWorld.

signal exit_to_menu(next_action: Dictionary)

enum State { PLAYING, LEVEL_UP, PAUSED, GAME_OVER, VICTORY }

const BASE_MAX_ENEMIES := 65
const CAP_MAX_ENEMIES := 135
const MAX_REVIVES := 2
const CAMERA_ZOOM := 1.28
const CHEST_TALON_VALUE := 20

var stage_id: String = "courtyard"
var stage_cfg: Dictionary = {}
var stage_mode: StageMode = null

var state: State = State.PLAYING
var elapsed: float = 0.0
var kills: int = 0
var run_talony: int = 0
var run_chests: int = 0
var run_chest_gold: int = 0
var last_victory: bool = false
var doubled_talony: bool = false
var rewards_claimed: bool = false
var revives_used: int = 0
var max_revives_run: int = MAX_REVIVES
var chests_broken_run: int = 0

var courtyard: CourtyardBg
var player: PlayerBabka
var camera: Camera2D
var fx: CombatFX
var spawner: EnemySpawner = EnemySpawner.new()
var pickup_sys: PickupSystem = PickupSystem.new()
var upgrades: UpgradeSystem = UpgradeSystem.new()

var enemies: Array[Enemy] = []
var projectiles: Array[Projectile] = []
var pickups: Array[Pickup] = []
var chests: Array[WorldChest] = []

var joystick: TouchJoystick
var hud: HudUI
var level_up_ui: LevelUpUI
var game_over_ui: GameOverUI
var pause_ui: PauseUI
var ad_toast_lbl: Label
var _victory_ui_t: float = 0.0
var _pirozhok_used: bool = false
var _jar_used: bool = false

func _ready() -> void:
	stage_cfg = StagesData.get_stage(stage_id)
	stage_mode = StageMode.create(stage_cfg)
	max_revives_run = MAX_REVIVES + GameState.get_meta_level("revive")
	upgrades.free_rerolls += int(GameState.get_base_bonuses().get("bonus_rerolls", 0))

	_build_world()
	_build_ui()
	stage_mode.setup(stage_cfg, player, camera, self)
	AudioSynth.set_context("stage", stage_id)

	MonetizationManager.ad_started.connect(_on_ad_started)
	MonetizationManager.ad_finished.connect(_on_ad_finished)
	GameState.achievement_unlocked.connect(_on_achievement_unlocked)
	var first_banner := String(stage_cfg.get("wave_banners", ["", "В БОЙ!"])[1])
	if GameState.story_day > 1:
		first_banner = "ДЕНЬ %d • %s" % [GameState.story_day, first_banner]
	hud.show_wave_banner(first_banner)

func _exit_tree() -> void:
	for pair in [[MonetizationManager.ad_started, _on_ad_started], [MonetizationManager.ad_finished, _on_ad_finished], [GameState.achievement_unlocked, _on_achievement_unlocked]]:
		if pair[0].is_connected(pair[1]):
			pair[0].disconnect(pair[1])

func _build_world() -> void:
	courtyard = CourtyardBg.new()
	courtyard.configure(String(stage_cfg.get("bg_theme", "courtyard")))
	courtyard.z_index = -10
	add_child(courtyard)

	player = PlayerBabka.new()
	player.stage_mode = stage_mode
	player.setup_starting_weapons(stage_cfg.get("starting_weapons", ["skalka"]))
	add_child(player)

	camera = Camera2D.new()
	camera.zoom = Vector2(CAMERA_ZOOM, CAMERA_ZOOM)
	add_child(camera)

	fx = CombatFX.new()
	add_child(fx)

func _build_ui() -> void:
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	joystick = TouchJoystick.new()
	joystick.target = player
	ui_layer.add_child(joystick)

	hud = HudUI.new()
	hud.pause_pressed.connect(_on_pause_pressed)
	ui_layer.add_child(hud)

	level_up_ui = LevelUpUI.new()
	level_up_ui.visible = false
	level_up_ui.card_chosen.connect(func(id: String, kind: String): upgrades.apply_choice(id, kind, self))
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
	game_over_ui.next_stage_requested.connect(_on_next_stage)
	game_over_ui.endless_requested.connect(_on_continue_endless)
	ui_layer.add_child(game_over_ui)

	ad_toast_lbl = SovietTheme.make_label("ТЕСТ: идёт реклама за награду...", 19, SovietTheme.COL_CREAM, true)
	ad_toast_lbl.set_anchors_preset(Control.PRESET_CENTER)
	ad_toast_lbl.offset_left = -200.0
	ad_toast_lbl.offset_right = 200.0
	ad_toast_lbl.offset_top = -36.0
	ad_toast_lbl.offset_bottom = 36.0
	ad_toast_lbl.add_theme_stylebox_override("normal", SovietTheme.make_box(Color(0.75, 0.16, 0.15, 0.95), SovietTheme.COL_GOLD, 2, 8, 12))
	ad_toast_lbl.visible = false
	ui_layer.add_child(ad_toast_lbl)

func _process(delta: float) -> void:
	courtyard.view_size = get_viewport_size()
	courtyard.focus_pos = camera.global_position

	if state != State.PLAYING:
		joystick.reset_stick()
		## Смерть босса: держим камеру на падающем трупе, чтобы каскад был виден,
		## и на долю секунды задерживаем экран победы (пока доиграет анимация).
		if state == State.VICTORY:
			var anchor := camera_anchor()
			camera.global_position = anchor
			courtyard.focus_pos = anchor
			if _victory_ui_t > 0.0:
				_victory_ui_t = maxf(0.0, _victory_ui_t - delta)
				if _victory_ui_t <= 0.0:
					_refresh_game_over_screen()
		return

	elapsed += delta
	_base_perks()
	stage_mode.update(delta, player, camera, self)
	courtyard.road_scroll = stage_mode.scroll_offset
	if elapsed >= 180.0:
		GameState.unlock_achievement("survivor_3m")

	player.step_player(delta, joystick.get_move_vector())
	player.weapons.update(delta, player, self)
	spawner.update(delta, self)
	_update_enemies(delta)
	pickup_sys.update(delta, self)
	_update_projectiles(delta)
	fx.step(delta, camera, stage_mode.camera_anchor(player), self)

	hud.update_hud(player, upgrades.level, upgrades.xp, upgrades.xp_needed, elapsed, kills, run_talony, get_threat_multiplier(), stage_mode.get_progress())
	_update_countdown()

## Обратный отсчёт до финального босса на этапах с таймером.
func _update_countdown() -> void:
	var boss_time := float(stage_cfg.get("boss_time", 0.0))
	if boss_time <= 0.0 or spawner.endless_mode:
		return
	var left := ceilf(boss_time - elapsed)
	hud.lbl_timer.text = GameState.format_time(left) if left > 0.0 else "БОСС!"

func get_viewport_size() -> Vector2:
	return get_viewport_rect().size / CAMERA_ZOOM

func get_threat_multiplier() -> float:
	return spawner.get_threat_multiplier(elapsed, upgrades.level, kills)

func add_screen_shake(amount: float) -> void:
	fx.add_shake(amount)

func spawn_damage_text(pos: Vector2, amount: float, is_gold: bool = false, custom_text: String = "") -> void:
	fx.spawn_damage_text(pos, amount, is_gold, custom_text)

func spawn_chest(pos: Vector2) -> void:
	var c := WorldChest.new()
	c.setup(pos, 42.0 + float(spawner.current_wave - 1) * 10.0)
	c.broken.connect(func(ch: WorldChest): pickup_sys.on_chest_broken(ch, self))
	add_child(c)
	chests.append(c)

func spawn_enemy(etype: String, pos: Vector2, is_elite: bool = false) -> Enemy:
	var e := Enemy.new()
	var threat := get_threat_multiplier()
	e.setup(etype, pos, threat, 1.0, is_elite, 1.0 + (threat - 1.0) * 0.28, 1.0 + minf(0.55, (threat - 1.0) * 0.12))
	e.died.connect(_on_enemy_died)
	add_child(e)
	enemies.append(e)
	return e

func spawn_enemy_spit(pos: Vector2, dir: Vector2, dmg: float) -> void:
	var p := Projectile.new()
	p.setup_enemy_spit(pos, dir, dmg)
	add_child(p)
	projectiles.append(p)

func spawn_player_bolt(pos: Vector2, dir: Vector2, dmg: float, target: Node2D, pierce: int = 0) -> void:
	var p := Projectile.new()
	p.setup_player_bolt(pos, dir, dmg, target, pierce)
	add_child(p)
	projectiles.append(p)

func spawn_mandarin(pos: Vector2, ang: float, dmg: float, pierce: int = 0) -> void:
	var p := Projectile.new()
	p.setup_mandarin(pos, Vector2(cos(ang), sin(ang)), dmg, pierce)
	add_child(p)
	projectiles.append(p)

func spawn_shadow_bolt(pos: Vector2, dir: Vector2, dmg: float) -> void:
	var p := Projectile.new()
	p.setup_custom(pos, dir, dmg, 460.0, 9.5, 1.4, "bolt", true, null, 1)
	add_child(p)
	projectiles.append(p)

## Награды 5-го уровня построек коммуналки: по одному разу за забег.
func _base_perks() -> void:
	if not _pirozhok_used and GameState.get_base_level("kitchen") >= BaseData.PERK_LEVEL and player.hp > 0.0 and player.hp < player.max_hp * 0.35:
		_pirozhok_used = true
		player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.4)
		fx.spawn_particles(player.global_position, Color(1.0, 0.8, 0.3, 1.0), 24)
		AudioSynth.play_sfx("levelup", 0.03, 0.0)
	if not _jar_used and elapsed >= 6.0 and not enemies.is_empty() and GameState.get_base_level("stash") >= BaseData.PERK_LEVEL:
		_jar_used = true
		for e in enemies.duplicate():
			if is_instance_valid(e) and e.hp > 0.0 and e.global_position.distance_to(player.global_position) < 420.0:
				fx.spawn_particles(e.global_position, Color(0.5, 0.9, 0.3, 1.0), 10)
				e.take_damage(60.0, (e.global_position - player.global_position).normalized(), 220.0)
		add_screen_shake(8.0)

func spawn_pickup(kind: String, pos: Vector2, value: int) -> void:
	if pickups.size() > 140 and kind == "xp":
		return
	var p := Pickup.new()
	p.setup(kind, pos, value)
	add_child(p)
	pickups.append(p)

## Точка, к которой прилипает камера: на победе — падающий труп босса (чтобы было видно
## каскад смерти), иначе — обычный якорь режима (Баба Зина / дорожка).
## Трупы уже исключены из `enemies` (hp = 0), поэтому ищем их среди детей мира.
func camera_anchor() -> Vector2:
	if stage_mode == null or player == null:
		return Vector2.ZERO
	var base := stage_mode.camera_anchor(player)
	var kids: Array[Node] = get_children()
	for i in range(kids.size() - 1, -1, -1):
		var e := kids[i] as Enemy
		if e != null and e.is_dying and e.is_boss and not e.is_queued_for_deletion():
			return base.lerp(e.global_position, 0.8)
	return base

func _update_enemies(delta: float) -> void:
	var is_runner := stage_mode is RunnerMode
	var alive: Array[Enemy] = []
	for e in enemies:
		if is_instance_valid(e) and e.hp > 0.0:
			if is_runner and not e.is_boss and e.global_position.y > player.global_position.y + 320.0:
				e.queue_free()
			else:
				alive.append(e)
	enemies = alive

	for e in enemies:
		if e.global_position.distance_to(player.global_position) > 1100.0:
			e.global_position = stage_mode.get_far_reposition(player.global_position)
		e.step_enemy(delta, player.global_position, self)
		if e.global_position.distance_to(player.global_position) <= e.radius + 16.0:
			if player.take_damage(e.damage):
				add_screen_shake(6.0)
				fx.spawn_particles(player.global_position, Color(0.90, 0.18, 0.18, 1.0), 8)
				if player.hp <= 0.0:
					_trigger_game_over(false)
					return

	var n := enemies.size()
	for i in range(n):
		var a := enemies[i]
		for j in range(i + 1, mini(n, i + 6)):
			var b := enemies[j]
			var diff := a.global_position - b.global_position
			var min_sep := (a.radius + b.radius) * 0.85
			var d2 := diff.length_squared()
			if d2 > 0.01 and d2 < min_sep * min_sep:
				var d := sqrt(d2)
				var push := (diff / d) * (min_sep - d) * 0.35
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
				if not is_instance_valid(e) or e.hp <= 0.0 or p.hit_ids.has(e.enemy_id):
					continue
				if p.global_position.distance_to(e.global_position) <= p.radius + e.radius:
					e.take_damage(p.damage, p.velocity.normalized(), 110.0)
					p.hit_ids[e.enemy_id] = true
					spawn_damage_text(e.global_position, p.damage, false)
					fx.spawn_particles(p.global_position, Color(0.96, 0.78, 0.25, 1.0), 4)
					if p.pierce > 0:
						p.pierce -= 1
					else:
						remove_it = true
						break
			if not remove_it:
				for c in chests:
					if is_instance_valid(c) and c.hp > 0.0 and p.global_position.distance_to(c.global_position) <= p.radius + c.radius:
						c.take_damage(p.damage)
						remove_it = true
						break
		elif p.global_position.distance_to(player.global_position) <= p.radius + 15.0:
			if player.take_damage(p.damage):
				add_screen_shake(5.0)
				fx.spawn_particles(player.global_position, Color(0.45, 0.88, 0.28, 1.0), 6)
				remove_it = true
				if player.hp <= 0.0:
					p.queue_free()
					_trigger_game_over(false)
					return
		if remove_it:
			p.queue_free()
		else:
			kept.append(p)
	projectiles = kept

func _on_enemy_died(e: Enemy) -> void:
	kills += 1
	var pos := e.global_position
	fx.spawn_particles(pos, Color(0.84, 0.18, 0.18, 1.0) if e.is_elite else Color(0.45, 0.80, 0.36, 1.0), 12 if e.is_elite else 6)
	spawn_pickup("xp", pos, e.xp_value)

	var t_mult := GameState.get_talon_bonus_mult()
	if e.is_elite:
		spawn_pickup("talon", pos + Vector2(14.0, -10.0), maxi(1, int(round(float(e.talon_value) * t_mult))))
		var pool := GameData.RARE_BUFF_POOL
		spawn_pickup(pool[randi() % pool.size()], pos + Vector2(-14.0, 10.0), 35)
	elif randf() < e.talon_chance:
		spawn_pickup("talon", pos + Vector2(randf_range(-10, 10), randf_range(-10, 10)), maxi(1, int(round(float(e.talon_value) * t_mult))))
	elif randf() < 0.02:
		var pool := GameData.RARE_BUFF_POOL
		spawn_pickup(pool[randi() % pool.size()], pos, 35)

	if kills >= 10:
		GameState.unlock_achievement("first_blood")
	if kills >= 100:
		GameState.unlock_achievement("yard_cleaner")
	if e.has_meta("mid_boss"):
		## Промежуточный босс побеждён: возвращаем обычную музыку, если других боссов нет.
		if not spawner.boss_spawned and not spawner.warning_active and not enemies.any(func(o): return o != e and o.is_boss and o.hp > 0.0):
			AudioSynth.set_context("stage", stage_id)
	elif e.is_boss and not spawner.endless_mode:
		spawner.boss_defeated = true
		_trigger_game_over(true)

func _calc_free_chests(victory: bool) -> int:
	var base_b := GameState.get_base_bonuses()
	var extra := int(base_b.get("bonus_chests", 0)) + maxi(0, GameState.story_day - 1)
	var base := 1 + int(elapsed / 40.0) + int(kills / 20) + (2 if victory else 0) + extra
	return maxi((3 if victory else 1) + extra, base)

func _calc_chest_gold(chests: int, victory: bool) -> int:
	return 1 if (victory or chests >= 5) else 0

func _display_stage_title() -> String:
	var t := String(stage_cfg.get("title", ""))
	return "%s • День %d" % [t, GameState.story_day] if GameState.story_day > 1 else t

func _trigger_game_over(victory: bool) -> void:
	state = State.VICTORY if victory else State.GAME_OVER
	last_victory = victory
	run_chests = _calc_free_chests(victory)
	run_chest_gold = _calc_chest_gold(run_chests, victory)
	joystick.reset_stick()
	if victory:
		AudioSynth.play_sfx("revive", 0.02, 0.0)
		GameState.unlock_stage(String(stage_cfg.get("next_stage", "")))
		## Экран победы показываем с паузой — столько живёт каскад смерти босса.
		_victory_ui_t = 1.2
	else:
		AudioSynth.play_sfx("gameover", 0.02, 0.0)
		_victory_ui_t = 0.0
		_refresh_game_over_screen()

func _refresh_game_over_screen() -> void:
	game_over_ui.update_screen(
		last_victory,
		_display_stage_title(),
		String(stage_cfg.get("next_stage", "")),
		bool(stage_cfg.get("is_cycle_finale", false)),
		elapsed,
		kills,
		upgrades.level,
		run_talony,
		run_chests,
		run_chests * CHEST_TALON_VALUE,
		run_chest_gold,
		revives_used,
		max_revives_run,
		doubled_talony
	)

func _claim_rewards() -> void:
	if rewards_claimed:
		return
	rewards_claimed = true
	var raw_total := run_talony + run_chests * CHEST_TALON_VALUE
	var total := int(round(float(raw_total) * GameState.get_talon_bonus_mult()))
	if total > 0:
		GameState.add_talony(total)
	if run_chest_gold > 0:
		GameState.add_gold_talony(run_chest_gold)
	GameState.record_run(elapsed, kills)

func _on_revive_ad() -> void:
	if revives_used >= max_revives_run:
		return
	var ok := await MonetizationManager.request_rewarded_ad("revive")
	if ok:
		_perform_revive()

func _on_revive_gold() -> void:
	if revives_used < max_revives_run and MonetizationManager.request_purchase("gold_talony"):
		_perform_revive()

func _perform_revive() -> void:
	revives_used += 1
	GameState.unlock_achievement("revived_fury")
	game_over_ui.visible = false
	player.revive_with_shockwave()
	AudioSynth.play_sfx("revive", 0.02, 0.0)
	hud.show_wave_banner("БАБКА ВЕРНУЛАСЬ В СТРОЙ!")
	for e in enemies:
		if is_instance_valid(e) and e.hp > 0.0:
			var off := e.global_position - player.global_position
			if off.length() < 320.0:
				e.take_damage(45.0 + float(upgrades.level) * 8.0, off.normalized(), 420.0)
	fx.spawn_particles(player.global_position, SovietTheme.COL_GOLD, 24)
	add_screen_shake(10.0)
	state = State.PLAYING

func _on_double_talony() -> void:
	if doubled_talony or (run_talony + run_chests * CHEST_TALON_VALUE) <= 0:
		return
	var ok := await MonetizationManager.request_rewarded_ad("double_chests")
	if ok:
		doubled_talony = true
		run_talony *= 2
		run_chests *= 2
		run_chest_gold *= 2
		AudioSynth.play_sfx("talon", 0.04, 0.0)
		_refresh_game_over_screen()

func _on_next_stage() -> void:
	_claim_rewards()
	var next_id := String(stage_cfg.get("next_stage", ""))
	var outro_id := String(stage_cfg.get("outro_cutscene", ""))
	var is_cycle := bool(stage_cfg.get("is_cycle_finale", false))
	var act := "next_day" if is_cycle else ("next_stage" if next_id != "" else "outro_only")
	exit_to_menu.emit({"action": act, "stage_id": next_id, "cutscene": outro_id})

func _on_continue_endless() -> void:
	spawner.endless_mode = true
	game_over_ui.visible = false
	state = State.PLAYING
	AudioSynth.set_context("stage_alt", stage_id)
	hud.show_wave_banner("БЕСКОНЕЧНЫЙ РЕЖИМ! ХТОНЬ БЕЗ ГРАНИЦ!")

func _on_reroll_requested() -> void:
	if upgrades.free_rerolls > 0:
		upgrades.free_rerolls -= 1
		level_up_ui.show_choices(upgrades.level, upgrades.roll_cards(self), upgrades.free_rerolls, not upgrades.ad_reroll_used)
		return
	if upgrades.ad_reroll_used:
		return
	var ok := await MonetizationManager.request_rewarded_ad("reroll")
	if ok:
		upgrades.ad_reroll_used = true
		level_up_ui.show_choices(upgrades.level, upgrades.roll_cards(self), 0, false)

func _on_pause_pressed() -> void:
	if state == State.PLAYING:
		state = State.PAUSED
		pause_ui.refresh_labels()
		pause_ui.visible = true

func _on_resume_pressed() -> void:
	pause_ui.visible = false
	state = State.PLAYING

func _on_quit_run() -> void:
	_claim_rewards()
	exit_to_menu.emit({})

func _on_achievement_unlocked(_ach_id: String, title: String, reward: int) -> void:
	AudioSynth.play_sfx("levelup", 0.04, -1.0)
	hud.show_achievement_toast(title, reward)

func _on_ad_started(_p: String) -> void: ad_toast_lbl.visible = true
func _on_ad_finished(_p: String, _r: bool) -> void: ad_toast_lbl.visible = false

func find_nearest_enemy(pos: Vector2, max_dist: float) -> Enemy:
	var best: Enemy = null
	var best_d2 := max_dist * max_dist
	for e in enemies:
		if is_instance_valid(e) and e.hp > 0.0:
			var d2 := pos.distance_squared_to(e.global_position)
			if d2 < best_d2:
				best_d2 = d2
				best = e
	return best

func find_nearest_enemies(pos: Vector2, max_dist: float, limit: int) -> Array:
	var cands: Array = []
	var max_d2 := max_dist * max_dist
	for e in enemies:
		if is_instance_valid(e) and e.hp > 0.0:
			var d2 := pos.distance_squared_to(e.global_position)
			if d2 <= max_d2:
				cands.append({"enemy": e, "d2": d2})
	cands.sort_custom(func(a, b): return float(a["d2"]) < float(b["d2"]))
	var res: Array = []
	for i in range(mini(limit, cands.size())):
		res.append(cands[i]["enemy"])
	return res
