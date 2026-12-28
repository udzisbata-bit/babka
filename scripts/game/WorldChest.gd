class_name WorldChest
extends Node2D

## Разрушаемый советский ящик / сундук с припасами во дворе.

signal broken(chest: WorldChest)

var max_hp: float = 45.0
var hp: float = 45.0
var radius: float = 22.0
var hit_flash: float = 0.0
var shake_t: float = 0.0
var life_time: float = 0.0
var chest_kind: int = 0 # 0 = ящик, 1 = бочка с соленьями

func setup(p_pos: Vector2, p_hp: float = 45.0) -> void:
	global_position = p_pos
	max_hp = p_hp
	hp = p_hp
	chest_kind = randi() % 2
	z_index = 4

func take_damage(amount: float) -> bool:
	if hp <= 0.0:
		return false
	hp -= amount
	hit_flash = 0.12
	shake_t = 0.18
	if hp <= 0.0:
		broken.emit(self)
		queue_free()
		return true
	return false

func step_chest(delta: float) -> void:
	life_time += delta
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
	if shake_t > 0.0:
		shake_t = maxf(0.0, shake_t - delta)
	queue_redraw()

func _draw() -> void:
	var sx := sin(life_time * 60.0) * (4.0 if shake_t > 0.0 else 0.0)
	var pos := Vector2(sx, 0.0)

	# Мягкое золотистое свечение, чтобы сундук было хорошо видно на дворе
	var glow_a := 0.18 + 0.10 * sin(life_time * 4.5)
	draw_circle(pos, radius + 11.0, Color(0.95, 0.74, 0.24, glow_a))
	draw_circle(Vector2(0.0, 16.0), 19.0, Color(0.03, 0.02, 0.05, 0.50))

	var tex := SpriteCache.get_tex("chest.png")
	if tex != null:
		var mod := Color(1.6, 1.5, 1.4, 1.0) if hit_flash > 0.0 else Color(1, 1, 1, 1)
		SpriteCache.draw_fitted(self, tex, pos, Vector2(54.0, 54.0), mod)
	else:
		var outline := Color(1.0, 0.96, 0.88, 1.0) if hit_flash > 0.0 else Color(0.06, 0.05, 0.08, 1.0)
		if chest_kind == 0:
			# Деревянный советский ящик с красной звездой / штампом
			var wood := Color(0.95, 0.88, 0.75, 1.0) if hit_flash > 0.0 else Color(0.58, 0.42, 0.22, 1.0)
			var plank := Color(0.45, 0.31, 0.15, 1.0)
			var r := Rect2(pos + Vector2(-20.0, -16.0), Vector2(40.0, 32.0))
			draw_rect(r, wood, true)
			draw_line(pos + Vector2(-20.0, -5.0), pos + Vector2(20.0, -5.0), plank, 2.2)
			draw_line(pos + Vector2(-20.0, 6.0), pos + Vector2(20.0, 6.0), plank, 2.2)
			# Железные уголки и красная печать
			draw_rect(Rect2(pos + Vector2(-20.0, -16.0), Vector2(6.0, 6.0)), Color(0.28, 0.28, 0.32, 1.0), true)
			draw_rect(Rect2(pos + Vector2(14.0, -16.0), Vector2(6.0, 6.0)), Color(0.28, 0.28, 0.32, 1.0), true)
			draw_rect(Rect2(pos + Vector2(-20.0, 10.0), Vector2(6.0, 6.0)), Color(0.28, 0.28, 0.32, 1.0), true)
			draw_rect(Rect2(pos + Vector2(14.0, 10.0), Vector2(6.0, 6.0)), Color(0.28, 0.28, 0.32, 1.0), true)
			draw_circle(pos + Vector2(0.0, 0.0), 6.5, Color(0.84, 0.18, 0.16, 1.0))
			draw_rect(r, outline, false, 2.5)
		else:
			# Бочка с соленьями
			var barrel := Color(0.95, 0.88, 0.75, 1.0) if hit_flash > 0.0 else Color(0.52, 0.34, 0.18, 1.0)
			draw_circle(pos, 19.0, barrel)
			draw_arc(pos, 19.0, 0.0, TAU, 22, Color(0.22, 0.22, 0.26, 1.0), 4.0)
			draw_arc(pos, 19.0, 0.0, TAU, 22, outline, 2.0)
			draw_circle(pos, 8.0, Color(0.24, 0.62, 0.26, 0.85))

	# Полоска HP сундука
	if hp < max_hp:
		var bw := 44.0
		var frac := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		draw_rect(Rect2(Vector2(-bw * 0.5, -28.0), Vector2(bw, 5.5)), Color(0.08, 0.06, 0.10, 0.9), true)
		draw_rect(Rect2(Vector2(-bw * 0.5, -28.0), Vector2(bw * frac, 5.5)), SovietTheme.COL_GOLD, true)
