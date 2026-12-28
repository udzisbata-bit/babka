class_name PlayerBabka
extends Node2D

## Главная героиня — Баба Зина («Ветеран труда»), советское аниме с чётким силуэтом.

var hp: float = 100.0
var max_hp: float = 100.0
var base_speed: float = 200.0
var move_speed: float = 200.0
var damage_mult: float = 1.0
var cooldown_mult: float = 1.0
var area_mult: float = 1.0
var pickup_radius: float = 95.0
var armor: float = 0.0

# Временные усиления с карты
var power_buff_timer: float = 0.0
var speed_buff_timer: float = 0.0
var shield_buff_timer: float = 0.0

# Постоянный бонус от собранных за забег «Очковшек»
var glasses_found_run: int = 0

var facing_dir: Vector2 = Vector2.RIGHT
var walk_phase: float = 0.0
var is_moving: bool = false
var invuln_timer: float = 0.0
var hit_flash: float = 0.0
var revive_aura_timer: float = 0.0

var weapons: Weapons = Weapons.new()
var weapon_levels: Dictionary = {
	"skalka": 1,
	"avoska": 0,
	"magnitofon": 0,
	"zagovor": 0
}
var passive_levels: Dictionary = {
	"valenki": 0,
	"nit": 0,
	"telogreika": 0,
	"magnit": 0,
	"kipyatilnik": 0
}

func _ready() -> void:
	z_index = 6
	recalc_stats()
	hp = max_hp

func recalc_stats() -> void:
	var hp_lv: int = int(passive_levels.get("telogreika", 0))
	var spd_lv: int = int(passive_levels.get("valenki", 0))
	var cd_lv: int = int(passive_levels.get("nit", 0))
	var mag_lv: int = int(passive_levels.get("magnit", 0))
	var dmg_lv: int = int(passive_levels.get("kipyatilnik", 0))

	# Постоянные улучшения из «Киоска Союзпечать»
	var meta_hp: int = GameState.get_meta_level("hp")
	var meta_dmg: int = GameState.get_meta_level("dmg")
	var meta_spd: int = GameState.get_meta_level("spd")
	var meta_armor: int = GameState.get_meta_level("armor")

	max_hp = (100.0 + float(hp_lv) * 25.0) * (1.0 + float(meta_hp) * 0.15)
	move_speed = base_speed * (1.0 + float(spd_lv) * 0.12) * (1.0 + float(meta_spd) * 0.06)
	cooldown_mult = maxf(0.45, 1.0 - float(cd_lv) * 0.10)
	damage_mult = (1.0 + float(dmg_lv) * 0.15) * (1.0 + float(glasses_found_run) * 0.10) * (1.0 + float(meta_dmg) * 0.10)
	armor = float(meta_armor) * 1.5
	pickup_radius = 95.0 * (1.0 + float(mag_lv) * 0.35)

func get_effective_move_speed() -> float:
	var spd := move_speed
	if speed_buff_timer > 0.0:
		spd *= 1.35
	return spd

func get_effective_damage_mult() -> float:
	var dmg := damage_mult
	if power_buff_timer > 0.0:
		dmg *= 1.40
	return dmg

func get_effective_cooldown_mult() -> float:
	var cd := cooldown_mult
	if power_buff_timer > 0.0:
		cd *= 0.78
	return maxf(0.28, cd)

func has_map_wide_magnet() -> bool:
	return speed_buff_timer > 0.0

func apply_upgrade(id: String, kind: String) -> void:
	if kind == "weapon":
		var cur: int = int(weapon_levels.get(id, 0))
		weapon_levels[id] = mini(6, cur + 1)
	elif kind == "passive":
		var cur: int = int(passive_levels.get(id, 0))
		passive_levels[id] = mini(5, cur + 1)
		var old_max := max_hp
		recalc_stats()
		if id == "telogreika":
			hp = minf(max_hp, hp + 25.0)
		elif max_hp > old_max:
			hp = minf(max_hp, hp + (max_hp - old_max))

func apply_glasses_pickup() -> void:
	glasses_found_run += 1
	recalc_stats()

func take_damage(raw_amount: float) -> bool:
	if invuln_timer > 0.0 or shield_buff_timer > 0.0 or hp <= 0.0:
		return false
	var final_dmg := maxf(2.0, raw_amount - armor)
	hp = maxf(0.0, hp - final_dmg)
	invuln_timer = 0.45
	hit_flash = 0.16
	AudioSynth.play_sfx("hurt", 0.05, 0.0)
	return true

func revive_with_shockwave() -> void:
	hp = max_hp * 0.65
	invuln_timer = 3.0
	revive_aura_timer = 1.4
	hit_flash = 0.0
	queue_redraw()

func step_player(delta: float, move_vec: Vector2) -> void:
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - delta)
	if revive_aura_timer > 0.0:
		revive_aura_timer = maxf(0.0, revive_aura_timer - delta)
	if power_buff_timer > 0.0:
		power_buff_timer = maxf(0.0, power_buff_timer - delta)
	if speed_buff_timer > 0.0:
		speed_buff_timer = maxf(0.0, speed_buff_timer - delta)
	if shield_buff_timer > 0.0:
		shield_buff_timer = maxf(0.0, shield_buff_timer - delta)

	var mag := move_vec.length()
	is_moving = mag > 0.08
	if is_moving:
		var norm := move_vec.limit_length(1.0)
		global_position += norm * get_effective_move_speed() * delta
		facing_dir = norm.normalized()
		walk_phase += delta * (14.0 if speed_buff_timer > 0.0 else 11.0) * clampf(mag, 0.5, 1.0)
	else:
		walk_phase += delta * 2.2

	queue_redraw()

func _draw() -> void:
	# Ауры оружия под бабкой (Магнитофон)
	weapons.draw_back_auras(self, self)

	# Тёплый ореол-подсветка под бабкой (чтобы силуэт всегда чётко читался в толпе, как в Fallout Shelter)
	var rim_a: float = 0.24 + 0.06 * sin(walk_phase * 0.8)
	draw_circle(Vector2.ZERO, 27.0, Color(0.98, 0.88, 0.65, rim_a))
	draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 28, Color(0.98, 0.90, 0.72, 0.55), 2.0)

	# Визуальные кольца временных усилений с карты
	if power_buff_timer > 0.0:
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 28, Color(1.0, 0.54, 0.16, 0.85), 3.2)
	if speed_buff_timer > 0.0:
		draw_arc(Vector2.ZERO, 39.0, 0.0, TAU, 28, Color(0.26, 0.88, 1.0, 0.85), 2.8)
	if shield_buff_timer > 0.0:
		draw_circle(Vector2.ZERO, 38.0, Color(0.95, 0.20, 0.20, 0.22))
		draw_arc(Vector2.ZERO, 38.0, 0.0, TAU, 32, Color(1.0, 0.84, 0.30, 0.95), 3.5)

	if revive_aura_timer > 0.0:
		var a := clampf(revive_aura_timer / 1.4, 0.0, 1.0)
		draw_circle(Vector2.ZERO, 46.0 + (1.0 - a) * 28.0, Color(0.88, 0.18, 0.16, a * 0.28))
		draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 32, Color(0.98, 0.80, 0.25, a * 0.95), 3.2)

	var blink_alpha := 1.0
	if invuln_timer > 0.0 and revive_aura_timer <= 0.0:
		blink_alpha = 0.45 if int(invuln_timer * 20.0) % 2 == 0 else 1.0

	var bob: float = sin(walk_phase) * (3.0 if is_moving else 0.8)
	var stride: float = sin(walk_phase) * (6.2 if is_moving else 0.0)
	var flip_x: bool = facing_dir.x < -0.15

	# Тень на асфальте
	draw_circle(Vector2(0.0, 22.0), 19.0, Color(0.03, 0.02, 0.05, 0.55))

	var babka_tex := SpriteCache.get_tex("babka.png")
	var babka_mod := Color(1.8, 1.7, 1.7, blink_alpha) if hit_flash > 0.0 else Color(1, 1, 1, blink_alpha)
	if not _get_walk_frames().is_empty():
		_draw_walk_frames(babka_mod, flip_x, bob)
	elif _has_puppet_parts():
		_draw_puppet(bob, babka_mod, flip_x)
	elif babka_tex != null:
		SpriteCache.draw_fitted(self, babka_tex, Vector2(0.0, bob), Vector2(68.0, 68.0), babka_mod, flip_x)
	else:
		# Валенки / ноги
		draw_circle(Vector2(-6.5, 16.0 + stride * 0.4), 5.4, Color(0.24, 0.20, 0.20, blink_alpha))
		draw_circle(Vector2(6.5, 16.0 - stride * 0.4), 5.4, Color(0.24, 0.20, 0.20, blink_alpha))

		# Развевающиеся концы красного платка сзади
		var tail_dir: Vector2 = -facing_dir * 17.0
		var flutter: Vector2 = Vector2(-tail_dir.y, tail_dir.x) * sin(walk_phase * 1.3) * 0.24
		draw_colored_polygon(PackedVector2Array([
			Vector2(-6.0, -5.0 + bob),
			Vector2(6.0, -5.0 + bob),
			tail_dir + flutter + Vector2(0.0, 5.0 + bob)
		]), Color(0.82, 0.14, 0.14, blink_alpha))

		# Телогрейка (плотная советская куртка с чётким тёмным контуром)
		var coat_col := Color(0.98, 0.94, 0.90, 1.0) if hit_flash > 0.0 else Color(0.22, 0.30, 0.44, blink_alpha)
		var coat_pts := PackedVector2Array([
			Vector2(-16.0, 15.0 + bob),
			Vector2(16.0, 15.0 + bob),
			Vector2(11.5, -5.0 + bob),
			Vector2(-11.5, -5.0 + bob)
		])
		draw_colored_polygon(coat_pts, coat_col)
		draw_polyline(PackedVector2Array([coat_pts[0], coat_pts[1], coat_pts[2], coat_pts[3], coat_pts[0]]), Color(0.06, 0.05, 0.08, blink_alpha), 2.8, true)
		draw_circle(Vector2(0.0, 1.5 + bob), 2.1, Color(0.95, 0.78, 0.28, blink_alpha))
		draw_circle(Vector2(0.0, 8.0 + bob), 2.1, Color(0.95, 0.78, 0.28, blink_alpha))

		# Красный платок (косынка)
		var scarf_col := Color(1.0, 0.95, 0.95, 1.0) if hit_flash > 0.0 else Color(0.88, 0.17, 0.16, blink_alpha)
		draw_circle(Vector2(0.0, -10.5 + bob), 16.0, scarf_col)
		draw_arc(Vector2(0.0, -10.5 + bob), 16.0, 0.0, TAU, 22, Color(0.06, 0.05, 0.08, blink_alpha), 2.8)

		# Лицо в стиле советского аниме
		draw_circle(Vector2(0.0, -9.2 + bob), 10.8, Color(0.95, 0.87, 0.80, blink_alpha))

		# Крупные очки с ярким аниме-бликом
		draw_rect(Rect2(Vector2(-9.0, -12.8 + bob), Vector2(7.8, 5.4)), Color(0.98, 0.99, 1.0, blink_alpha), true)
		draw_rect(Rect2(Vector2(1.2, -12.8 + bob), Vector2(7.8, 5.4)), Color(0.98, 0.99, 1.0, blink_alpha), true)
		draw_rect(Rect2(Vector2(-9.0, -12.8 + bob), Vector2(7.8, 5.4)), Color(0.08, 0.07, 0.10, blink_alpha), false, 1.6)
		draw_rect(Rect2(Vector2(1.2, -12.8 + bob), Vector2(7.8, 5.4)), Color(0.08, 0.07, 0.10, blink_alpha), false, 1.6)
		draw_line(Vector2(-1.2, -10.1 + bob), Vector2(1.2, -10.1 + bob), Color(0.08, 0.07, 0.10, blink_alpha), 1.8)
		draw_line(Vector2(-7.4, -12.0 + bob), Vector2(-4.6, -8.2 + bob), Color(0.90, 0.18, 0.16, blink_alpha), 1.6)
		draw_line(Vector2(2.8, -12.0 + bob), Vector2(5.6, -8.2 + bob), Color(0.90, 0.18, 0.16, blink_alpha), 1.6)

		# Боевые брови
		draw_line(Vector2(-8.8, -15.4 + bob), Vector2(-1.8, -13.6 + bob), Color(0.12, 0.10, 0.14, blink_alpha), 2.2)
		draw_line(Vector2(8.8, -15.4 + bob), Vector2(1.8, -13.6 + bob), Color(0.12, 0.10, 0.14, blink_alpha), 2.2)

	# Оружие поверх бабки
	weapons.draw_front_weapons(self, self)

	# Чёткая полоска HP под ногами
	var hp_frac := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	var bw := 46.0
	draw_rect(Rect2(Vector2(-bw * 0.5, 29.0), Vector2(bw, 6.5)), Color(0.06, 0.05, 0.08, 0.92), true)
	var hp_col := Color(0.90, 0.20, 0.18, 1.0) if hp_frac > 0.3 else Color(1.0, 0.42, 0.12, 1.0)
	draw_rect(Rect2(Vector2(-bw * 0.5, 29.0), Vector2(bw * hp_frac, 6.5)), hp_col, true)
	draw_rect(Rect2(Vector2(-bw * 0.5, 29.0), Vector2(bw, 6.5)), Color(0.96, 0.92, 0.85, 0.45), false, 1.2)


# ================= Кукольная анимация из частей (assets/sprites/parts/) =================
# Части Бабы Зины (из листа-развёртки): голова, торс, рука (одна, вторая зеркалится), ноги.
# Если файлов частей нет — используется цельный babka.png, а без него — векторная отрисовка.

const PUPPET_K := 68.0 / 960.0                    # 960 px листа -> 68 px на экране
const PUPPET_CENTER := Vector2(601.0, 501.5)      # центр сборки на листе
const PUPPET_FILES := {
	"head": "parts/babka_head.png",
	"torso": "parts/babka_torso.png",
	"arm": "parts/babka_arm.png",
	"leg_l": "parts/babka_leg_l.png",
	"leg_r": "parts/babka_leg_r.png",
}
const PUPPET_PIVOT := {
	"head": Vector2(190.0, 300.0),
	"torso": Vector2(174.0, 450.0),
	"arm": Vector2(100.0, 18.0),
	"leg_l": Vector2(97.0, 14.0),
	"leg_r": Vector2(50.0, 14.0),
}
const PUPPET_ANCHOR := {
	"head": Vector2(683.0, 322.0),
	"torso": Vector2(649.0, 702.0),
	"arm_l": Vector2(450.0, 285.0),
	"arm_r": Vector2(848.0, 285.0),
	"leg_l": Vector2(594.0, 725.0),
	"leg_r": Vector2(703.0, 722.0),
}

var _puppet_parts: Dictionary = {}
var _puppet_checked: bool = false

func _has_puppet_parts() -> bool:
	if not _puppet_checked:
		_puppet_checked = true
		var ok := true
		for key in PUPPET_FILES.keys():
			var tex := SpriteCache.get_tex(String(PUPPET_FILES[key]))
			if tex == null:
				ok = false
				break
			_puppet_parts[key] = tex
		if not ok:
			_puppet_parts.clear()
	return not _puppet_parts.is_empty()

func _draw_puppet(bob: float, mod: Color, flip_x: bool) -> void:
	# Процедурная анимация: ноги и руки качаются по фазе шага, при взмахе скалки руки вскидываются
	var m: float = -1.0 if flip_x else 1.0
	var sw: float = sin(walk_phase)
	var moving: bool = is_moving
	var amp_leg: float = 0.50 if moving else 0.05
	var amp_arm: float = 0.30 if moving else 0.06
	var attack: float = 1.0 if weapons.skalka_slash_timer > 0.0 else 0.0
	var ang := {
		"leg_l": sw * amp_leg,
		"leg_r": -sw * amp_leg,
		"arm_l": sw * amp_arm + 0.55 * attack,
		"arm_r": -sw * amp_arm - 0.55 * attack,
		"torso": sw * 0.035 if moving else 0.0,
		"head": -sw * 0.05 if moving else 0.0,
	}
	var order := ["leg_l", "leg_r", "arm_r", "arm_l", "torso", "head"]
	for name in order:
		var tex_key: String = "arm" if String(name).begins_with("arm") else String(name)
		var tex: Texture2D = _puppet_parts[tex_key]
		var pivot: Vector2 = PUPPET_PIVOT[tex_key]
		var anchor: Vector2 = PUPPET_ANCHOR[name]
		var pos := Vector2(m * (anchor.x - PUPPET_CENTER.x) * PUPPET_K, (anchor.y - PUPPET_CENTER.y) * PUPPET_K + bob)
		var sx: float = PUPPET_K * m
		if String(name) == "arm_r":
			sx = -sx
		draw_set_transform(pos, float(ang[name]), Vector2(sx, PUPPET_K))
		draw_texture_rect(tex, Rect2(-pivot.x, -pivot.y, float(tex.get_width()), float(tex.get_height())), false, mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ================= Спрайтовая анимация ходьбы (assets/sprites/babka_walk_*.png) =================
# 4 позы Бабы Зины: 0 и 2 — шаг, 1 и 3 — стойка. Ноги у нижнего края кадра (380x460).
# Кадры сменяются по фазе шага, при движении — цикл шага, стоя — нейтральная поза.

const WALK_FRAME_FILES := ["babka_walk_0.png", "babka_walk_1.png", "babka_walk_2.png", "babka_walk_3.png"]
const WALK_FRAME_SIZE := Vector2(380.0, 460.0)
const WALK_DRAW_H := 74.0

var _walk_frames: Array[Texture2D] = []
var _walk_checked: bool = false

func _get_walk_frames() -> Array[Texture2D]:
	if not _walk_checked:
		_walk_checked = true
		_walk_frames.clear()
		for f in WALK_FRAME_FILES:
			var tex := SpriteCache.get_tex(String(f))
			if tex == null:
				_walk_frames.clear()
				return _walk_frames
			_walk_frames.append(tex)
	return _walk_frames

func _draw_walk_frames(mod: Color, flip_x: bool, bob: float) -> void:
	# Баба Зина из нарисованных поз: ноги качаются, стоя — спокойная стойка
	var frames := _get_walk_frames()
	if frames.is_empty():
		return
	var idx: int = 3
	if is_moving:
		idx = int(walk_phase / (PI * 0.5)) % frames.size()
	var tex: Texture2D = frames[idx]
	var k: float = WALK_DRAW_H / WALK_FRAME_SIZE.y
	var draw_size := WALK_FRAME_SIZE * k
	# Ноги у нижнего края кадра -> ставим их на уровень тени (y = 22)
	var pos := Vector2(0.0, 22.0 + bob - draw_size.y * 0.5)
	var rect := Rect2(pos - draw_size * 0.5, draw_size)
	if flip_x:
		draw_texture_rect(tex, Rect2(Vector2(pos.x + draw_size.x * 0.5, pos.y - draw_size.y * 0.5), Vector2(-draw_size.x, draw_size.y)), false, mod)
	else:
		draw_texture_rect(tex, rect, false, mod)
