class_name ShadowCloneWeapon
extends WeaponBase

## Теневое клонирование (аниме-способность): призывает до 3 теневых двойников Бабы Зины,
## которые кружат рядом и синхронно атакуют ближайшую нечисть.

func _clone_count(lv: int, player: PlayerBabka) -> int:
	return mini(3, 1 + int((lv - 1) / 2)) + (1 if player.get_extra_projectiles() >= 2 else 0)

func update(delta: float, lv: int, player: PlayerBabka, world: GameWorld) -> void:
	var t := float(state.get("time", 0.0)) + delta
	state["time"] = t

	var clones := _ensure_clones(_clone_count(lv, player), player.global_position)

	# Плавное следование клонов за бабкой по смещённым точкам
	for i in range(clones.size()):
		var c: Dictionary = clones[i]
		var ang := t * 1.4 + TAU * float(i) / maxf(1.0, float(clones.size()))
		var offset := Vector2(cos(ang) * 76.0, sin(ang) * 56.0)
		var target_pos: Vector2 = player.global_position + offset
		var prev: Vector2 = c["pos"]
		c["pos"] = prev.lerp(target_pos, clampf(delta * 6.5, 0.0, 1.0))
		c["facing"] = player.facing_dir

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

## Клоны — полупрозрачные копии спрайта Бабы Зины: те же кадры ходьбы и удара, фиолетовый тон.
func draw_back(canvas: CanvasItem, lv: int, player: PlayerBabka) -> void:
	var clones := _ensure_clones(_clone_count(lv, player), player.global_position)
	var walk := SpriteCache.get_frames(PlayerBabka.WALK_PREFIX, PlayerBabka.WALK_FRAMES)
	if walk.is_empty():
		return
	var attack := SpriteCache.get_frames(PlayerBabka.ATTACK_PREFIX, PlayerBabka.ATTACK_FRAMES)
	var pulse := float(state.get("pulse", 0.0))
	var box := Vector2(PlayerBabka.BABKA_HEIGHT, PlayerBabka.BABKA_HEIGHT)
	for i in range(clones.size()):
		var c: Dictionary = clones[i]
		var feet: Vector2 = (c["pos"] as Vector2) - player.global_position + Vector2(0.0, PlayerBabka.FEET_Y)
		var flip: bool = (c["facing"] as Vector2).x < -0.15
		var tex: Texture2D = walk[PlayerBabka.IDLE_FRAME]
		if pulse > 0.0 and not attack.is_empty():
			var p := 1.0 - clampf(pulse / 0.22, 0.0, 1.0)
			tex = attack[clampi(int(p * attack.size()), 0, attack.size() - 1)]
		elif player.is_moving:
			tex = walk[int(player.walk_phase / (PI * 0.5) + i * 2) % walk.size()]
		SpriteCache.draw_feet(canvas, tex, feet, box, PlayerBabka.FOOT_FRAC, Color(0.62, 0.42, 1.0, 0.7), flip)

## Новый клон появляется из самой бабки, а не из нулевой точки карты.
func _ensure_clones(count: int, spawn_pos: Vector2) -> Array:
	var clones: Array = state.get("clones", [])
	while clones.size() < count:
		clones.append({"pos": spawn_pos, "facing": Vector2.RIGHT})
	if clones.size() > count:
		clones.resize(count)
	state["clones"] = clones
	return clones
