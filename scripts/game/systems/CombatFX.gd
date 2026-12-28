class_name CombatFX
extends Node2D

## Визуальные эффекты боя: тряска камеры, частицы, всплывающие цифры урона и радар-стрелки.

var particles: Array[Dictionary] = []
var damage_texts: Array[Dictionary] = []
var shake_strength: float = 0.0
var shake_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	z_index = 8

func add_shake(amount: float) -> void:
	shake_strength = minf(14.0, shake_strength + amount)

func spawn_damage_text(pos: Vector2, amount: float, is_gold: bool = false, custom_text: String = "") -> void:
	if damage_texts.size() > 36:
		damage_texts.pop_front()
	damage_texts.append({
		"pos": pos + Vector2(randf_range(-10.0, 10.0), -18.0),
		"text": custom_text if custom_text != "" else str(int(round(amount))),
		"color": SovietTheme.COL_GOLD if is_gold else SovietTheme.COL_CREAM,
		"life": 0.65, "max_life": 0.65
	})

func spawn_particles(pos: Vector2, col: Color, count: int) -> void:
	for i in range(count):
		if particles.size() > 70:
			particles.pop_front()
		var ang := randf() * TAU
		particles.append({
			"pos": pos,
			"vel": Vector2(cos(ang), sin(ang)) * randf_range(45.0, 155.0),
			"color": col,
			"size": randf_range(2.8, 5.6),
			"life": randf_range(0.22, 0.45),
			"max_life": 0.45
		})

func step(delta: float, camera: Camera2D, base_cam_pos: Vector2, world: GameWorld) -> void:
	if shake_strength > 0.1:
		shake_offset = Vector2(randf_range(-shake_strength, shake_strength), randf_range(-shake_strength, shake_strength))
		shake_strength = maxf(0.0, shake_strength - delta * 28.0)
	else:
		shake_offset = Vector2.ZERO
		shake_strength = 0.0
	camera.global_position = base_cam_pos + shake_offset

	var kept_p: Array[Dictionary] = []
	for p in particles:
		var lf := float(p["life"]) - delta
		if lf > 0.0:
			p["life"] = lf
			p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
			p["vel"] = (p["vel"] as Vector2) * maxf(0.0, 1.0 - delta * 4.5)
			kept_p.append(p)
	particles = kept_p

	var kept_t: Array[Dictionary] = []
	for dt in damage_texts:
		var lf := float(dt["life"]) - delta
		if lf > 0.0:
			dt["life"] = lf
			dt["pos"] = (dt["pos"] as Vector2) + Vector2(0.0, -48.0 * delta)
			kept_t.append(dt)
	damage_texts = kept_t

	_radar_world = world
	queue_redraw()

var _radar_world: GameWorld = null

func _draw() -> void:
	for p in particles:
		var a := clampf(float(p["life"]) / maxf(0.01, float(p["max_life"])), 0.0, 1.0)
		var c: Color = p["color"]
		draw_circle(p["pos"], float(p["size"]) * a, Color(c.r, c.g, c.b, a))

	var font := SovietTheme.get_font_bold()
	for dt in damage_texts:
		var a := clampf(float(dt["life"]) / maxf(0.01, float(dt["max_life"])), 0.0, 1.0)
		var c: Color = dt["color"]
		var pos: Vector2 = dt["pos"]
		var s: String = dt["text"]
		draw_string(font, pos + Vector2(1.5, 1.5), s, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(0.05, 0.04, 0.06, a * 0.9))
		draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_CENTER, -1, 18, Color(c.r, c.g, c.b, a))

	if not is_instance_valid(_radar_world) or not is_instance_valid(_radar_world.player):
		return
	var cam := _radar_world.camera
	var zoom := GameWorld.CAMERA_ZOOM
	var half_vp := (get_viewport_rect().size / zoom) * 0.44
	var origin := _radar_world.player.global_position
	for c in _radar_world.chests:
		if is_instance_valid(c) and c.hp > 0.0:
			_draw_pointer(origin, cam.global_position, half_vp, c.global_position, "СУНДУК", SovietTheme.COL_GOLD)
	for e in _radar_world.enemies:
		if is_instance_valid(e) and e.hp > 0.0 and e.is_boss:
			_draw_pointer(origin, cam.global_position, half_vp, e.global_position, "БОСС!", SovietTheme.COL_CRIMSON_HOVER)
	for pk in _radar_world.pickups:
		if is_instance_valid(pk) and pk.kind == "glasses":
			_draw_pointer(origin, cam.global_position, half_vp, pk.global_position, "ОЧКИ", Color(0.32, 0.94, 1.0, 1.0))

func _draw_pointer(origin: Vector2, cam_pos: Vector2, half_vp: Vector2, target_pos: Vector2, label: String, col: Color) -> void:
	var diff := target_pos - origin
	if absf(diff.x) <= half_vp.x and absf(diff.y) <= half_vp.y:
		return
	var dir := diff.normalized()
	var edge_dist := minf(half_vp.x / maxf(0.01, absf(dir.x)), half_vp.y / maxf(0.01, absf(dir.y)))
	var pt := cam_pos + dir * (edge_dist - 12.0)
	var perp := Vector2(-dir.y, dir.x)
	var tri := PackedVector2Array([pt + dir * 13.0, pt - dir * 7.0 + perp * 8.0, pt - dir * 7.0 - perp * 8.0])
	draw_colored_polygon(tri, col)
	draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color(0.05, 0.04, 0.06, 1.0), 2.0, true)
	draw_string(SovietTheme.get_font_bold(), pt - dir * 24.0 + Vector2(-36.0, 4.0), label, HORIZONTAL_ALIGNMENT_CENTER, 72.0, 12, col)
