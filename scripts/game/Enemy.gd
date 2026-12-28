class_name Enemy
extends Node2D

## Хтоническая славянская нечисть: Упырь-сосед, Дворовый чёрт, Кикимора из подвала (+ Элитные версии).

signal died(enemy: Enemy)

var enemy_type: String = "upyr"
var display_name: String = "Упырь-сосед"
var is_elite: bool = false

var max_hp: float = 30.0
var hp: float = 30.0
var speed: float = 78.0
var damage: float = 10.0
var radius: float = 19.0

var knockback_vel: Vector2 = Vector2.ZERO
var slow_timer: float = 0.0
var slow_factor: float = 1.0
var hit_flash: float = 0.0
var anim_t: float = 0.0
var attack_cd: float = 2.2

var enemy_id: int = 0
static var _next_id: int = 1

var is_frenzied: bool = false

func setup(p_type: String, p_pos: Vector2, wave_scale: float, level_scale: float, p_elite: bool = false, dmg_scale: float = 1.0, spd_scale: float = 1.0) -> void:
	enemy_id = _next_id
	_next_id += 1
	enemy_type = p_type
	global_position = p_pos
	is_elite = p_elite
	is_frenzied = wave_scale >= 2.2
	anim_t = randf() * TAU
	attack_cd = randf_range(1.6, 2.8)

	var total_scale := wave_scale * level_scale
	match enemy_type:
		"upyr":
			display_name = "Упырь-сосед"
			max_hp = 28.0 * total_scale
			speed = (76.0 + minf(30.0, wave_scale * 5.0)) * spd_scale
			damage = (9.0 + wave_scale * 1.2) * dmg_scale
			radius = 19.0
		"chert":
			display_name = "Дворовый чёрт"
			max_hp = 18.0 * total_scale
			speed = (114.0 + minf(38.0, wave_scale * 6.0)) * spd_scale
			damage = (8.0 + wave_scale * 1.0) * dmg_scale
			radius = 15.0
		"kikimora":
			display_name = "Кикимора"
			max_hp = 36.0 * total_scale
			speed = (62.0 + minf(22.0, wave_scale * 3.5)) * spd_scale
			damage = (11.0 + wave_scale * 1.4) * dmg_scale
			radius = 19.0

	if is_elite:
		max_hp *= 4.2
		damage *= 1.35
		radius *= 1.42

	hp = max_hp
	z_index = 4

func take_damage(amount: float, knock_dir: Vector2 = Vector2.ZERO, knock_strength: float = 140.0) -> bool:
	if hp <= 0.0:
		return false
	hp -= amount
	hit_flash = 0.11
	if knock_dir.length_squared() > 0.001:
		var resist: float = 0.35 if is_elite else 1.0
		knockback_vel = knock_dir.normalized() * knock_strength * resist
	if hp <= 0.0:
		died.emit(self)
		queue_free()
		return true
	return false

func apply_slow(duration: float, factor: float) -> void:
	slow_timer = maxf(slow_timer, duration)
	slow_factor = minf(slow_factor, factor)

func step_enemy(delta: float, player_pos: Vector2, game_world: Node) -> void:
	anim_t += delta * (6.0 if enemy_type == "chert" else 4.2)
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
		if slow_timer <= 0.0:
			slow_factor = 1.0

	var to_player: Vector2 = player_pos - global_position
	var dist: float = to_player.length()
	var dir: Vector2 = to_player / maxf(0.001, dist)

	var cur_speed: float = speed * slow_factor
	if enemy_type == "kikimora" and dist < 230.0:
		cur_speed *= 0.18
		attack_cd -= delta
		if attack_cd <= 0.0:
			attack_cd = randf_range(2.5, 3.4)
			if game_world.has_method("spawn_enemy_spit"):
				game_world.spawn_enemy_spit(global_position, dir, damage * 0.9)

	global_position += dir * cur_speed * delta
	global_position += knockback_vel * delta
	knockback_vel = knockback_vel.lerp(Vector2.ZERO, clampf(delta * 9.0, 0.0, 1.0))

	queue_redraw()

func _draw() -> void:
	var wob: float = sin(anim_t) * 2.6
	var r: float = radius
	var outline_col := Color(1.0, 0.96, 0.92, 1.0) if hit_flash > 0.0 else Color(0.05, 0.04, 0.07, 1.0)

	# Аура озверевшей нечисти на высоких волнах и элиты
	if is_elite:
		var pulse: float = 0.25 + 0.12 * sin(anim_t * 1.8)
		draw_circle(Vector2.ZERO, r + 11.0, Color(0.88, 0.16, 0.16, pulse))
		draw_arc(Vector2.ZERO, r + 7.5, 0.0, TAU, 24, Color(0.95, 0.25, 0.20, 0.90), 2.5)
	elif is_frenzied:
		draw_arc(Vector2.ZERO, r + 3.0, 0.0, TAU, 18, Color(0.85, 0.36, 0.16, 0.45), 1.8)

	# Тень на асфальте
	draw_circle(Vector2(0.0, r * 0.80), r * 0.84, Color(0.03, 0.02, 0.05, 0.52))

	var tex_name := enemy_type + ".png"
	var tex := SpriteCache.get_tex(tex_name)
	if tex != null:
		var mod := Color(1.8, 1.7, 1.7, 1.0) if hit_flash > 0.0 else Color(1, 1, 1, 1)
		var sz: float = r * 3.1
		SpriteCache.draw_fitted(self, tex, Vector2(0.0, wob * 0.4), Vector2(sz, sz), mod, false)
	else:
		if enemy_type == "upyr":
			var body_col := Color(0.92, 0.94, 0.90, 1.0) if hit_flash > 0.0 else Color(0.42, 0.48, 0.41, 1.0)
			var shirt_col := Color(0.88, 0.85, 0.78, 1.0) if hit_flash <= 0.0 else Color(1, 1, 1, 1)
			draw_line(Vector2(-r * 0.85, -2.0 + wob), Vector2(-r * 1.18, -7.0 + wob), body_col, 4.8)
			draw_line(Vector2(r * 0.85, -2.0 - wob), Vector2(r * 1.18, -7.0 - wob), body_col, 4.8)
			draw_circle(Vector2(0.0, wob * 0.5), r * 0.88, body_col)
			draw_rect(Rect2(Vector2(-r * 0.62, 0.0 + wob * 0.5), Vector2(r * 1.24, r * 0.62)), shirt_col, true)
			draw_arc(Vector2(0.0, wob * 0.5), r * 0.88, 0.0, TAU, 18, outline_col, 2.5)
			draw_circle(Vector2(-5.2, -3.2 + wob * 0.5), 3.3, Color(0.98, 0.86, 0.16, 1.0))
			draw_circle(Vector2(5.2, -3.2 + wob * 0.5), 3.3, Color(0.98, 0.86, 0.16, 1.0))

		elif enemy_type == "chert":
			var body_col := Color(1.0, 0.88, 0.88, 1.0) if hit_flash > 0.0 else Color(0.62, 0.18, 0.30, 1.0)
			draw_line(Vector2(-6.0, -r * 0.6), Vector2(-10.5, -r * 1.38 + wob), Color(0.92, 0.82, 0.68, 1.0), 3.0)
			draw_line(Vector2(6.0, -r * 0.6), Vector2(10.5, -r * 1.38 - wob), Color(0.92, 0.82, 0.68, 1.0), 3.0)
			draw_circle(Vector2(0.0, wob * 0.5), r * 0.90, body_col)
			draw_arc(Vector2(0.0, wob * 0.5), r * 0.90, 0.0, TAU, 16, outline_col, 2.5)
			draw_circle(Vector2(-4.5, -1.8 + wob * 0.5), 2.9, Color(1.0, 0.64, 0.12, 1.0))
			draw_circle(Vector2(4.5, -1.8 + wob * 0.5), 2.9, Color(1.0, 0.64, 0.12, 1.0))

		else:
			var body_col := Color(0.90, 1.0, 0.88, 1.0) if hit_flash > 0.0 else Color(0.24, 0.48, 0.30, 1.0)
			draw_circle(Vector2(0.0, wob * 0.5), r * 0.92, body_col)
			for i in range(-2, 3):
				var hx: float = float(i) * 5.8
				draw_line(Vector2(hx, -r * 0.72 + wob), Vector2(hx + wob * 0.45, r * 0.88), Color(0.12, 0.26, 0.15, 0.95), 2.8)
			draw_arc(Vector2(0.0, wob * 0.5), r * 0.92, 0.0, TAU, 18, outline_col, 2.5)
			draw_circle(Vector2(-5.2, -2.5 + wob * 0.5), 3.2, Color(0.68, 1.0, 0.28, 1.0))
			draw_circle(Vector2(5.2, -2.5 + wob * 0.5), 3.2, Color(0.68, 1.0, 0.28, 1.0))

	# Полоска HP для раненых и элитных
	if hp < max_hp or is_elite:
		var bw: float = r * 2.2
		var frac := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		var bar_y: float = -r - 12.0
		draw_rect(Rect2(Vector2(-bw * 0.5, bar_y), Vector2(bw, 5.0)), Color(0.06, 0.05, 0.08, 0.90), true)
		draw_rect(Rect2(Vector2(-bw * 0.5, bar_y), Vector2(bw * frac, 5.0)), Color(0.92, 0.20, 0.18, 1.0), true)

	if slow_timer > 0.0:
		draw_arc(Vector2.ZERO, r + 3.5, 0.0, TAU, 16, Color(0.32, 0.84, 0.98, 0.78), 2.2)
