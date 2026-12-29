class_name PlayerBabka
extends Node2D

## Главная героиня — Баба Зина («Ветеран труда»).
## Все временные баффы и множители (x2, x3, щит, магнит) работают через единый словарь active_buffs + GameData.BUFFS.

var hp: float = 100.0
var max_hp: float = 100.0
var base_speed: float = 200.0
var move_speed: float = 200.0
var damage_mult: float = 1.0
var cooldown_mult: float = 1.0
var area_mult: float = 1.0
var pickup_radius: float = 95.0
var armor: float = 0.0

var active_buffs: Dictionary = {} # buff_id -> remaining_sec
var glasses_found_run: int = 0

var facing_dir: Vector2 = Vector2.RIGHT
var walk_phase: float = 0.0
var is_moving: bool = false
var invuln_timer: float = 0.0
var hit_flash: float = 0.0
var revive_aura_timer: float = 0.0

var stage_mode: StageMode = null
var weapons: WeaponManager = WeaponManager.new()

var weapon_levels: Dictionary = {
	"skalka": 1, "avoska": 0, "magnitofon": 0,
	"zagovor": 0, "mandarin": 0, "shadow_clone": 0
}
var passive_levels: Dictionary = {
	"valenki": 0, "nit": 0, "telogreika": 0,
	"magnit": 0, "kipyatilnik": 0
}

func _ready() -> void:
	z_index = 6
	recalc_stats()
	hp = max_hp

func setup_starting_weapons(weapon_ids: Array) -> void:
	for k in weapon_levels.keys():
		weapon_levels[k] = 0
	for id in weapon_ids:
		var sid := String(id)
		weapon_levels[sid] = maxi(1, int(weapon_levels.get(sid, 0)))
	weapons.sync_from_levels(weapon_levels)

func recalc_stats() -> void:
	var meta_hp := GameState.get_meta_level("hp")
	var meta_dmg := GameState.get_meta_level("dmg")
	var meta_spd := GameState.get_meta_level("spd")
	var meta_armor := GameState.get_meta_level("armor")
	var base_b := GameState.get_base_bonuses()

	max_hp = (100.0 + float(passive_levels["telogreika"]) * 25.0 + float(base_b.get("max_hp", 0.0))) * (1.0 + float(meta_hp) * 0.15)
	move_speed = base_speed * (1.0 + float(passive_levels["valenki"]) * 0.12) * (1.0 + float(meta_spd) * 0.06 + float(base_b.get("speed_pct", 0.0)))
	cooldown_mult = maxf(0.40, (1.0 - float(passive_levels["nit"]) * 0.10) * (1.0 - float(base_b.get("cdr_pct", 0.0))))
	damage_mult = (1.0 + float(passive_levels["kipyatilnik"]) * 0.15) * (1.0 + float(glasses_found_run) * 0.10) * (1.0 + float(meta_dmg) * 0.10 + float(base_b.get("dmg_pct", 0.0)))
	armor = float(meta_armor) * 1.5 + float(base_b.get("armor", 0.0))
	pickup_radius = 95.0 * (1.0 + float(passive_levels["magnit"]) * 0.35 + float(base_b.get("pickup_pct", 0.0)))

func get_heal_mult() -> float:
	return 1.0 + float(GameState.get_base_bonuses().get("heal_pct", 0.0))

# ================= Единая система баффов и множителей (GameData.BUFFS) =================

func add_buff(buff_id: String, custom_duration: float = -1.0) -> void:
	if not GameData.BUFFS.has(buff_id):
		return
	var dur := custom_duration if custom_duration > 0.0 else float(GameData.BUFFS[buff_id].get("duration", 8.0))
	active_buffs[buff_id] = maxf(float(active_buffs.get(buff_id, 0.0)), dur)

func has_buff(buff_id: String) -> bool:
	return float(active_buffs.get(buff_id, 0.0)) > 0.0

func get_buff_left(buff_id: String) -> float:
	return float(active_buffs.get(buff_id, 0.0))

func has_map_wide_magnet() -> bool:
	for bid in active_buffs.keys():
		if bool(GameData.BUFFS[bid].get("map_magnet", false)):
			return true
	return false

func get_extra_projectiles() -> int:
	var extra := 0
	for bid in active_buffs.keys():
		extra += int(GameData.BUFFS[bid].get("extra_proj", 0))
	return extra

func get_active_buff_summaries() -> Array[String]:
	var res: Array[String] = []
	for bid in active_buffs.keys():
		var info: Dictionary = GameData.BUFFS[bid]
		var lbl := String(info.get("label", bid))
		var suffix := "" if bool(info.get("invuln", false)) else ""
		res.append("%s (%dс)" % [lbl, ceili(get_buff_left(bid))] if suffix == "" else lbl)
	return res

func get_default_aim_dir() -> Vector2:
	return stage_mode.get_default_aim_dir() if stage_mode != null else facing_dir

func get_effective_move_speed() -> float:
	var spd := move_speed
	for bid in active_buffs.keys():
		spd *= float(GameData.BUFFS[bid].get("speed_mult", 1.0))
	return spd

func get_effective_damage_mult() -> float:
	var dmg := damage_mult
	for bid in active_buffs.keys():
		dmg *= float(GameData.BUFFS[bid].get("dmg_mult", 1.0))
	return dmg

func get_effective_cooldown_mult() -> float:
	var cd := cooldown_mult
	for bid in active_buffs.keys():
		cd *= float(GameData.BUFFS[bid].get("cd_mult", 1.0))
	return maxf(0.24, cd)

func apply_upgrade(id: String, kind: String) -> void:
	if kind == "weapon":
		var max_lv := int(GameData.WEAPONS.get(id, {}).get("max_level", 6))
		weapon_levels[id] = mini(max_lv, int(weapon_levels.get(id, 0)) + 1)
		weapons.sync_from_levels(weapon_levels)
	elif kind == "passive":
		var max_lv := int(GameData.PASSIVES.get(id, {}).get("max_level", 5))
		passive_levels[id] = mini(max_lv, int(passive_levels.get(id, 0)) + 1)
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
	var shielded := bool(GameData.BUFFS.get("shield", {}).get("invuln", false)) and has_buff("shield")
	if invuln_timer > 0.0 or shielded or hp <= 0.0:
		return false
	hp = maxf(0.0, hp - maxf(2.0, raw_amount - armor))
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
	invuln_timer = maxf(0.0, invuln_timer - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	revive_aura_timer = maxf(0.0, revive_aura_timer - delta)

	var expired: Array = []
	for bid in active_buffs.keys():
		var left := float(active_buffs[bid]) - delta
		if left <= 0.0:
			expired.append(bid)
		else:
			active_buffs[bid] = left
	for bid in expired:
		active_buffs.erase(bid)

	if stage_mode != null:
		move_vec = stage_mode.constrain_move(move_vec, self, delta)
	if move_vec != Vector2.ZERO:
		var mag := move_vec.length()
		is_moving = mag > 0.08
		if is_moving:
			var norm := move_vec.limit_length(1.0)
			global_position += norm * get_effective_move_speed() * delta
			facing_dir = norm.normalized()
			walk_phase += delta * (14.0 if has_map_wide_magnet() else 11.0) * clampf(mag, 0.5, 1.0)
		else:
			walk_phase += delta * 2.2

	queue_redraw()

func _draw() -> void:
	weapons.draw_back(self, self)

	var rim_a := 0.24 + 0.06 * sin(walk_phase * 0.8)
	draw_circle(Vector2.ZERO, 27.0, Color(0.98, 0.88, 0.65, rim_a))
	draw_arc(Vector2.ZERO, 26.0, 0.0, TAU, 28, Color(0.98, 0.90, 0.72, 0.55), 2.0)

	for bid in active_buffs.keys():
		var binfo: Dictionary = GameData.BUFFS[bid]
		var col: Color = binfo.get("color", SovietTheme.COL_GOLD)
		var rr := float(binfo.get("ring_r", 36.0))
		draw_arc(Vector2.ZERO, rr, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.88), 3.0)

	if revive_aura_timer > 0.0:
		var a := clampf(revive_aura_timer / 1.4, 0.0, 1.0)
		draw_circle(Vector2.ZERO, 46.0 + (1.0 - a) * 28.0, Color(0.88, 0.18, 0.16, a * 0.28))
		draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 32, Color(0.98, 0.80, 0.25, a * 0.95), 3.2)

	var blink_alpha := 0.45 if (invuln_timer > 0.0 and revive_aura_timer <= 0.0 and int(invuln_timer * 20.0) % 2 == 0) else 1.0
	var bob := sin(walk_phase) * (3.0 if is_moving else 0.8)
	var flip_x := facing_dir.x < -0.15
	draw_circle(Vector2(0.0, 22.0), 19.0, Color(0.03, 0.02, 0.05, 0.55))

	var babka_mod := Color(1.8, 1.7, 1.7, blink_alpha) if hit_flash > 0.0 else Color(1, 1, 1, blink_alpha)
	if not _get_walk_frames().is_empty():
		_draw_walk_frames(babka_mod, flip_x, bob)
	elif _has_puppet_parts():
		_draw_puppet(bob, babka_mod, flip_x)
	else:
		var tex := SpriteCache.get_tex("babka.png")
		if tex != null:
			SpriteCache.draw_fitted(self, tex, Vector2(0.0, bob), Vector2(68.0, 68.0), babka_mod, flip_x)
		else:
			_draw_vector_fallback(bob, blink_alpha)

	weapons.draw_front(self, self)

	var hp_frac := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
	var bw := 46.0
	draw_rect(Rect2(Vector2(-bw * 0.5, 29.0), Vector2(bw, 6.5)), Color(0.06, 0.05, 0.08, 0.92), true)
	draw_rect(Rect2(Vector2(-bw * 0.5, 29.0), Vector2(bw * hp_frac, 6.5)), Color(0.90, 0.20, 0.18, 1.0) if hp_frac > 0.3 else Color(1.0, 0.42, 0.12, 1.0), true)
	draw_rect(Rect2(Vector2(-bw * 0.5, 29.0), Vector2(bw, 6.5)), Color(0.96, 0.92, 0.85, 0.45), false, 1.2)

func _draw_vector_fallback(bob: float, blink_alpha: float) -> void:
	var stride := sin(walk_phase) * (6.2 if is_moving else 0.0)
	draw_circle(Vector2(-6.5, 16.0 + stride * 0.4), 5.4, Color(0.24, 0.20, 0.20, blink_alpha))
	draw_circle(Vector2(6.5, 16.0 - stride * 0.4), 5.4, Color(0.24, 0.20, 0.20, blink_alpha))
	var coat_col := Color(0.98, 0.94, 0.90, 1.0) if hit_flash > 0.0 else Color(0.22, 0.30, 0.44, blink_alpha)
	var coat_pts := PackedVector2Array([Vector2(-16, 15 + bob), Vector2(16, 15 + bob), Vector2(11.5, -5 + bob), Vector2(-11.5, -5 + bob)])
	draw_colored_polygon(coat_pts, coat_col)
	draw_polyline(PackedVector2Array([coat_pts[0], coat_pts[1], coat_pts[2], coat_pts[3], coat_pts[0]]), Color(0.06, 0.05, 0.08, blink_alpha), 2.8, true)
	draw_circle(Vector2(0.0, -10.5 + bob), 16.0, Color(1.0, 0.95, 0.95, 1.0) if hit_flash > 0.0 else Color(0.88, 0.17, 0.16, blink_alpha))
	draw_circle(Vector2(0.0, -9.2 + bob), 10.8, Color(0.95, 0.87, 0.80, blink_alpha))
	draw_rect(Rect2(Vector2(-9.0, -12.8 + bob), Vector2(7.8, 5.4)), Color(0.98, 0.99, 1.0, blink_alpha), true)
	draw_rect(Rect2(Vector2(1.2, -12.8 + bob), Vector2(7.8, 5.4)), Color(0.98, 0.99, 1.0, blink_alpha), true)

# ================= Кукольная анимация из частей (assets/sprites/parts/) =================

const PUPPET_K := 68.0 / 960.0
const PUPPET_CENTER := Vector2(601.0, 501.5)
const PUPPET_FILES := {"head": "parts/babka_head.png", "torso": "parts/babka_torso.png", "arm": "parts/babka_arm.png", "leg_l": "parts/babka_leg_l.png", "leg_r": "parts/babka_leg_r.png"}
const PUPPET_PIVOT := {"head": Vector2(190, 300), "torso": Vector2(174, 450), "arm": Vector2(100, 18), "leg_l": Vector2(97, 14), "leg_r": Vector2(50, 14)}
const PUPPET_ANCHOR := {"head": Vector2(683, 322), "torso": Vector2(649, 702), "arm_l": Vector2(450, 285), "arm_r": Vector2(848, 285), "leg_l": Vector2(594, 725), "leg_r": Vector2(703, 722)}

var _puppet_parts: Dictionary = {}
var _puppet_checked: bool = false

func _has_puppet_parts() -> bool:
	if not _puppet_checked:
		_puppet_checked = true
		for key in PUPPET_FILES.keys():
			var tex := SpriteCache.get_tex(String(PUPPET_FILES[key]))
			if tex == null:
				_puppet_parts.clear()
				return false
			_puppet_parts[key] = tex
	return not _puppet_parts.is_empty()

func _draw_puppet(bob: float, mod: Color, flip_x: bool) -> void:
	var m := -1.0 if flip_x else 1.0
	var sw := sin(walk_phase)
	var amp_leg := 0.50 if is_moving else 0.05
	var amp_arm := 0.30 if is_moving else 0.06
	var attack := 1.0 if weapons.is_skalka_slashing() else 0.0
	var ang := {
		"leg_l": sw * amp_leg, "leg_r": -sw * amp_leg,
		"arm_l": sw * amp_arm + 0.55 * attack, "arm_r": -sw * amp_arm - 0.55 * attack,
		"torso": sw * 0.035 if is_moving else 0.0, "head": -sw * 0.05 if is_moving else 0.0
	}
	for part_name in ["leg_l", "leg_r", "arm_r", "arm_l", "torso", "head"]:
		var tex_key := "arm" if String(part_name).begins_with("arm") else String(part_name)
		var tex: Texture2D = _puppet_parts[tex_key]
		var pivot: Vector2 = PUPPET_PIVOT[tex_key]
		var anchor: Vector2 = PUPPET_ANCHOR[part_name]
		var pos := Vector2(m * (anchor.x - PUPPET_CENTER.x) * PUPPET_K, (anchor.y - PUPPET_CENTER.y) * PUPPET_K + bob)
		var sx := -PUPPET_K * m if part_name == "arm_r" else PUPPET_K * m
		draw_set_transform(pos, float(ang[part_name]), Vector2(sx, PUPPET_K))
		draw_texture_rect(tex, Rect2(-pivot.x, -pivot.y, float(tex.get_width()), float(tex.get_height())), false, mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# ================= Анимация: 8 кадров ходьбы + 6 кадров удара скалкой =================
# Лист режет tools/walk_cycle.py --sets "babka_walk_:8,babka_attack_:6" (общий холст + линия опоры).

const WALK_PREFIX := "babka_walk_"
const WALK_FRAMES := 8
const ATTACK_PREFIX := "babka_attack_"
const ATTACK_FRAMES := 6
const IDLE_FRAME := 4                 # кадр с ногами вместе — стойка на месте и портреты
const BABKA_HEIGHT := 90.0            # сторона кадра на экране, px (арт внутри ~74 px, как было)
const FEET_Y := 22.0                  # линия опоры — там же, где тень под ногами
const FOOT_FRAC := 0.9643             # ступни в кадре: 216/224 (см. --foot 8 у walk_cycle.py)

var _walk_frames: Array[Texture2D] = []
var _attack_frames: Array[Texture2D] = []
var _frames_checked: bool = false

func _check_frames() -> void:
	if _frames_checked:
		return
	_frames_checked = true
	_walk_frames = SpriteCache.get_frames(WALK_PREFIX, WALK_FRAMES)
	_attack_frames = SpriteCache.get_frames(ATTACK_PREFIX, ATTACK_FRAMES)

func _get_walk_frames() -> Array[Texture2D]:
	_check_frames()
	return _walk_frames

## В арте скалка уже в руках — рисовать сверху отдельный летящий спрайт скалки не нужно.
func uses_attack_frames() -> bool:
	_check_frames()
	return not _attack_frames.is_empty()

func _draw_walk_frames(mod: Color, flip_x: bool, bob: float) -> void:
	var frames := _get_walk_frames()
	if frames.is_empty():
		return
	var box := Vector2(BABKA_HEIGHT, BABKA_HEIGHT)
	var feet := Vector2(0.0, FEET_Y + bob)
	var prog := weapons.skalka_slash_progress()
	if prog >= 0.0 and not _attack_frames.is_empty():
		var aidx := clampi(int(prog * float(_attack_frames.size())), 0, _attack_frames.size() - 1)
		SpriteCache.draw_feet(self, _attack_frames[aidx], feet, box, FOOT_FRAC, mod, flip_x)
		return
	var widx := (int(walk_phase / (PI * 0.5)) % frames.size()) if is_moving else IDLE_FRAME % frames.size()
	SpriteCache.draw_feet(self, frames[widx], feet, box, FOOT_FRAC, mod, flip_x)
