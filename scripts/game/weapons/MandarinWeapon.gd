class_name MandarinWeapon
extends WeaponBase

## Новогодние мандарины: веерный обстрел вперёд (основное оружие для этапа «Беговая дорожка»).
## Масштабируется от уровня и от врат-множителей x2 / x3 (+extra_proj).

func update(delta: float, lv: int, player: PlayerBabka, world: GameWorld) -> void:
	cd -= delta
	if cd > 0.0:
		return
	cd = maxf(0.28, 0.82 - float(lv) * 0.08) * player.get_effective_cooldown_mult()

	var count := mini(7, 1 + int(lv / 2) + player.get_extra_projectiles())
	var dmg := (16.0 + float(lv) * 6.5) * player.get_effective_damage_mult()
	var pierce := 1 if lv >= 4 else 0
	var base_dir := get_aim_dir(player, world, 460.0)
	var base_ang := base_dir.angle()

	for i in range(count):
		var spread := 0.0 if count == 1 else (float(i) - float(count - 1) * 0.5) * 0.15
		world.spawn_mandarin(player.global_position + base_dir.rotated(spread) * 18.0, base_ang + spread, dmg, pierce)

	AudioSynth.play_sfx("zap", 0.12, -3.0)
