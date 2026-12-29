class_name Enemy
extends Node2D

## Универсальный враг и босс, полностью управляемый из GameData.ENEMIES.
## Поддерживает поведения: "chase", "ranged", "charger", "boss_ranged".

signal died(enemy: Enemy)

var enemy_type: String = "upyr"
var display_name: String = "Упырь-сосед"
var ai_mode: String = "chase"
var is_elite: bool = false
var is_boss: bool = false
var is_frenzied: bool = false

var max_hp: float = 30.0
var hp: float = 30.0
var speed: float = 78.0
var damage: float = 10.0
var radius: float = 19.0
var xp_value: int = 10
var talon_chance: float = 0.22
var talon_value: int = 2
var sprite_name: String = "upyr.png"
var sprite_scale: float = 3.1
var walk_prefix: String = ""
var walk_count: int = 0
var walk_fps: float = 8.0
var walk_feet: float = 0.96
var walk_phase: float = 0.0
var facing_left: bool = false
## Покадровые атака и смерть (поля в GameData.ENEMIES). Лист режет tools/walk_cycle.py
## --sets "<boss>_walk_:8,<boss>_attack_:6,<boss>_death_:6" — общий холст + общая линия опоры.
var attack_prefix: String = ""
var attack_count: int = 0
var attack_fps: float = 14.0
var attack_len: float = 0.55
var death_prefix: String = ""
var death_count: int = 0
var death_fps: float = 6.0
var death_len: float = 1.0
var attack_timer: float = 0.0
var death_timer: float = 0.0
var is_dying: bool = false
var melee_anim: float = 1.6
var melee_anim_cd: float = 0.0
var vec_body: Color = Color(0.42, 0.48, 0.41, 1.0)
var vec_eye: Color = Color(0.98, 0.86, 0.16, 1.0)

var knockback_vel: Vector2 = Vector2.ZERO
var slow_timer: float = 0.0
var slow_factor: float = 1.0
var hit_flash: float = 0.0
var anim_t: float = 0.0
var attack_cd: float = 2.2
var charge_cd: float = 4.0
var charge_timer: float = 0.0
var charge_dir: Vector2 = Vector2.DOWN

var enemy_id: int = 0
static var _next_id: int = 1

func setup(p_type: String, p_pos: Vector2, wave_scale: float, level_scale: float, p_elite: bool = false, dmg_scale: float = 1.0, spd_scale: float = 1.0) -> void:
	var cfg := GameData.get_enemy(p_type)
	enemy_id = _next_id
	_next_id += 1
	enemy_type = p_type
	display_name = String(cfg.get("name", p_type))
	ai_mode = String(cfg.get("ai", "chase"))
	global_position = p_pos
	is_boss = bool(cfg.get("is_boss", false))
	is_elite = p_elite or is_boss
	is_frenzied = wave_scale >= 2.2
	anim_t = randf() * TAU
	attack_cd = randf_range(float(cfg.get("fire_min", 1.6)), float(cfg.get("fire_max", 2.8)))
	charge_cd = float(cfg.get("charge_cd", 4.2))

	sprite_name = String(cfg.get("sprite", p_type + ".png"))
	sprite_scale = float(cfg.get("sprite_scale", 3.1))
	walk_prefix = String(cfg.get("walk_prefix", ""))
	walk_count = int(cfg.get("walk_frames", 0))
	walk_fps = float(cfg.get("walk_fps", 8.0))
	walk_feet = float(cfg.get("walk_feet", 0.96))
	walk_phase = randf() * float(maxi(walk_count, 1))
	attack_prefix = String(cfg.get("attack_prefix", ""))
	attack_count = int(cfg.get("attack_frames", 0))
	attack_fps = float(cfg.get("attack_fps", 14.0))
	# attack_fps/death_fps — нижняя граница: окно не короче прогона всех кадров.
	attack_len = maxf(float(cfg.get("attack_len", 0.55)), float(attack_count) / maxf(attack_fps, 1.0))
	death_prefix = String(cfg.get("death_prefix", ""))
	death_count = int(cfg.get("death_frames", 0))
	death_fps = float(cfg.get("death_fps", 6.0))
	death_len = maxf(float(cfg.get("death_len", 1.0)), float(death_count) / maxf(death_fps, 1.0))
	melee_anim = float(cfg.get("melee_anim", 1.6))
	attack_timer = 0.0
	death_timer = 0.0
	is_dying = false
	melee_anim_cd = randf() * melee_anim
	facing_left = false
	vec_body = cfg.get("vec_body", Color(0.42, 0.48, 0.41, 1.0))
	vec_eye = cfg.get("vec_eye", Color(0.98, 0.86, 0.16, 1.0))
	xp_value = int(cfg.get("xp", 10)) * (3 if (p_elite and not is_boss) else 1)
	talon_chance = 1.0 if is_elite else float(cfg.get("talon_chance", 0.22))
	talon_value = int(cfg.get("talon_val", 2)) * (5 if (p_elite and not is_boss) else 1)

	var total_scale := wave_scale * level_scale
	max_hp = float(cfg.get("hp", 28.0)) * total_scale * (1.0 if is_boss else (4.2 if p_elite else 1.0))
	speed = (float(cfg.get("speed", 76.0)) + minf(float(cfg.get("spd_cap", 30.0)), wave_scale * float(cfg.get("spd_gain", 5.0)))) * spd_scale
	damage = (float(cfg.get("dmg", 9.0)) + wave_scale * float(cfg.get("dmg_gain", 1.2))) * dmg_scale * (1.35 if (p_elite and not is_boss) else 1.0)
	radius = float(cfg.get("radius", 19.0)) * (1.42 if (p_elite and not is_boss) else 1.0)

	hp = max_hp
	z_index = 5 if is_boss else 4
	set_process(false)  # `_process` нужен только трупам, доигрывающим каскад смерти

func take_damage(amount: float, knock_dir: Vector2 = Vector2.ZERO, knock_strength: float = 140.0) -> bool:
	if hp <= 0.0 or is_dying:
		return false
	hp -= amount
	hit_flash = 0.11
	if knock_dir.length_squared() > 0.001:
		var resist := 0.15 if is_boss else (0.35 if is_elite else 1.0)
		knockback_vel = knock_dir.normalized() * knock_strength * resist
	if hp <= 0.0:
		died.emit(self)
		_begin_death()
		return true
	return false

## Смерть: вместо мгновенного queue_free() дорабатываем покадровый каскад (`death_prefix`),
## hp остаётся 0 — все проверочные фильтры (`e.hp > 0.0`) уже считают врага мёртвым,
## так что труп не бьёт игрока, не толкается и не целивается оружием.
func _begin_death() -> void:
	if death_prefix == "" or death_count <= 0 or _get_death_frames().is_empty():
		queue_free()
		return
	is_dying = true
	death_timer = death_len
	attack_timer = 0.0
	slow_timer = 0.0
	knockback_vel = Vector2.ZERO
	z_index = 2  # труп уходит под пикапы и живую нечисть, чтобы лут не перекрывался
	set_process(true)
	queue_redraw()
	var hold := death_timer + 0.25
	get_tree().create_timer(hold).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())

func apply_slow(duration: float, factor: float) -> void:
	slow_timer = maxf(slow_timer, duration)
	slow_factor = minf(slow_factor, factor)

func step_enemy(delta: float, player_pos: Vector2, world: Node) -> void:
	hit_flash = maxf(0.0, hit_flash - delta)
	if is_dying or hp <= 0.0:
		return
	var cfg := GameData.get_enemy(enemy_type)
	anim_t += delta * float(cfg.get("anim_spd", 4.2))
	attack_timer = maxf(0.0, attack_timer - delta)
	if walk_prefix != "":
		var rate := walk_fps * (2.2 if charge_timer > 0.0 else 1.0) * (1.5 if _is_enraged() else 1.0)
		walk_phase = fmod(walk_phase + delta * rate, 4096.0)
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
		if slow_timer <= 0.0:
			slow_factor = 1.0

	var to_player := player_pos - global_position
	var dist := to_player.length()
	var dir := to_player / maxf(0.001, dist)
	var cur_speed := speed * slow_factor
	if absf(to_player.x) > 1.0:
		facing_left = to_player.x < 0.0

	## Контактный удар: покадровая атака того же листа, независимо от ИИ (chase/charger/ranged).
	melee_anim_cd -= delta
	if melee_anim_cd <= 0.0 and dist <= radius + 26.0:
		melee_anim_cd = melee_anim
		_play_attack()

	match ai_mode:
		"ranged", "boss_ranged":
			var r_dist := float(cfg.get("range_dist", 230.0))
			if dist < r_dist:
				cur_speed *= 0.18 if ai_mode == "ranged" else 0.45
				attack_cd -= delta
				if attack_cd <= 0.0:
					attack_cd = randf_range(float(cfg.get("fire_min", 2.5)), float(cfg.get("fire_max", 3.4)))
					_play_attack()
					_fire_ranged(dir, world)
		"charger":
			if charge_timer > 0.0:
				charge_timer = maxf(0.0, charge_timer - delta)
				dir = charge_dir
				cur_speed *= 2.4
			else:
				charge_cd -= delta
				if charge_cd <= 0.0 and dist < 380.0:
					charge_cd = float(cfg.get("charge_cd", 4.2))
					charge_timer = 0.55
					charge_dir = dir
					cur_speed *= 2.4
					_play_attack()

	global_position += dir * cur_speed * delta + knockback_vel * delta
	knockback_vel = knockback_vel.lerp(Vector2.ZERO, clampf(delta * 9.0, 0.0, 1.0))
	queue_redraw()

## Покадровый удар: запускается в момент контактного удара, выстрела или тарана и играется
## один раз за `attack_len` секунд. Если кадров в `GameData.ENEMIES` нет — тишина и прежний цикл.
func _play_attack() -> void:
	if attack_count > 0 and attack_prefix != "":
		attack_timer = attack_len  # в setup() оно уже нормировано на attack_frames / attack_fps
		AudioSynth.play_sfx("hit", 0.12, -9.0)
		queue_redraw()

## Труп доигрывает каскад сам, вне `_update_enemies()` (hp = 0 и враг уже исключён из списка).
func _process(delta: float) -> void:
	if not is_dying:
		return
	death_timer = maxf(0.0, death_timer - delta)
	queue_redraw()

func _fire_ranged(dir: Vector2, world: Node) -> void:
	if not world.has_method("spawn_enemy_spit"):
		return
	if ai_mode == "boss_ranged":
		for ang in [-0.28, 0.0, 0.28]:
			world.spawn_enemy_spit(global_position, dir.rotated(ang), damage * 0.75)
	else:
		world.spawn_enemy_spit(global_position, dir, damage * 0.9)

func _is_enraged() -> bool:
	return is_boss and hp > 0.0 and hp < max_hp * 0.34

func _get_walk_frames() -> Array[Texture2D]:
	return SpriteCache.get_frames(walk_prefix, walk_count)

func _get_attack_frames() -> Array[Texture2D]:
	return SpriteCache.get_frames(attack_prefix, attack_count)

func _get_death_frames() -> Array[Texture2D]:
	return SpriteCache.get_frames(death_prefix, death_count)

## Вертикальные ориентиры рисуемой нечисти: аура, тень и полоска HP привязываются к реальному
## спрайту (кадры анимации стоят на «линии опоры»), а не к пузырю радиуса — иначе у боссов
## кольцо болтается на щиколотках, а полоска здоровья ложится на голову.
func _sprite_bounds(r: float, box_h: float, animated: bool, has_tex: bool) -> Vector2:
	if animated:
		return Vector2(r * 0.82 - box_h * walk_feet, r * 0.82)
	if has_tex:
		return Vector2(-box_h * 0.5, box_h * 0.5)
	return Vector2(-r * 1.1, r * 0.9)

func _draw() -> void:
	var wob := sin(anim_t) * 2.6
	var r := radius
	var outline_col := Color(1.0, 0.96, 0.92, 1.0) if hit_flash > 0.0 else Color(0.05, 0.04, 0.07, 1.0)
	var enraged := _is_enraged()
	var frames := _get_walk_frames()
	var tex := SpriteCache.get_tex(sprite_name)
	var box := Vector2(r * sprite_scale, r * sprite_scale)
	var bounds := _sprite_bounds(r, box.y, not frames.is_empty(), tex != null)
	var top := bounds.x
	var bottom := bounds.y
	var body := Vector2(0.0, (top + bottom) * 0.43 + wob * 0.3)
	var feet := Vector2(0.0, bottom - 2.0)
	## Труп: ауры и полоска HP уже не нужны, силуэт и тень дозагрусаются вместе с каскадом.
	var death_frames: Array[Texture2D] = []
	var dprog := 0.0
	var dfade := 1.0
	if is_dying:
		death_frames = _get_death_frames()
		dprog = 1.0 - clampf(death_timer / maxf(0.05, death_len), 0.0, 1.0)
		dfade = 1.0 if dprog < 0.55 else maxf(0.0, 1.0 - (dprog - 0.55) / 0.45)

	if is_boss and not is_dying:
		draw_circle(body, r + 15.0, Color(0.95, 0.14, 0.22, (0.40 if enraged else 0.28) + 0.12 * sin(anim_t * 2.4)))
		draw_arc(body, r + 10.0, 0.0, TAU, 28, SovietTheme.COL_GOLD, 3.2)
		if enraged:
			draw_arc(body, r + 22.0, 0.0, TAU, 32, Color(0.98, 0.44, 0.16, 0.42 + 0.28 * sin(anim_t * 4.2)), 2.4)
			draw_arc(body, r + 27.0, anim_t * 1.6, anim_t * 1.6 + PI * 0.7, 16, Color(0.98, 0.72, 0.24, 0.55), 3.0)
	elif is_elite and not is_dying:
		draw_circle(body, r + 11.0, Color(0.88, 0.16, 0.16, 0.25 + 0.12 * sin(anim_t * 1.8)))
		draw_arc(body, r + 7.5, 0.0, TAU, 24, Color(0.95, 0.25, 0.20, 0.90), 2.5)
	elif is_frenzied and not is_dying:
		draw_arc(body, r + 3.0, 0.0, TAU, 18, Color(0.85, 0.36, 0.16, 0.45), 1.8)

	draw_set_transform(feet, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, r * 0.92, Color(0.03, 0.02, 0.05, 0.52 * dfade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var mod := Color(1.8, 1.7, 1.7, 1.0) if hit_flash > 0.0 else (Color(1.22, 0.86, 0.80, 1.0) if enraged else Color.WHITE)
	var feet_draw := feet + Vector2(0.0, wob * 0.3)
	if not death_frames.is_empty():
		# Каскад смерти: один проход по кадрам (стоячий кадр 0 -> пень/прах), затем дозагрусание.
		var didx := clampi(int(dprog * float(death_frames.size())), 0, death_frames.size() - 1)
		var box_d := box * Vector2(1.0, maxf(0.9, 1.0 - 0.07 * dprog))
		SpriteCache.draw_feet(self, death_frames[didx], feet, box_d, walk_feet, mod * Color(1.0, 1.0, 1.0, dfade), facing_left)
	elif is_dying:
		pass
	elif attack_timer > 0.0:
		var aframes := _get_attack_frames()
		if not aframes.is_empty():
			var ap := 1.0 - clampf(attack_timer / maxf(0.05, attack_len), 0.0, 1.0)
			var aidx := clampi(int(ap * float(aframes.size())), 0, aframes.size() - 1)
			SpriteCache.draw_feet(self, aframes[aidx], feet_draw, box, walk_feet, mod, facing_left)
		elif not frames.is_empty():
			SpriteCache.draw_feet(self, frames[int(walk_phase) % frames.size()], feet_draw, box, walk_feet, mod, facing_left)
	elif not frames.is_empty():
		var idx := int(walk_phase) % frames.size()
		SpriteCache.draw_feet(self, frames[idx], feet_draw, box, walk_feet, mod, facing_left)
	elif tex != null:
		SpriteCache.draw_fitted(self, tex, Vector2(0.0, wob * 0.4), box, mod, facing_left)
	else:
		var body_col := Color(0.95, 0.96, 0.92, 1.0) if hit_flash > 0.0 else vec_body
		draw_circle(Vector2(0.0, wob * 0.5), r * 0.90, body_col)
		draw_arc(Vector2(0.0, wob * 0.5), r * 0.90, 0.0, TAU, 18, outline_col, 2.8)
		var eye_off := r * 0.28
		draw_circle(Vector2(-eye_off, -r * 0.14 + wob * 0.5), maxf(2.8, r * 0.17), vec_eye)
		draw_circle(Vector2(eye_off, -r * 0.14 + wob * 0.5), maxf(2.8, r * 0.17), vec_eye)

	if (hp < max_hp or is_elite) and not is_dying:
		var bw := r * 2.3
		var frac := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		var bar_y := top - 16.0
		draw_rect(Rect2(Vector2(-bw * 0.5, bar_y), Vector2(bw, 5.5)), Color(0.06, 0.05, 0.08, 0.90), true)
		draw_rect(Rect2(Vector2(-bw * 0.5, bar_y), Vector2(bw * frac, 5.5)), SovietTheme.COL_GOLD if is_boss else Color(0.92, 0.20, 0.18, 1.0), true)
		if is_boss:
			draw_rect(Rect2(Vector2(-bw * 0.5, bar_y), Vector2(bw, 5.5)), Color(0.96, 0.92, 0.85, 0.55), false, 1.2)

	if slow_timer > 0.0 and not is_dying:
		draw_arc(Vector2(0.0, bottom + 1.0), r + 5.0, 0.0, TAU, 16, Color(0.32, 0.84, 0.98, 0.78), 2.2)
