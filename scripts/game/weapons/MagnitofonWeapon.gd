class_name MagnitofonWeapon
extends WeaponBase

## Магнитофон «Весна»: расходящиеся звуковые волны пост-панка с AoE-уроном и замедлением.

func update(delta: float, lv: int, player: PlayerBabka, world: GameWorld) -> void:
	cd -= delta
	if cd <= 0.0:
		cd = maxf(1.15, 2.75 - float(lv) * 0.25) * player.get_effective_cooldown_mult()
		var max_r := (145.0 + float(lv) * 24.0) * player.area_mult
		var dmg := (14.0 + float(lv) * 5.0) * player.get_effective_damage_mult()
		var slow_fac := maxf(0.45, 0.72 - float(lv) * 0.05)
		var rings: Array = state.get("rings", [])
		rings.append({"radius": 18.0, "max_radius": max_r, "alpha": 1.0})
		state["rings"] = rings
		hit_area(player.global_position, max_r, dmg, world, 100.0, 2.4, slow_fac)
		AudioSynth.play_sfx("wave", 0.04, -1.0)
		world.add_screen_shake(2.2)

	var kept: Array = []
	for ring in (state.get("rings", []) as Array):
		var cur_r := float(ring["radius"]) + delta * 320.0
		var max_r := float(ring["max_radius"])
		if cur_r < max_r:
			ring["radius"] = cur_r
			ring["alpha"] = clampf(1.0 - cur_r / max_r, 0.0, 1.0)
			kept.append(ring)
	state["rings"] = kept

func draw_back(canvas: CanvasItem, _lv: int, _player: PlayerBabka) -> void:
	for ring in (state.get("rings", []) as Array):
		var r := float(ring["radius"])
		var a := float(ring["alpha"])
		canvas.draw_arc(Vector2.ZERO, r, 0.0, TAU, 42, Color(0.28, 0.82, 0.96, a * 0.80), 5.0, true)
		canvas.draw_arc(Vector2.ZERO, maxf(4.0, r - 9.0), 0.0, TAU, 42, Color(0.86, 0.20, 0.18, a * 0.48), 2.4, true)
