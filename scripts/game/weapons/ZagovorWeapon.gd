class_name ZagovorWeapon
extends WeaponBase

## Святая вода / Заговор: самонаводящиеся разряды по ближайшим врагам.

func update(delta: float, lv: int, player: PlayerBabka, world: GameWorld) -> void:
	cd -= delta
	if cd > 0.0:
		return
	cd = maxf(0.45, 1.35 - float(lv) * 0.14) * player.get_effective_cooldown_mult()

	var bolts := mini(5, 1 + int(lv / 2)) + player.get_extra_projectiles()
	var dmg := (19.0 + float(lv) * 7.0) * player.get_effective_damage_mult()
	var pierce := 1 if lv >= 5 else 0
	var targets := world.find_nearest_enemies(player.global_position, 420.0, bolts)
	if targets.is_empty():
		return

	for i in range(targets.size()):
		var t: Node2D = targets[i]
		if not is_instance_valid(t):
			continue
		var dir := (t.global_position - player.global_position).normalized()
		var spread := 0.0 if targets.size() == 1 else (float(i) - float(targets.size() - 1) * 0.5) * 0.16
		world.spawn_player_bolt(player.global_position, dir.rotated(spread), dmg, t, pierce)

	AudioSynth.play_sfx("zap", 0.10, -2.0)
