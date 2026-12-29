class_name SkalkaWeapon
extends WeaponBase

## Скалка: ближний круговой удар с отбрасыванием и спрайтом skalka.png.

const PIN_AXIS_ANGLE := -0.719
const SLASH_TIME := 0.30   # длительность взмаха: столько же играет покадровая анимация удара

func update(delta: float, lv: int, player: PlayerBabka, world: GameWorld) -> void:
	state["slash_timer"] = maxf(0.0, float(state.get("slash_timer", 0.0)) - delta)
	cd -= delta
	if cd > 0.0:
		return
	cd = maxf(0.42, 1.08 - float(lv) * 0.11) * player.get_effective_cooldown_mult()

	var dir := get_aim_dir(player, world, 220.0)
	var radius := (104.0 + float(lv) * 14.0) * player.area_mult
	var both := lv >= 4
	var dmg := (18.0 + float(lv) * 7.5) * player.get_effective_damage_mult()

	state["slash_timer"] = SLASH_TIME
	state["slash_len"] = SLASH_TIME
	state["slash_radius"] = radius
	state["slash_both"] = both
	state["slash_dir"] = dir

	hit_cone(player.global_position, radius, dir, 0.15 if both else -0.05, both, dmg, world, 210.0)
	AudioSynth.play_sfx("hit", 0.09, 0.0)
	world.add_screen_shake(3.0)

func draw_front(canvas: CanvasItem, _lv: int, player: PlayerBabka) -> void:
	var timer: float = float(state.get("slash_timer", 0.0))
	if timer <= 0.0:
		return
	var progress := 1.0 - (timer / maxf(0.01, float(state.get("slash_len", SLASH_TIME))))
	var alpha := clampf(1.0 - progress, 0.0, 1.0)
	var dir: Vector2 = state.get("slash_dir", Vector2.RIGHT)
	var base_ang := dir.angle()
	var r: float = float(state.get("slash_radius", 115.0))
	var both: bool = bool(state.get("slash_both", false))

	_draw_arc_pair(canvas, r, base_ang, progress, alpha)
	if both:
		_draw_arc_pair(canvas, r, base_ang + PI, progress, alpha)

	# Если у Бабы Зины есть покадровый удар (babka_attack_*.png) — скалка уже нарисована в арте,
	# отдельный спрайт скалки сверху даёт «две скалки», поэтому его пропускаем. Дуги свиста остаются.
	var pin_tex := SpriteCache.get_tex("skalka.png")
	if pin_tex != null and not player.uses_attack_frames():
		var pin_ang := base_ang + lerpf(-1.25, 1.25, progress)
		_draw_pin(canvas, pin_tex, pin_ang, r, alpha)
		if both:
			_draw_pin(canvas, pin_tex, pin_ang + PI, r, alpha)

func _draw_arc_pair(canvas: CanvasItem, r: float, ang: float, progress: float, alpha: float) -> void:
	canvas.draw_arc(Vector2.ZERO, r * (0.85 + 0.15 * progress), ang - 1.35, ang + 1.35, 22, Color(0.95, 0.24, 0.20, alpha * 0.88), 11.0, true)
	canvas.draw_arc(Vector2.ZERO, r * (0.78 + 0.14 * progress), ang - 1.20, ang + 1.20, 20, Color(0.98, 0.94, 0.84, alpha * 0.96), 5.0, true)

func _draw_pin(canvas: CanvasItem, tex: Texture2D, ang: float, radius: float, alpha: float) -> void:
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var k := (radius * 0.95) / sqrt(tw * tw + th * th)
	var center := Vector2(cos(ang), sin(ang)) * (radius * 0.52)
	canvas.draw_set_transform(center, ang - PIN_AXIS_ANGLE, Vector2.ONE)
	canvas.draw_texture_rect(tex, Rect2(Vector2(-tw * k * 0.5, -th * k * 0.5), Vector2(tw * k, th * k)), false, Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
