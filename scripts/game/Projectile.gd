class_name Projectile
extends Node2D

## Универсальный снаряд (заговор, плевок кикиморы, мандарин, теневой клинок).
## Чтобы добавить новый тип снаряда — допишите 1 ветку в _draw().

var from_player: bool = true
var style: String = "bolt"
var velocity: Vector2 = Vector2.ZERO
var speed: float = 440.0
var damage: float = 18.0
var radius: float = 9.0
var pierce: int = 0
var life: float = 1.8
var hit_ids: Dictionary = {}
var target_enemy: Node2D = null
var trail: Array[Vector2] = []

func setup_custom(p_pos: Vector2, p_dir: Vector2, p_dmg: float, p_speed: float, p_radius: float, p_life: float, p_style: String, p_from_player: bool = true, p_target: Node2D = null, p_pierce: int = 0) -> void:
	global_position = p_pos
	from_player = p_from_player
	style = p_style
	speed = p_speed
	velocity = p_dir.normalized() * p_speed
	damage = p_dmg
	radius = p_radius
	life = p_life
	target_enemy = p_target
	pierce = p_pierce
	z_index = 6

func setup_player_bolt(p_pos: Vector2, p_dir: Vector2, p_dmg: float, p_target: Node2D, p_pierce: int = 0) -> void:
	setup_custom(p_pos, p_dir, p_dmg, 440.0, 9.0, 1.65, "bolt", true, p_target, p_pierce)

func setup_mandarin(p_pos: Vector2, p_dir: Vector2, p_dmg: float, p_pierce: int = 0) -> void:
	setup_custom(p_pos, p_dir, p_dmg, 420.0, 11.0, 1.9, "mandarin", true, null, p_pierce)

func setup_enemy_spit(p_pos: Vector2, p_dir: Vector2, p_dmg: float) -> void:
	setup_custom(p_pos, p_dir, p_dmg, 210.0, 8.0, 2.6, "spit", false)

func step_projectile(delta: float) -> bool:
	life -= delta
	if life <= 0.0:
		return false
	trail.append(global_position)
	if trail.size() > 5:
		trail.pop_front()
	if from_player and is_instance_valid(target_enemy):
		var desired := (target_enemy.global_position - global_position).normalized() * speed
		velocity = velocity.lerp(desired, clampf(delta * 6.5, 0.0, 1.0))
	global_position += velocity * delta
	queue_redraw()
	return true

func _draw() -> void:
	match style:
		"mandarin":
			if trail.size() >= 2:
				var pts := PackedVector2Array()
				for p in trail:
					pts.append(p - global_position)
				pts.append(Vector2.ZERO)
				draw_polyline(pts, Color(1.0, 0.56, 0.12, 0.55), 4.5, true)
			draw_circle(Vector2.ZERO, 13.0, Color(1.0, 0.62, 0.12, 0.28))
			var tex := SpriteCache.get_tex("mandarin.png", "res://assets/sprites/weapons/")
			if tex != null:
				SpriteCache.draw_fitted(self, tex, Vector2.ZERO, Vector2(26.0, 26.0))
				return
			draw_circle(Vector2.ZERO, 8.5, Color(1.0, 0.52, 0.08, 1.0))
			draw_arc(Vector2.ZERO, 8.5, 0.0, TAU, 16, Color(0.18, 0.08, 0.02, 0.9), 1.8)
			draw_circle(Vector2(3.0, -7.5), 3.4, Color(0.24, 0.78, 0.26, 1.0))
			draw_circle(Vector2(-2.5, -2.5), 2.0, Color(1.0, 0.92, 0.65, 0.85))
		"spit":
			draw_line(-velocity.normalized() * 10.0, Vector2.ZERO, Color(0.32, 0.68, 0.22, 0.65), 5.0)
			draw_circle(Vector2.ZERO, 10.0, Color(0.38, 0.85, 0.26, 0.26))
			draw_circle(Vector2.ZERO, 6.2, Color(0.55, 0.96, 0.32, 1.0))
			draw_circle(Vector2(-1.5, -1.5), 2.0, Color(0.90, 1.0, 0.75, 0.95))
		_:
			if trail.size() >= 2:
				var pts := PackedVector2Array()
				for p in trail:
					pts.append(p - global_position)
				pts.append(Vector2.ZERO)
				draw_polyline(pts, Color(0.95, 0.35, 0.22, 0.72), 4.0, true)
			draw_circle(Vector2.ZERO, 11.0, Color(0.95, 0.78, 0.25, 0.28))
			draw_circle(Vector2.ZERO, 5.5, Color(1.0, 0.95, 0.75, 1.0))
