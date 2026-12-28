class_name Projectile
extends Node2D

## Снаряды: святая вода / заговор бабки (from_player=true) и плевок кикиморы (from_player=false).

var from_player: bool = true
var velocity: Vector2 = Vector2.ZERO
var damage: float = 18.0
var radius: float = 9.0
var pierce: int = 0
var life: float = 1.8
var hit_ids: Dictionary = {}
var target_enemy: Node2D = null
var trail: Array[Vector2] = []

func setup_player_bolt(p_pos: Vector2, p_dir: Vector2, p_dmg: float, p_target: Node2D, p_pierce: int = 0) -> void:
	from_player = true
	global_position = p_pos
	velocity = p_dir.normalized() * 440.0
	damage = p_dmg
	radius = 9.0
	pierce = p_pierce
	life = 1.65
	target_enemy = p_target
	z_index = 6

func setup_enemy_spit(p_pos: Vector2, p_dir: Vector2, p_dmg: float) -> void:
	from_player = false
	global_position = p_pos
	velocity = p_dir.normalized() * 210.0
	damage = p_dmg
	radius = 8.0
	life = 2.6
	z_index = 6

func step_projectile(delta: float) -> bool:
	# Возвращает false, если снаряд нужно удалить
	life -= delta
	if life <= 0.0:
		return false

	trail.append(global_position)
	if trail.size() > 5:
		trail.pop_front()

	if from_player and is_instance_valid(target_enemy):
		var desired := (target_enemy.global_position - global_position).normalized() * 440.0
		velocity = velocity.lerp(desired, clampf(delta * 6.5, 0.0, 1.0))

	global_position += velocity * delta
	queue_redraw()
	return true

func _draw() -> void:
	if from_player:
		# Электрический заговор бабки (золото + алый след)
		if trail.size() >= 2:
			var local_pts := PackedVector2Array()
			for p in trail:
				local_pts.append(p - global_position)
			local_pts.append(Vector2.ZERO)
			draw_polyline(local_pts, Color(0.95, 0.35, 0.22, 0.72), 4.0, true)
		draw_circle(Vector2.ZERO, 11.0, Color(0.95, 0.78, 0.25, 0.28))
		draw_circle(Vector2.ZERO, 5.5, Color(1.0, 0.95, 0.75, 1.0))
	else:
		# Болотный плевок кикиморы
		var back := -velocity.normalized() * 10.0
		draw_line(back, Vector2.ZERO, Color(0.32, 0.68, 0.22, 0.65), 5.0)
		draw_circle(Vector2.ZERO, 10.0, Color(0.38, 0.85, 0.26, 0.26))
		draw_circle(Vector2.ZERO, 6.2, Color(0.55, 0.96, 0.32, 1.0))
		draw_circle(Vector2(-1.5, -1.5), 2.0, Color(0.90, 1.0, 0.75, 0.95))
