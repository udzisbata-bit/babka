class_name WeaponBase
extends RefCounted

## Базовый класс для всех оружий и особых способностей (Strategy Pattern).
## Выносит общие циклы урона по врагам и сундукам, чтобы новое оружие писалось в 40–70 строк.

var id: String = ""
var cd: float = 0.0
var state: Dictionary = {}

func update(_delta: float, _lv: int, _player: PlayerBabka, _world: GameWorld) -> void:
	pass

func draw_back(_canvas: CanvasItem, _lv: int, _player: PlayerBabka) -> void:
	pass

func draw_front(_canvas: CanvasItem, _lv: int, _player: PlayerBabka) -> void:
	pass

func get_aim_dir(player: PlayerBabka, world: GameWorld, max_dist: float = 240.0) -> Vector2:
	var target := world.find_nearest_enemy(player.global_position, max_dist)
	if target != null:
		return (target.global_position - player.global_position).normalized()
	return player.get_default_aim_dir()

func hit_area(center: Vector2, radius: float, dmg: float, world: GameWorld, knock: float = 140.0, slow_dur: float = 0.0, slow_fac: float = 1.0) -> int:
	var hits := 0
	for e in world.enemies:
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		if center.distance_to(e.global_position) <= radius + e.radius:
			var dir := (e.global_position - center).normalized()
			if slow_dur > 0.0:
				e.apply_slow(slow_dur, slow_fac)
			e.take_damage(dmg, dir, knock)
			world.spawn_damage_text(e.global_position, dmg, false)
			hits += 1
	for c in world.chests:
		if is_instance_valid(c) and c.hp > 0.0 and center.distance_to(c.global_position) <= radius + c.radius:
			c.take_damage(dmg)
			hits += 1
	return hits

func hit_cone(center: Vector2, radius: float, aim_dir: Vector2, cone_dot: float, both_sides: bool, dmg: float, world: GameWorld, knock: float = 210.0) -> int:
	var hits := 0
	for e in world.enemies:
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		var off := e.global_position - center
		var dist := off.length()
		if dist <= radius + e.radius:
			var dir := off / maxf(0.001, dist)
			if both_sides or dir.dot(aim_dir) >= cone_dot:
				e.take_damage(dmg, dir, knock)
				world.spawn_damage_text(e.global_position, dmg, false)
				hits += 1
	for c in world.chests:
		if not is_instance_valid(c) or c.hp <= 0.0:
			continue
		var off_c := c.global_position - center
		var dist_c := off_c.length()
		if dist_c <= radius + c.radius:
			var dir_c := off_c / maxf(0.001, dist_c)
			if both_sides or dir_c.dot(aim_dir) >= cone_dot:
				c.take_damage(dmg)
				hits += 1
	return hits
