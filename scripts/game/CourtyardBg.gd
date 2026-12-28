class_name CourtyardBg
extends Node2D

## Параметризуемый процедурный фон (двор панелек, трасса, болото, красный закат).
## Чтобы добавить новый биом — добавьте 1 словарь в BIOMES.

const TILE_SIZE := 160

const BIOMES := {
	"courtyard": {
		"a": Color(0.145, 0.138, 0.165, 1.0), "b": Color(0.162, 0.152, 0.180, 1.0),
		"crack": Color(0.095, 0.088, 0.110, 0.9), "decor_mod": 30, "road": false
	},
	"road": {
		"a": Color(0.12, 0.11, 0.14, 1.0), "b": Color(0.135, 0.12, 0.15, 1.0),
		"crack": Color(0.08, 0.07, 0.09, 0.9), "curb": Color(0.28, 0.24, 0.22, 1.0),
		"road_half": 228.0, "road": true
	},
	"swamp": {
		"a": Color(0.11, 0.15, 0.12, 1.0), "b": Color(0.13, 0.17, 0.14, 1.0),
		"crack": Color(0.06, 0.09, 0.07, 0.9), "decor_mod": 24, "road": false
	},
	"sunset": {
		"a": Color(0.17, 0.11, 0.13, 1.0), "b": Color(0.19, 0.12, 0.15, 1.0),
		"crack": Color(0.10, 0.06, 0.08, 0.9), "decor_mod": 26, "road": false
	}
}

const COL_PUDDLE := Color(0.28, 0.15, 0.17, 0.55)
const COL_PUDDLE_GLINT := Color(0.75, 0.28, 0.20, 0.25)
const COL_LEAF := Color(0.72, 0.36, 0.14, 0.65)
const COL_CHALK := Color(0.85, 0.82, 0.76, 0.22)
const COL_GARAGE := Color(0.20, 0.19, 0.22, 1.0)
const COL_GARAGE_ROOF := Color(0.27, 0.24, 0.25, 1.0)
const COL_SUN_SHADOW := Color(0.07, 0.05, 0.08, 0.36)
const COL_WOOD := Color(0.32, 0.22, 0.15, 1.0)
const COL_WOOD_LIGHT := Color(0.42, 0.30, 0.20, 1.0)
const COL_METAL := Color(0.24, 0.30, 0.26, 1.0)
const COL_BUSH := Color(0.16, 0.24, 0.14, 1.0)

var biome_name: String = "courtyard"
var focus_pos: Vector2 = Vector2.ZERO
var view_size: Vector2 = Vector2(540.0, 960.0)
var time_acc: float = 0.0
var road_scroll: float = 0.0

func configure(p_biome: String) -> void:
	biome_name = p_biome if BIOMES.has(p_biome) else "courtyard"
	queue_redraw()

func _process(delta: float) -> void:
	time_acc += delta
	queue_redraw()

func _tile_hash(tx: int, ty: int) -> int:
	var h := (tx * 374761393 + ty * 668265263) ^ (tx * 1274126177)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

func _draw() -> void:
	var cfg: Dictionary = BIOMES[biome_name]
	if bool(cfg.get("road", false)):
		_draw_road(cfg)
	else:
		_draw_tiles(cfg)

func _draw_road(cfg: Dictionary) -> void:
	var half := view_size * 0.55 + Vector2(TILE_SIZE, TILE_SIZE)
	var min_tx := int(floor((focus_pos.x - half.x) / float(TILE_SIZE)))
	var max_tx := int(ceil((focus_pos.x + half.x) / float(TILE_SIZE)))
	var min_ty := int(floor((focus_pos.y - half.y) / float(TILE_SIZE)))
	var max_ty := int(ceil((focus_pos.y + half.y) / float(TILE_SIZE)))
	var road_half: float = float(cfg.get("road_half", 228.0))
	var curb: Color = cfg.get("curb", Color(0.28, 0.24, 0.22, 1.0))

	for ty in range(min_ty, max_ty + 1):
		var world_y := float(ty * TILE_SIZE)
		for tx in range(min_tx, max_tx + 1):
			var base := Vector2(float(tx * TILE_SIZE), world_y)
			var center_x := base.x + float(TILE_SIZE) * 0.5
			var on_road := absf(center_x) <= road_half
			var col: Color = cfg["a"] if ((tx + ty) & 1) == 0 else cfg["b"]
			if not on_road:
				col = Color(col.r * 0.72, col.g * 0.85, col.b * 0.72, 1.0)
			draw_rect(Rect2(base, Vector2(TILE_SIZE, TILE_SIZE)), col, true)
			if not on_road and _tile_hash(tx, ty) % 3 == 0:
				draw_circle(base + Vector2(80.0, 80.0), 24.0, COL_BUSH)
				draw_circle(base + Vector2(68.0, 86.0), 14.0, COL_LEAF)

	# Бордюры и бегущая разметка трассы (привязаны к road_scroll)
	draw_line(Vector2(-road_half, focus_pos.y - half.y), Vector2(-road_half, focus_pos.y + half.y), curb, 8.0)
	draw_line(Vector2(road_half, focus_pos.y - half.y), Vector2(road_half, focus_pos.y + half.y), curb, 8.0)
	var step := 84.0
	var start_y := floorf((focus_pos.y - half.y - road_scroll) / step) * step + road_scroll
	for lx in [-road_half * 0.34, road_half * 0.34]:
		var y := start_y
		while y < focus_pos.y + half.y:
			draw_line(Vector2(lx, y), Vector2(lx, y + 40.0), Color(0.96, 0.80, 0.34, 0.42), 4.0)
			y += step

func _draw_tiles(cfg: Dictionary) -> void:
	var half := view_size * 0.5 + Vector2(TILE_SIZE * 2.0, TILE_SIZE * 2.0)
	var min_tx := int(floor((focus_pos.x - half.x) / float(TILE_SIZE)))
	var max_tx := int(ceil((focus_pos.x + half.x) / float(TILE_SIZE)))
	var min_ty := int(floor((focus_pos.y - half.y) / float(TILE_SIZE)))
	var max_ty := int(ceil((focus_pos.y + half.y) / float(TILE_SIZE)))
	var mod_n: int = int(cfg.get("decor_mod", 30))

	for ty in range(min_ty, max_ty + 1):
		for tx in range(min_tx, max_tx + 1):
			var h := _tile_hash(tx, ty)
			var base := Vector2(float(tx * TILE_SIZE), float(ty * TILE_SIZE))
			var rect := Rect2(base, Vector2(TILE_SIZE, TILE_SIZE))
			var col: Color = cfg["a"] if ((tx + ty) & 1) == 0 else cfg["b"]
			var tint := float((h >> 8) % 5) * 0.006
			draw_rect(rect, Color(col.r + tint, col.g + tint, col.b + tint, 1.0), true)
			draw_rect(rect, cfg["crack"], false, 1.5)
			_draw_decor(h, base, h % mod_n)

func _draw_decor(h: int, base: Vector2, kind: int) -> void:
	match kind:
		0:
			var c := base + Vector2(50.0 + float((h >> 4) % 55), 50.0 + float((h >> 10) % 55))
			draw_circle(c, 26.0, COL_PUDDLE)
			draw_circle(c + Vector2(10.0, -4.0), 16.0, COL_PUDDLE)
			draw_arc(c + Vector2(-4.0, -3.0), 13.0, 0.2, 2.2, 10, COL_PUDDLE_GLINT, 2.0)
		1:
			var p := base + Vector2(42.0, 28.0)
			for row in range(4):
				draw_rect(Rect2(p + Vector2(0.0, float(row) * 24.0), Vector2(24.0, 20.0)), COL_CHALK, false, 2.0)
			draw_rect(Rect2(p + Vector2(26.0, 48.0), Vector2(24.0, 20.0)), COL_CHALK, false, 2.0)
		2:
			var p1 := base + Vector2(22.0, 30.0)
			var p2 := p1 + Vector2(44.0, 28.0)
			draw_polyline(PackedVector2Array([p1, p2, p2 + Vector2(52.0, -14.0), p2 + Vector2(82.0, 24.0)]), COL_PUDDLE_GLINT * Color(0.4, 0.4, 0.45, 1.0), 2.0, true)
		3:
			for i in range(4):
				draw_circle(base + Vector2(float((h >> (i * 3)) % 130) + 15.0, float((h >> (i * 3 + 7)) % 130) + 15.0), 3.2, COL_LEAF)
		4:
			draw_colored_polygon(PackedVector2Array([
				base + Vector2(20, 24), base + Vector2(116, 24), base + Vector2(138, 56),
				base + Vector2(138, 128), base + Vector2(42, 128), base + Vector2(20, 96)
			]), COL_SUN_SHADOW)
			var roof := Rect2(base + Vector2(20.0, 24.0), Vector2(96.0, 72.0))
			draw_rect(roof, COL_GARAGE, true)
			draw_rect(Rect2(roof.position + Vector2(5.0, 5.0), roof.size - Vector2(10.0, 10.0)), COL_GARAGE_ROOF, true)
			draw_rect(roof, Color(0.08, 0.07, 0.09, 1.0), false, 2.0)
		5:
			var bar_l := base + Vector2(30.0, 78.0)
			var bar_r := base + Vector2(126.0, 78.0)
			draw_line(bar_l + Vector2(18.0, 24.0), bar_r + Vector2(18.0, 24.0), COL_SUN_SHADOW, 5.0)
			draw_line(bar_l, bar_r, Color(0.54, 0.25, 0.18, 0.9), 4.0)
			draw_circle(bar_l, 5.0, Color(0.35, 0.18, 0.14, 1.0))
			draw_circle(bar_r, 5.0, Color(0.35, 0.18, 0.14, 1.0))
		6:
			var pulse := 0.08 + 0.03 * sin(time_acc * 2.0 + float(h % 7))
			draw_circle(base + Vector2(80.0, 80.0), 48.0, Color(0.88, 0.55, 0.22, pulse))
		7:
			var b := base + Vector2(28.0, 92.0)
			draw_rect(Rect2(b + Vector2(10.0, 8.0), Vector2(104.0, 26.0)), COL_SUN_SHADOW, true)
			draw_rect(Rect2(b, Vector2(104.0, 22.0)), COL_WOOD, true)
			draw_rect(Rect2(b + Vector2(0.0, 4.0), Vector2(104.0, 6.0)), COL_WOOD_LIGHT, true)
			draw_rect(Rect2(b + Vector2(6.0, 22.0), Vector2(10.0, 12.0)), Color(0.16, 0.12, 0.10, 1.0), true)
			draw_rect(Rect2(b + Vector2(88.0, 22.0), Vector2(10.0, 12.0)), Color(0.16, 0.12, 0.10, 1.0), true)
		8:
			var d := base + Vector2(56.0, 60.0)
			draw_rect(Rect2(d + Vector2(10.0, 10.0), Vector2(48.0, 40.0)), COL_SUN_SHADOW, true)
			draw_rect(Rect2(d + Vector2(4.0, -8.0), Vector2(40.0, 10.0)), Color(0.18, 0.24, 0.20, 1.0), true)
			draw_rect(Rect2(d, Vector2(48.0, 40.0)), COL_METAL, true)
			draw_rect(Rect2(d, Vector2(48.0, 40.0)), Color(0.08, 0.09, 0.08, 1.0), false, 2.0)
		9:
			var c2 := base + Vector2(80.0, 80.0)
			draw_circle(c2 + Vector2(12.0, 10.0), 30.0, COL_SUN_SHADOW)
			draw_circle(c2, 26.0, COL_BUSH)
			draw_circle(c2 + Vector2(-14.0, 6.0), 16.0, Color(0.20, 0.30, 0.16, 1.0))
			draw_circle(c2 + Vector2(14.0, 4.0), 14.0, Color(0.18, 0.27, 0.15, 1.0))
		10:
			var s := base + Vector2(34.0, 66.0)
			draw_rect(Rect2(s, Vector2(92.0, 52.0)), Color(0.34, 0.27, 0.19, 1.0), true)
			draw_rect(Rect2(s + Vector2(4.0, 4.0), Vector2(84.0, 44.0)), Color(0.44, 0.36, 0.25, 1.0), true)
			draw_rect(Rect2(s, Vector2(92.0, 52.0)), Color(0.20, 0.15, 0.10, 1.0), false, 2.0)
		11:
			var m := base + Vector2(80.0, 80.0)
			draw_circle(m + Vector2(4.0, 4.0), 24.0, Color(0.05, 0.04, 0.06, 0.35))
			draw_circle(m, 22.0, Color(0.19, 0.19, 0.21, 1.0))
			draw_arc(m, 16.0, 0.0, TAU, 16, Color(0.10, 0.10, 0.12, 1.0), 2.0, true)
			draw_line(m + Vector2(-12.0, 0.0), m + Vector2(12.0, 0.0), Color(0.10, 0.10, 0.12, 1.0), 2.0)
