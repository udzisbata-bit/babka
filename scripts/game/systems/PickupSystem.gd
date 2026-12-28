class_name PickupSystem
extends RefCounted

## Спавн сундуков, усилений, Очковшек и дорожных врат x2/x3 + применение эффектов из GameData.PICKUPS.

var chest_spawn_timer: float = 9.0
var powerup_timer: float = 15.0
var glasses_timer: float = 18.0
var gate_spawn_timer: float = 7.0

func update(delta: float, world: GameWorld) -> void:
	_update_spawns(delta, world)
	_update_chests(delta, world)
	_update_pickups(delta, world)

func _update_spawns(delta: float, world: GameWorld) -> void:
	chest_spawn_timer -= delta
	if chest_spawn_timer <= 0.0:
		chest_spawn_timer = randf_range(21.0, 29.0)
		if world.chests.size() < 4:
			var pos := world.stage_mode.get_spawn_pos(world.player.global_position, world.get_viewport_size(), GameWorld.CAMERA_ZOOM)
			world.spawn_chest(pos)

	powerup_timer -= delta
	if powerup_timer <= 0.0:
		powerup_timer = randf_range(16.0, 23.0)
		var pool := GameData.RARE_BUFF_POOL
		var pos := world.stage_mode.get_spawn_pos(world.player.global_position, world.get_viewport_size(), GameWorld.CAMERA_ZOOM)
		world.spawn_pickup(pool[randi() % pool.size()], pos, 35)

	glasses_timer -= delta
	if glasses_timer <= 0.0:
		glasses_timer = randf_range(28.0, 38.0)
		var pos := world.stage_mode.get_spawn_pos(world.player.global_position, world.get_viewport_size(), GameWorld.CAMERA_ZOOM)
		world.spawn_pickup("glasses", pos, 15)

	# На этапе «Беговая дорожка» регулярно появляются бонусные врата x2 / x3!
	if String(world.stage_cfg.get("mode", "arena")) == "runner":
		gate_spawn_timer -= delta
		if gate_spawn_timer <= 0.0:
			gate_spawn_timer = randf_range(7.5, 11.5)
			var gpool := GameData.GATE_POOL
			var gx := randf_range(-RunnerMode.ROAD_HALF_W + 62.0, RunnerMode.ROAD_HALF_W - 62.0)
			var gy := world.player.global_position.y - 520.0
			world.spawn_pickup(gpool[randi() % gpool.size()], Vector2(gx, gy), 1)

func _update_chests(delta: float, world: GameWorld) -> void:
	var is_runner := String(world.stage_cfg.get("mode", "arena")) == "runner"
	var alive: Array[WorldChest] = []
	for c in world.chests:
		if not is_instance_valid(c) or c.hp <= 0.0:
			continue
		var offset := c.global_position - world.player.global_position
		if offset.length() > 950.0 or (is_runner and c.global_position.y > world.player.global_position.y + 320.0):
			if is_runner:
				c.global_position = Vector2(randf_range(-RunnerMode.ROAD_HALF_W + 44.0, RunnerMode.ROAD_HALF_W - 44.0), world.player.global_position.y - 480.0)
			else:
				var ang := randf() * TAU
				c.global_position = world.player.global_position + Vector2(cos(ang), sin(ang)) * 340.0
		c.step_chest(delta)
		if is_runner:
			c.global_position.y += RunnerMode.ROAD_SPEED * 0.72 * delta
		alive.append(c)
	world.chests = alive

func _update_pickups(delta: float, world: GameWorld) -> void:
	var kept: Array[Pickup] = []
	var map_magnet := world.player.has_map_wide_magnet()
	var is_runner := String(world.stage_cfg.get("mode", "arena")) == "runner"

	for p in world.pickups:
		if not is_instance_valid(p):
			continue
		var dist := p.global_position.distance_to(world.player.global_position)
		if dist <= world.player.pickup_radius or (map_magnet and p.kind in ["xp", "talon"]):
			p.magnetized = true
		if p.magnetized:
			p.global_position += (world.player.global_position - p.global_position).normalized() * 380.0 * delta
		elif is_runner:
			p.global_position.y += RunnerMode.ROAD_SPEED * delta

		if dist <= 32.0:
			apply_pickup(p, world)
			p.queue_free()
		elif is_runner and p.global_position.y > world.player.global_position.y + 340.0:
			p.queue_free()
		else:
			kept.append(p)
	world.pickups = kept

func apply_pickup(p: Pickup, world: GameWorld) -> void:
	if p.kind == "xp":
		AudioSynth.play_sfx("xp", 0.12, -4.0)
		world.upgrades.gain_xp(p.value, world)
		return
	if p.kind == "talon":
		AudioSynth.play_sfx("talon", 0.06, -3.0)
		world.run_talony += p.value
		world.fx.spawn_damage_text(p.global_position, float(p.value), true, "+%d тал." % p.value)
		return

	var cfg: Dictionary = GameData.PICKUPS.get(p.kind, {})
	if bool(cfg.get("glasses", false)):
		world.player.apply_glasses_pickup()
		var g_tal := maxi(1, int(round(10.0 * GameState.get_talon_bonus_mult())))
		world.run_talony += g_tal
		GameState.total_glasses += 1
		GameState.save_game()
		AudioSynth.play_sfx("talon", 0.02, 0.0)
		world.fx.spawn_particles(p.global_position, SovietTheme.COL_GOLD, 18)
		world.hud.show_wave_banner("ОЧКОВШКИ НАЙДЕНЫ! +10% УРОНА И +%d ТАЛОНОВ!" % g_tal)
		if GameState.total_glasses >= 3:
			GameState.unlock_achievement("glasses_hunter")
		return

	if cfg.has("heal_frac"):
		var heal_amt := world.player.max_hp * float(cfg["heal_frac"]) * world.player.get_heal_mult()
		world.player.hp = minf(world.player.max_hp, world.player.hp + heal_amt)
		world.fx.spawn_damage_text(p.global_position, heal_amt, false, "+%d HP" % int(heal_amt))

	if cfg.has("buff"):
		world.player.add_buff(String(cfg["buff"]))
		var bcol: Color = GameData.BUFFS[cfg["buff"]].get("color", SovietTheme.COL_GOLD)
		world.fx.spawn_particles(p.global_position, bcol, 14)

	AudioSynth.play_sfx(String(cfg.get("sfx", "levelup")), 0.06, -3.0)
	var banner := String(cfg.get("banner", ""))
	if banner != "":
		world.hud.show_wave_banner(banner)

func on_chest_broken(c: WorldChest, world: GameWorld) -> void:
	var pos := c.global_position
	world.chests_broken_run += 1
	GameState.total_chests += 1
	GameState.save_game()

	AudioSynth.play_sfx("revive", 0.05, -4.0)
	world.add_screen_shake(6.0)
	world.fx.spawn_particles(pos, SovietTheme.COL_GOLD, 18)
	world.fx.spawn_particles(pos, Color(0.75, 0.54, 0.28, 1.0), 12)

	var chest_tal := maxi(1, int(round(12.0 * GameState.get_talon_bonus_mult())))
	world.spawn_pickup("talon", pos + Vector2(14.0, -10.0), chest_tal)
	var pool := GameData.RARE_BUFF_POOL
	world.spawn_pickup(pool[randi() % pool.size()], pos + Vector2(-14.0, 10.0), 35)
	world.player.hp = minf(world.player.max_hp, world.player.hp + 15.0 * world.player.get_heal_mult())

	world.hud.show_wave_banner("СУНДУК РАЗБИТ! +%d ТАЛОНОВ И БОНУС!" % chest_tal)
	if GameState.total_chests >= 5:
		GameState.unlock_achievement("chest_breaker")
