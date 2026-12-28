class_name Weapons
extends RefCounted

## Угол длинной оси скалки на спрайте skalka.png (рад, ~ -41.2°)
const PIN_AXIS_ANGLE := -0.719

## Система оружия и улучшений Бабы Зины (бьёт нечисть И разбивает сундуки/ящики!).

var skalka_cd: float = 0.0
var skalka_slash_timer: float = 0.0
var skalka_slash_radius: float = 115.0
var skalka_slash_both: bool = false
var skalka_dir: Vector2 = Vector2.RIGHT

var avoska_angle: float = 0.0
var avoska_hit_cooldowns: Dictionary = {}

var magnitofon_cd: float = 0.8
var sound_rings: Array[Dictionary] = []

var zagovor_cd: float = 0.4

func get_avoska_positions(player: Node2D) -> Array[Vector2]:
	var lv: int = int(player.weapon_levels.get("avoska", 0))
	var res: Array[Vector2] = []
	if lv <= 0:
		return res
	var count := mini(5, 1 + lv)
	var orbit_r: float = 72.0 + float(lv) * 5.0
	for i in range(count):
		var ang: float = avoska_angle + (TAU * float(i) / float(count))
		res.append(Vector2(cos(ang) * orbit_r, sin(ang) * orbit_r))
	return res

func update(delta: float, player: Node2D, game_world: Node) -> void:
	var cd_mult: float = player.get_effective_cooldown_mult()
	var dmg_mult: float = player.get_effective_damage_mult()
	var area_mult: float = player.area_mult

	# 1. СКАЛКА
	var sk_lv: int = int(player.weapon_levels.get("skalka", 0))
	if sk_lv > 0:
		if skalka_slash_timer > 0.0:
			skalka_slash_timer = maxf(0.0, skalka_slash_timer - delta)
		skalka_cd -= delta
		if skalka_cd <= 0.0:
			var base_cd: float = maxf(0.42, 1.08 - float(sk_lv) * 0.11)
			skalka_cd = base_cd * cd_mult
			_fire_skalka(sk_lv, dmg_mult, area_mult, player, game_world)

	# 2. СВЯТАЯ АВОСЬКА
	var av_lv: int = int(player.weapon_levels.get("avoska", 0))
	if av_lv > 0:
		var spin_speed: float = 2.6 + float(av_lv) * 0.35
		avoska_angle += delta * spin_speed
		var expired: Array = []
		for eid in avoska_hit_cooldowns.keys():
			avoska_hit_cooldowns[eid] = float(avoska_hit_cooldowns[eid]) - delta
			if float(avoska_hit_cooldowns[eid]) <= 0.0:
				expired.append(eid)
		for eid in expired:
			avoska_hit_cooldowns.erase(eid)

		var jars := get_avoska_positions(player)
		var av_dmg: float = (12.0 + float(av_lv) * 5.5) * dmg_mult
		var jar_r: float = 16.0 * area_mult
		for e in game_world.enemies:
			if not is_instance_valid(e) or e.hp <= 0.0:
				continue
			var key := "e_%d" % int(e.enemy_id)
			if avoska_hit_cooldowns.has(key):
				continue
			for jpos in jars:
				var world_jpos: Vector2 = player.global_position + jpos
				if world_jpos.distance_to(e.global_position) <= jar_r + e.radius:
					var knock: Vector2 = (e.global_position - player.global_position).normalized()
					e.take_damage(av_dmg, knock, 155.0)
					avoska_hit_cooldowns[key] = 0.32
					AudioSynth.play_sfx("hit", 0.08, -3.0)
					game_world.spawn_damage_text(e.global_position, av_dmg, false)
					break

		# Авоська также разбивает ящики/сундуки
		for c in game_world.chests:
			if not is_instance_valid(c) or c.hp <= 0.0:
				continue
			var ckey := "c_%d" % c.get_instance_id()
			if avoska_hit_cooldowns.has(ckey):
				continue
			for jpos in jars:
				var world_jpos: Vector2 = player.global_position + jpos
				if world_jpos.distance_to(c.global_position) <= jar_r + c.radius:
					c.take_damage(av_dmg)
					avoska_hit_cooldowns[ckey] = 0.32
					AudioSynth.play_sfx("hit", 0.08, -2.0)
					break

	# 3. МАГНИТОФОН «ВЕСНА»
	var mag_lv: int = int(player.weapon_levels.get("magnitofon", 0))
	if mag_lv > 0:
		magnitofon_cd -= delta
		if magnitofon_cd <= 0.0:
			var base_cd: float = maxf(1.15, 2.75 - float(mag_lv) * 0.25)
			magnitofon_cd = base_cd * cd_mult
			_fire_magnitofon(mag_lv, dmg_mult, area_mult, player, game_world)

	var keep_rings: Array[Dictionary] = []
	for ring in sound_rings:
		var cur_r: float = float(ring["radius"]) + delta * 320.0
		var max_r: float = float(ring["max_radius"])
		if cur_r < max_r:
			ring["radius"] = cur_r
			ring["alpha"] = clampf(1.0 - (cur_r / max_r), 0.0, 1.0)
			keep_rings.append(ring)
	sound_rings = keep_rings

	# 4. СВЯТАЯ ВОДА / ЗАГОВОР
	var zag_lv: int = int(player.weapon_levels.get("zagovor", 0))
	if zag_lv > 0:
		zagovor_cd -= delta
		if zagovor_cd <= 0.0:
			var base_cd: float = maxf(0.45, 1.35 - float(zag_lv) * 0.14)
			zagovor_cd = base_cd * cd_mult
			_fire_zagovor(zag_lv, dmg_mult, player, game_world)

func _fire_skalka(lv: int, dmg_mult: float, area_mult: float, player: Node2D, game_world: Node) -> void:
	var target: Enemy = game_world.find_nearest_enemy(player.global_position, 220.0)
	if target != null:
		skalka_dir = (target.global_position - player.global_position).normalized()
	else:
		skalka_dir = player.facing_dir

	skalka_slash_radius = (104.0 + float(lv) * 14.0) * area_mult
	skalka_slash_both = (lv >= 4)
	skalka_slash_timer = 0.20

	var dmg: float = (18.0 + float(lv) * 7.5) * dmg_mult
	var cone_dot: float = 0.15 if skalka_slash_both else -0.05

	for e in game_world.enemies:
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		var offset: Vector2 = e.global_position - player.global_position
		var dist: float = offset.length()
		if dist <= skalka_slash_radius + e.radius:
			var dir_to_e: Vector2 = offset / maxf(0.001, dist)
			if skalka_slash_both or dir_to_e.dot(skalka_dir) >= cone_dot:
				e.take_damage(dmg, dir_to_e, 210.0)
				game_world.spawn_damage_text(e.global_position, dmg, false)

	# Скалка также ломает сундуки!
	for c in game_world.chests:
		if not is_instance_valid(c) or c.hp <= 0.0:
			continue
		var offset_c: Vector2 = c.global_position - player.global_position
		var dist_c: float = offset_c.length()
		if dist_c <= skalka_slash_radius + c.radius:
			var dir_c: Vector2 = offset_c / maxf(0.001, dist_c)
			if skalka_slash_both or dir_c.dot(skalka_dir) >= cone_dot:
				c.take_damage(dmg)

	AudioSynth.play_sfx("hit", 0.09, 0.0)
	game_world.add_screen_shake(3.0)

func _fire_magnitofon(lv: int, dmg_mult: float, area_mult: float, player: Node2D, game_world: Node) -> void:
	var max_r: float = (145.0 + float(lv) * 24.0) * area_mult
	var dmg: float = (14.0 + float(lv) * 5.0) * dmg_mult
	var slow_fac: float = maxf(0.45, 0.72 - float(lv) * 0.05)

	sound_rings.append({
		"radius": 18.0,
		"max_radius": max_r,
		"alpha": 1.0
	})

	for e in game_world.enemies:
		if not is_instance_valid(e) or e.hp <= 0.0:
			continue
		var dist: float = e.global_position.distance_to(player.global_position)
		if dist <= max_r + e.radius:
			var knock: Vector2 = (e.global_position - player.global_position).normalized()
			e.apply_slow(2.4, slow_fac)
			e.take_damage(dmg, knock, 100.0)
			game_world.spawn_damage_text(e.global_position, dmg, false)

	for c in game_world.chests:
		if not is_instance_valid(c) or c.hp <= 0.0:
			continue
		var dist_c: float = c.global_position.distance_to(player.global_position)
		if dist_c <= max_r + c.radius:
			c.take_damage(dmg)

	AudioSynth.play_sfx("wave", 0.04, -1.0)
	game_world.add_screen_shake(2.2)

func _fire_zagovor(lv: int, dmg_mult: float, player: Node2D, game_world: Node) -> void:
	var bolts: int = mini(4, 1 + (lv / 2))
	var dmg: float = (19.0 + float(lv) * 7.0) * dmg_mult
	var pierce: int = 1 if lv >= 5 else 0
	var targets: Array = game_world.find_nearest_enemies(player.global_position, 420.0, bolts)
	if targets.is_empty():
		return

	for i in range(targets.size()):
		var t: Node2D = targets[i]
		if not is_instance_valid(t):
			continue
		var dir: Vector2 = (t.global_position - player.global_position).normalized()
		var spread: float = 0.0 if targets.size() == 1 else (float(i) - float(targets.size() - 1) * 0.5) * 0.16
		game_world.spawn_player_bolt(player.global_position, dir.rotated(spread), dmg, t, pierce)

	AudioSynth.play_sfx("zap", 0.10, -2.0)

func draw_back_auras(canvas: Node2D, _player: Node2D) -> void:
	for ring in sound_rings:
		var r: float = float(ring["radius"])
		var a: float = float(ring["alpha"])
		canvas.draw_arc(Vector2.ZERO, r, 0.0, TAU, 42, Color(0.28, 0.82, 0.96, a * 0.80), 5.0, true)
		canvas.draw_arc(Vector2.ZERO, maxf(4.0, r - 9.0), 0.0, TAU, 42, Color(0.86, 0.20, 0.18, a * 0.48), 2.4, true)

func draw_front_weapons(canvas: Node2D, player: Node2D) -> void:
	var jars := get_avoska_positions(player)
	for jpos in jars:
		canvas.draw_circle(jpos, 15.0, Color(0.75, 0.92, 0.85, 0.30))
		canvas.draw_rect(Rect2(jpos + Vector2(-8.0, -10.5), Vector2(16.0, 21.0)), Color(0.78, 0.94, 0.86, 0.88), true)
		canvas.draw_line(jpos + Vector2(-3.5, -5.5), jpos + Vector2(-2.0, 7.0), Color(0.20, 0.64, 0.24, 1.0), 4.0)
		canvas.draw_line(jpos + Vector2(3.5, -4.5), jpos + Vector2(2.0, 7.0), Color(0.28, 0.74, 0.30, 1.0), 4.0)
		canvas.draw_rect(Rect2(jpos + Vector2(-8.5, -13.5), Vector2(17.0, 4.0)), Color(0.86, 0.20, 0.18, 1.0), true)
		canvas.draw_rect(Rect2(jpos + Vector2(-8.0, -10.5), Vector2(16.0, 21.0)), Color(0.08, 0.10, 0.12, 1.0), false, 2.0)

	if skalka_slash_timer > 0.0:
		var progress: float = 1.0 - (skalka_slash_timer / 0.20)
		var alpha: float = clampf(1.0 - progress, 0.0, 1.0)
		var base_ang: float = skalka_dir.angle()
		var r: float = skalka_slash_radius
		var sweep_start: float = base_ang - 1.35
		var sweep_end: float = base_ang + 1.35
		canvas.draw_arc(Vector2.ZERO, r * (0.85 + 0.15 * progress), sweep_start, sweep_end, 22, Color(0.95, 0.24, 0.20, alpha * 0.88), 11.0, true)
		canvas.draw_arc(Vector2.ZERO, r * (0.78 + 0.14 * progress), sweep_start + 0.15, sweep_end - 0.15, 20, Color(0.98, 0.94, 0.84, alpha * 0.96), 5.0, true)
		if skalka_slash_both:
			canvas.draw_arc(Vector2.ZERO, r * (0.85 + 0.15 * progress), sweep_start + PI, sweep_end + PI, 22, Color(0.95, 0.24, 0.20, alpha * 0.88), 11.0, true)
			canvas.draw_arc(Vector2.ZERO, r * (0.78 + 0.14 * progress), sweep_start + PI + 0.15, sweep_end + PI - 0.15, 20, Color(0.98, 0.94, 0.84, alpha * 0.96), 5.0, true)

		# Спрайт скалки (skalka.png): пролетает по дуге удара
		var pin_tex := SpriteCache.get_tex("skalka.png")
		if pin_tex != null:
			var pin_ang: float = base_ang + lerpf(-1.25, 1.25, progress)
			_draw_pin_sprite(canvas, pin_tex, pin_ang, r, alpha)
			if skalka_slash_both:
				_draw_pin_sprite(canvas, pin_tex, pin_ang + PI, r, alpha)

func _draw_pin_sprite(canvas: CanvasItem, tex: Texture2D, ang: float, radius: float, alpha: float) -> void:
	# Скалка нарисована по диагонали — доворачиваем ось под направление удара
	var tw: float = float(tex.get_width())
	var th: float = float(tex.get_height())
	var diag: float = sqrt(tw * tw + th * th)
	var k: float = (radius * 0.95) / diag
	var center: Vector2 = Vector2(cos(ang), sin(ang)) * (radius * 0.52)
	canvas.draw_set_transform(center, ang - PIN_AXIS_ANGLE, Vector2.ONE)
	canvas.draw_texture_rect(tex, Rect2(Vector2(-tw * k * 0.5, -th * k * 0.5), Vector2(tw * k, th * k)), false, Color(1.0, 1.0, 1.0, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func get_upgrade_catalog() -> Dictionary:
	return {
		"skalka": {
			"kind": "weapon",
			"title": "Скалка",
			"tag": "БЫТ",
			"color": Color(0.86, 0.24, 0.20, 1.0),
			"desc": "Круговой удар вблизи, мощно отбрасывает нечисть и ломает сундуки. С 4 ур. бьёт в обе стороны!"
		},
		"avoska": {
			"kind": "weapon",
			"title": "Святая авоська",
			"tag": "ОРБИТА",
			"color": Color(0.32, 0.80, 0.48, 1.0),
			"desc": "Банки с огурцами вращаются вокруг бабки, сбивают врагов и крушат ящики."
		},
		"magnitofon": {
			"kind": "weapon",
			"title": "Магнитофон «Весна»",
			"tag": "ПОСТ-ПАНК",
			"color": Color(0.28, 0.80, 0.96, 1.0),
			"desc": "Звуковая волна пост-панка бьёт по площади, замедляет хтонь и трясёт сундуки."
		},
		"zagovor": {
			"kind": "weapon",
			"title": "Святая вода / Заговор",
			"tag": "МИСТИКА",
			"color": Color(0.95, 0.78, 0.24, 1.0),
			"desc": "Самонаводящиеся разряды-заговоры сами находят ближайшую нечисть."
		},
		"valenki": {
			"kind": "passive",
			"title": "Валенки",
			"tag": "ОБЕРЕГ",
			"color": Color(0.68, 0.56, 0.90, 1.0),
			"desc": "+12% к скорости бега бабки."
		},
		"nit": {
			"kind": "passive",
			"title": "Красная нить",
			"tag": "ОБЕРЕГ",
			"color": Color(0.94, 0.28, 0.34, 1.0),
			"desc": "+12% к скорости перезарядки всего оружия."
		},
		"telogreika": {
			"kind": "passive",
			"title": "Телогрейка",
			"tag": "ОБЕРЕГ",
			"color": Color(0.84, 0.50, 0.26, 1.0),
			"desc": "+25 к макс. здоровью и сразу лечит на 25 HP."
		},
		"magnit": {
			"kind": "passive",
			"title": "Магнит",
			"tag": "ОБЕРЕГ",
			"color": Color(0.45, 0.74, 0.98, 1.0),
			"desc": "+35% к радиусу притягивания опыта и талонов."
		},
		"kipyatilnik": {
			"kind": "passive",
			"title": "Кипятильник «Волна»",
			"tag": "ОБЕРЕГ",
			"color": Color(0.96, 0.54, 0.18, 1.0),
			"desc": "+15% к урону от всего оружия бабки."
		}
	}
