class_name Pickup
extends Node2D

## Подбираемые предметы и дорожные врата-множители (x2, x3) из GameData.PICKUPS.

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
	var cfg: Dictionary = GameData.PICKUPS.get(kind, {})
	z_index = int(cfg.get("z", 3))

func is_rare() -> bool:
	return bool(GameData.PICKUPS.get(kind, {}).get("rare", false))

func _process(delta: float) -> void:
	life_time += delta
	queue_redraw()

func _draw() -> void:
	var pos := Vector2(0.0, sin(life_time * 5.0 + bob_offset) * 3.0)
	var cfg: Dictionary = GameData.PICKUPS.get(kind, {})

	if cfg.has("gate_text"):
		_draw_gate(pos, String(cfg["gate_text"]), cfg["gate_col"])
		return

	match kind:
		"xp":
			var col := Color(0.28, 0.82, 0.98, 1.0) if value < 20 else Color(0.76, 0.36, 0.98, 1.0)
			var r := 6.5 if value < 20 else 8.5
			draw_circle(pos, r + 3.5, Color(col.r, col.g, col.b, 0.25))
			draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -r), pos + Vector2(r * 0.78, 0), pos + Vector2(0, r), pos + Vector2(-r * 0.78, 0)]), col)
			draw_circle(pos + Vector2(-1.5, -1.5), 2.0, Color(1, 1, 1, 0.92))
		"talon":
			draw_circle(pos, 13.5, Color(0.94, 0.74, 0.22, 0.28))
			draw_circle(pos, 9.5, Color(0.94, 0.74, 0.22, 1.0))
			draw_arc(pos, 9.5, 0.0, TAU, 16, Color(0.45, 0.28, 0.05, 1.0), 2.2)
			draw_line(pos + Vector2(-4, 0), pos + Vector2(4, 0), Color(1.0, 0.95, 0.72, 0.95), 2.2)
			draw_line(pos + Vector2(0, -4), pos + Vector2(0, 4), Color(1.0, 0.95, 0.72, 0.95), 2.2)
		"kefir":
			draw_circle(pos, 17.0, Color(0.32, 0.92, 0.50, 0.25))
			draw_rect(Rect2(pos + Vector2(-7.5, -7), Vector2(15, 19)), Color(0.96, 0.98, 1.0, 1.0), true)
			draw_rect(Rect2(pos + Vector2(-4.5, -13), Vector2(9, 7)), Color(0.24, 0.64, 0.88, 1.0), true)
			draw_rect(Rect2(pos + Vector2(-5.5, -15.5), Vector2(11, 3.5)), Color(0.20, 0.70, 0.34, 1.0), true)
			draw_rect(Rect2(pos + Vector2(-7.5, -7), Vector2(15, 19)), Color(0.08, 0.08, 0.12, 1.0), false, 2.0)
		"buff_power":
			draw_circle(pos, 20.0, Color(1.0, 0.48, 0.14, 0.30))
			draw_rect(Rect2(pos + Vector2(-10, -9), Vector2(20, 20)), Color(0.88, 0.22, 0.18, 1.0), true)
			draw_rect(Rect2(pos + Vector2(-10, -3), Vector2(20, 8)), Color(0.96, 0.86, 0.52, 1.0), true)
			draw_rect(Rect2(pos + Vector2(-10, -9), Vector2(20, 20)), Color(0.08, 0.06, 0.08, 1.0), false, 2.2)
		"buff_speed":
			draw_circle(pos, 20.0, Color(0.24, 0.86, 0.98, 0.30))
			var boot := PackedVector2Array([pos + Vector2(-10, 10), pos + Vector2(8, 10), pos + Vector2(8, 3), pos + Vector2(-1, 2), pos + Vector2(-1, -11), pos + Vector2(-10, -11)])
			draw_colored_polygon(boot, Color(0.32, 0.78, 0.96, 1.0))
			draw_polyline(boot, Color(0.08, 0.08, 0.12, 1.0), 2.2, true)
		"buff_shield":
			draw_circle(pos, 20.0, Color(0.95, 0.22, 0.22, 0.28))
			var pts := PackedVector2Array()
			for i in range(10):
				var ang := -PI * 0.5 + float(i) * (TAU / 10.0)
				pts.append(pos + Vector2(cos(ang), sin(ang)) * (13.0 if i % 2 == 0 else 5.8))
			draw_colored_polygon(pts, Color(0.92, 0.18, 0.18, 1.0))
			draw_circle(pos, 5.0, Color(0.98, 0.84, 0.28, 1.0))
		"glasses":
			draw_circle(pos, 24.0, Color(0.96, 0.80, 0.22, 0.28 + 0.14 * sin(life_time * 6.0)))
			var tex := SpriteCache.get_tex("glasses.png")
			if tex != null:
				SpriteCache.draw_fitted(self, tex, pos, Vector2(40.0, 40.0))
			else:
				draw_circle(pos + Vector2(-9, 0), 8.0, Color(0.84, 0.96, 1.0, 0.92))
				draw_circle(pos + Vector2(9, 0), 8.0, Color(0.84, 0.96, 1.0, 0.92))
				draw_arc(pos + Vector2(-9, 0), 8.0, 0.0, TAU, 20, Color(0.95, 0.76, 0.22, 1.0), 2.8)
				draw_arc(pos + Vector2(9, 0), 8.0, 0.0, TAU, 20, Color(0.95, 0.76, 0.22, 1.0), 2.8)
				draw_line(pos + Vector2(-1.2, 0), pos + Vector2(1.2, 0), Color(0.95, 0.76, 0.22, 1.0), 2.8)

func _draw_gate(pos: Vector2, text: String, col: Color) -> void:
	var pulse := 0.26 + 0.12 * sin(life_time * 6.0)
	var box := Rect2(pos + Vector2(-48.0, -22.0), Vector2(96.0, 44.0))
	draw_rect(box.grow(6.0), Color(col.r, col.g, col.b, pulse), true)
	draw_rect(box, Color(0.10, 0.06, 0.14, 0.88), true)
	draw_rect(box, col, false, 3.2)
	draw_string(SovietTheme.get_font_bold(), pos + Vector2(-48.0, 10.0), text, HORIZONTAL_ALIGNMENT_CENTER, 96.0, 28, col)
