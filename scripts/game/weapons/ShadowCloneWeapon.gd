class_name ShadowCloneWeapon
extends WeaponBase

## Теневое клонирование (аниме-способность): призывает до 3 теневых двойников Бабы Зины,
## которые движутся за ней со шлейфом и синхронно атакуют ближайшую нечисть.

func _clone_count(lv: int, player: PlayerBabka) -> int:
	return mini(3, 1 + int((lv - 1) / 2)) + (1 if player.get_extra_projectiles() >= 2 else 0)

func update(delta: float, lv: int, player: PlayerBabka, world: GameWorld) -> void:
	var t := float(state.get("time", 0.0)) + delta
	state["time"] = t

	var clones := _ensure_clones(_clone_count(lv, player))

	# Плавное следование клонов за бабкой по смещённым точкам + короткий шлейф
	for i in range(clones.size()):
		var c: Dictionary = clones[i]
		var ang := t * 1.4 + TAU * float(i) / maxf(1.0, float(clones.size()))
		var offset := Vector2(cos(ang) * 76.0, sin(ang) * 56.0)
		var target_pos: Vector2 = player.global_position + offset
		var prev: Vector2 = c["pos"]
		c["pos"] = prev.lerp(target_pos, clampf(delta * 6.5, 0.0, 1.0))
		c["facing"] = player.facing_dir
		var trail: Array = c["trail"]
		trail.append(prev)
		if trail.size() > 4:
			trail.pop_front()

	# Теневая атака (удар по ближайшим врагам + пуск теневого мандарина)
	cd -= delta
	if cd <= 0.0:
		cd = maxf(0.55, 1.45 - float(lv) * 0.14) * player.get_effective_cooldown_mult()
		var dmg := (15.0 + float(lv) * 6.0) * player.get_effective_damage_mult()
		for c in clones:
			var pos: Vector2 = c["pos"]
			var target := world.find_nearest_enemy(pos, 340.0)
			if target != null:
				var dir := (target.global_position - pos).normalized()
				world.spawn_shadow_bolt(pos, dir, dmg)
				state["pulse"] = 0.22
			hit_area(pos, 58.0, dmg * 0.6, world, 120.0)
		AudioSynth.play_sfx("hit", 0.14, -4.0)

	state["pulse"] = maxf(0.0, float(state.get("pulse", 0.0)) - delta)

func draw_back(canvas: CanvasItem, lv: int, player: PlayerBabka) -> void:
	var clones := _ensure_clones(_clone_count(lv, player))
	var pulse := float(state.get("pulse", 0.0))
	for c in clones:
		var local_pos: Vector2 = (c["pos"] as Vector2) - player.global_position
		var trail: Array = c["trail"]
		for idx in range(trail.size()):
			var tp: Vector2 = (trail[idx] as Vector2) - player.global_position
			var a := float(idx + 1) / float(trail.size() + 1) * 0.26
			canvas.draw_circle(tp, 14.0, Color(0.55, 0.16, 0.88, a))

		var glow_r := 24.0 + pulse * 28.0
		canvas.draw_circle(local_pos, glow_r, Color(0.45, 0.12, 0.78, 0.26 + pulse * 0.8))
		canvas.draw_arc(local_pos, 22.0, 0.0, TAU, 20, Color(0.95, 0.22, 0.42, 0.75), 2.0)
		# Силуэт теневого клона Бабы Зины (платок + телогрейка + светящиеся аниме-глаза)
		var sil := Color(0.10, 0.05, 0.16, 0.88)
		canvas.draw_circle(local_pos + Vector2(0.0, 14.0), 14.0, Color(0.04, 0.01, 0.08, 0.45))
		canvas.draw_colored_polygon(PackedVector2Array([
			local_pos + Vector2(-13.0, 13.0),
			local_pos + Vector2(13.0, 13.0),
			local_pos + Vector2(9.0, -4.0),
			local_pos + Vector2(-9.0, -4.0)
		]), sil)
		canvas.draw_circle(local_pos + Vector2(0.0, -9.0), 13.0, Color(0.32, 0.06, 0.18, 0.92))
		canvas.draw_circle(local_pos + Vector2(-4.2, -9.5), 2.3, Color(1.0, 0.24, 0.36, 0.98))
		canvas.draw_circle(local_pos + Vector2(4.2, -9.5), 2.3, Color(1.0, 0.24, 0.36, 0.98))

func _ensure_clones(count: int) -> Array:
	var clones: Array = state.get("clones", [])
	while clones.size() < count:
		clones.append({"pos": Vector2.ZERO, "facing": Vector2.RIGHT, "trail": []})
	if clones.size() > count:
		clones.resize(count)
	state["clones"] = clones
	return clones
