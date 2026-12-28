class_name AvoskaWeapon
extends WeaponBase

## Святая авоська: орбитальные банки с огурцами вокруг Бабы Зины.

func update(delta: float, lv: int, player: PlayerBabka, world: GameWorld) -> void:
	var spin_speed := 2.6 + float(lv) * 0.35
	state["angle"] = float(state.get("angle", 0.0)) + delta * spin_speed

	var cds: Dictionary = state.get("hit_cds", {})
	var expired: Array = []
	for k in cds.keys():
		cds[k] = float(cds[k]) - delta
		if float(cds[k]) <= 0.0:
			expired.append(k)
	for k in expired:
		cds.erase(k)
	state["hit_cds"] = cds

	var jars := _get_positions(lv)
	var dmg := (12.0 + float(lv) * 5.5) * player.get_effective_damage_mult()
	var jar_r := 16.0 * player.area_mult

	for e in world.enemies:
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		var key := "e_%d" % e.enemy_id
		if cds.has(key):
			continue
		for jpos in jars:
			if (player.global_position + jpos).distance_to(e.global_position) <= jar_r + e.radius:
				e.take_damage(dmg, (e.global_position - player.global_position).normalized(), 155.0)
				cds[key] = 0.32
				AudioSynth.play_sfx("hit", 0.08, -3.0)
				world.spawn_damage_text(e.global_position, dmg, false)
				break

	for c in world.chests:
		if not is_instance_valid(c) or c.hp <= 0.0:
			continue
		var ckey := "c_%d" % c.get_instance_id()
		if cds.has(ckey):
			continue
		for jpos in jars:
			if (player.global_position + jpos).distance_to(c.global_position) <= jar_r + c.radius:
				c.take_damage(dmg)
				cds[ckey] = 0.32
				AudioSynth.play_sfx("hit", 0.08, -2.0)
				break

func draw_front(canvas: CanvasItem, lv: int, _player: PlayerBabka) -> void:
	for jpos in _get_positions(lv):
		canvas.draw_circle(jpos, 15.0, Color(0.75, 0.92, 0.85, 0.30))
		canvas.draw_rect(Rect2(jpos + Vector2(-8.0, -10.5), Vector2(16.0, 21.0)), Color(0.78, 0.94, 0.86, 0.88), true)
		canvas.draw_line(jpos + Vector2(-3.5, -5.5), jpos + Vector2(-2.0, 7.0), Color(0.20, 0.64, 0.24, 1.0), 4.0)
		canvas.draw_line(jpos + Vector2(3.5, -4.5), jpos + Vector2(2.0, 7.0), Color(0.28, 0.74, 0.30, 1.0), 4.0)
		canvas.draw_rect(Rect2(jpos + Vector2(-8.5, -13.5), Vector2(17.0, 4.0)), Color(0.86, 0.20, 0.18, 1.0), true)
		canvas.draw_rect(Rect2(jpos + Vector2(-8.0, -10.5), Vector2(16.0, 21.0)), Color(0.08, 0.10, 0.12, 1.0), false, 2.0)

func _get_positions(lv: int) -> Array[Vector2]:
	var res: Array[Vector2] = []
	if lv <= 0:
		return res
	var count := mini(5, 1 + lv)
	var orbit_r := 72.0 + float(lv) * 5.0
	var ang0 := float(state.get("angle", 0.0))
	for i in range(count):
		var ang := ang0 + TAU * float(i) / float(count)
		res.append(Vector2(cos(ang) * orbit_r, sin(ang) * orbit_r))
	return res
