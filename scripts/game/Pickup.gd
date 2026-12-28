class_name Pickup
extends Node2D

## Подбираемые предметы на дворе:
## "xp" — опыт, "talon" — талоны, "kefir" — лечение (+35% HP),
## "buff_power" — Сгущёнка (10с +40% урон и +25% скорость атак),
## "buff_speed" — Турбо-валенки (8с +35% скорость + магнит на всю карту),
## "buff_shield" — Красный оберег (6с неуязвимость),
## "glasses" — Очковшки (редкая находка: +15 талонов, +10% урона навсегда в забеге, ачивки).

var kind: String = "xp"
var value: int = 10
var magnetized: bool = false
var life_time: float = 0.0
var bob_offset: float = 0.0

func setup(p_kind: String, p_pos: Vector2, p_value: int = 10) -> void:
	kind = p_kind
	global_position = p_pos
	value = p_value
	bob_offset = randf() * TAU
	if kind in ["kefir", "buff_power", "buff_speed", "buff_shield", "glasses"]:
		z_index = 6
	else:
		z_index = 3

func is_rare() -> bool:
	return kind in ["buff_power", "buff_speed", "buff_shield", "glasses", "kefir"]

func _process(delta: float) -> void:
	life_time += delta
	queue_redraw()

func _draw() -> void:
	var bob: float = sin(life_time * 5.0 + bob_offset) * 3.0
	var pos := Vector2(0.0, bob)

	if kind == "xp":
		var col := Color(0.28, 0.82, 0.98, 1.0) if value < 20 else Color(0.76, 0.36, 0.98, 1.0)
		var r: float = 6.5 if value < 20 else 8.5
		draw_circle(pos, r + 3.5, Color(col.r, col.g, col.b, 0.25))
		draw_colored_polygon(PackedVector2Array([
			pos + Vector2(0.0, -r),
			pos + Vector2(r * 0.78, 0.0),
			pos + Vector2(0.0, r),
			pos + Vector2(-r * 0.78, 0.0)
		]), col)
		draw_circle(pos + Vector2(-1.5, -1.5), 2.0, Color(1, 1, 1, 0.92))

	elif kind == "talon":
		var r := 9.5
		draw_circle(pos, r + 4.0, Color(0.94, 0.74, 0.22, 0.28))
		draw_circle(pos, r, Color(0.94, 0.74, 0.22, 1.0))
		draw_circle(pos, r, Color(0.45, 0.28, 0.05, 1.0), false, 2.2)
		draw_line(pos + Vector2(-4.0, 0.0), pos + Vector2(4.0, 0.0), Color(1.0, 0.95, 0.72, 0.95), 2.2)
		draw_line(pos + Vector2(0.0, -4.0), pos + Vector2(0.0, 4.0), Color(1.0, 0.95, 0.72, 0.95), 2.2)

	elif kind == "kefir":
		# Бутылка кефира (+35% HP)
		draw_circle(pos, 17.0, Color(0.32, 0.92, 0.50, 0.25))
		draw_rect(Rect2(pos + Vector2(-7.5, -7.0), Vector2(15.0, 19.0)), Color(0.96, 0.98, 1.0, 1.0), true)
		draw_rect(Rect2(pos + Vector2(-4.5, -13.0), Vector2(9.0, 7.0)), Color(0.24, 0.64, 0.88, 1.0), true)
		draw_rect(Rect2(pos + Vector2(-5.5, -15.5), Vector2(11.0, 3.5)), Color(0.20, 0.70, 0.34, 1.0), true)
		draw_rect(Rect2(pos + Vector2(-7.5, -7.0), Vector2(15.0, 19.0)), Color(0.08, 0.08, 0.12, 1.0), false, 2.0)

	elif kind == "buff_power":
		# Банка сгущёнки / Перегруз (+40% урон и +25% скорострельность на 10с)
		draw_circle(pos, 20.0, Color(1.0, 0.48, 0.14, 0.30))
		draw_rect(Rect2(pos + Vector2(-10.0, -9.0), Vector2(20.0, 20.0)), Color(0.88, 0.22, 0.18, 1.0), true)
		draw_rect(Rect2(pos + Vector2(-10.0, -3.0), Vector2(20.0, 8.0)), Color(0.96, 0.86, 0.52, 1.0), true)
		draw_line(pos + Vector2(-10.0, -9.0), pos + Vector2(10.0, -9.0), Color(0.82, 0.84, 0.88, 1.0), 3.0)
		draw_rect(Rect2(pos + Vector2(-10.0, -9.0), Vector2(20.0, 20.0)), Color(0.08, 0.06, 0.08, 1.0), false, 2.2)

	elif kind == "buff_speed":
		# Турбо-валенки (+35% скорость + магнит на всю карту на 8с)
		draw_circle(pos, 20.0, Color(0.24, 0.86, 0.98, 0.30))
		draw_colored_polygon(PackedVector2Array([
			pos + Vector2(-10.0, 10.0),
			pos + Vector2(8.0, 10.0),
			pos + Vector2(8.0, 3.0),
			pos + Vector2(-1.0, 2.0),
			pos + Vector2(-1.0, -11.0),
			pos + Vector2(-10.0, -11.0)
		]), Color(0.32, 0.78, 0.96, 1.0))
		draw_polyline(PackedVector2Array([
			pos + Vector2(-10.0, 10.0),
			pos + Vector2(8.0, 10.0),
			pos + Vector2(8.0, 3.0),
			pos + Vector2(-1.0, 2.0),
			pos + Vector2(-1.0, -11.0),
			pos + Vector2(-10.0, -11.0),
			pos + Vector2(-10.0, 10.0)
		]), Color(0.08, 0.08, 0.12, 1.0), 2.2, true)
		draw_line(pos + Vector2(-11.0, -11.0), pos + Vector2(0.0, -11.0), Color(0.96, 0.92, 0.82, 1.0), 3.5)

	elif kind == "buff_shield":
		# Красный оберег (6с неуязвимость)
		draw_circle(pos, 20.0, Color(0.95, 0.22, 0.22, 0.28))
		var pts := PackedVector2Array()
		for i in range(10):
			var ang: float = -PI * 0.5 + float(i) * (TAU / 10.0)
			var rad: float = 13.0 if i % 2 == 0 else 5.8
			pts.append(pos + Vector2(cos(ang) * rad, sin(ang) * rad))
		draw_colored_polygon(pts, Color(0.92, 0.18, 0.18, 1.0))
		draw_circle(pos, 5.0, Color(0.98, 0.84, 0.28, 1.0))
		draw_arc(pos, 13.0, 0.0, TAU, 20, Color(0.98, 0.90, 0.75, 0.85), 1.8)

	elif kind == "glasses":
		# Очковшки (редкая очковая находка!)
		var pulse: float = 0.28 + 0.14 * sin(life_time * 6.0)
		draw_circle(pos, 24.0, Color(0.96, 0.80, 0.22, pulse))
		var tex := SpriteCache.get_tex("glasses.png")
		if tex != null:
			SpriteCache.draw_fitted(self, tex, pos, Vector2(40.0, 40.0))
		else:
			# Советские очки в роговой/золотой оправе
			draw_circle(pos + Vector2(-9.0, 0.0), 8.0, Color(0.84, 0.96, 1.0, 0.92))
			draw_circle(pos + Vector2(9.0, 0.0), 8.0, Color(0.84, 0.96, 1.0, 0.92))
			draw_arc(pos + Vector2(-9.0, 0.0), 8.0, 0.0, TAU, 20, Color(0.95, 0.76, 0.22, 1.0), 2.8)
			draw_arc(pos + Vector2(9.0, 0.0), 8.0, 0.0, TAU, 20, Color(0.95, 0.76, 0.22, 1.0), 2.8)
			draw_line(pos + Vector2(-1.2, 0.0), pos + Vector2(1.2, 0.0), Color(0.95, 0.76, 0.22, 1.0), 2.8)
			# Блик на линзах
			draw_line(pos + Vector2(-12.0, -3.0), pos + Vector2(-7.0, 3.0), Color(1.0, 1.0, 1.0, 0.95), 2.0)
			draw_line(pos + Vector2(6.0, -3.0), pos + Vector2(11.0, 3.0), Color(1.0, 1.0, 1.0, 0.95), 2.0)
