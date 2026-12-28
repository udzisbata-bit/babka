class_name CourtyardBg
extends Node2D

## Бесконечный сумеречный двор между советскими панельками.

const TILE_SIZE := 160
const COL_ASPHALT_A := Color(0.145, 0.138, 0.165, 1.0)
const COL_ASPHALT_B := Color(0.162, 0.152, 0.180, 1.0)
const COL_CRACK := Color(0.095, 0.088, 0.110, 0.9)
const COL_PUDDLE := Color(0.28, 0.15, 0.17, 0.55)
const COL_PUDDLE_GLINT := Color(0.75, 0.28, 0.20, 0.25)
const COL_LEAF := Color(0.72, 0.36, 0.14, 0.65)
const COL_CHALK := Color(0.85, 0.82, 0.76, 0.22)
const COL_GARAGE := Color(0.20, 0.19, 0.22, 1.0)
const COL_GARAGE_ROOF := Color(0.27, 0.24, 0.25, 1.0)
const COL_SUN_SHADOW := Color(0.07, 0.05, 0.08, 0.36)

const BG_PATH := "res://assets/bg/courtyard.jpg"
const GROUND_PATH := "res://assets/bg/ground.png"
const GROUND_TILE_SIZE := 384.0

var focus_pos: Vector2 = Vector2.ZERO
var view_size: Vector2 = Vector2(540.0, 960.0)
var time_acc: float = 0.0
var _bg_tex: Texture2D = null
var _bg_checked: bool = false
var _ground_tex: Texture2D = null
var _ground_checked: bool = false

func _process(delta: float) -> void:
	time_acc += delta
	queue_redraw()

func _get_bg_texture() -> Texture2D:
	if not _bg_checked:
		_bg_checked = true
		if ResourceLoader.exists(BG_PATH):
			var res = load(BG_PATH)
			if res is Texture2D:
				_bg_tex = res
	return _bg_tex

func _draw_photo_bg(tex: Texture2D) -> void:
	# Нарисованный закатный двор (assets/bg/courtyard.jpg): всегда на весь экран,
	# с лёгким параллаксом за камерой. Если файла нет — рисуем процедурный двор.
	var px := clampf(focus_pos.x * 0.10, -64.0, 64.0)
	var py := clampf(focus_pos.y * 0.10, -64.0, 64.0)
	var draw_size := view_size * 1.30
	var center := focus_pos - Vector2(px, py)
	draw_texture_rect(tex, Rect2(center - draw_size * 0.5, draw_size), false)

func _get_ground_tile() -> Texture2D:
	if not _ground_checked:
		_ground_checked = true
		if ResourceLoader.exists(GROUND_PATH):
			var res = load(GROUND_PATH)
			if res is Texture2D:
				_ground_tex = res
	return _ground_tex

func _draw_tiled_ground(tex: Texture2D) -> void:
	# Бесшовный тайл земли (assets/bg/ground.png): повторяется бесконечно по миру.
	# Соседние тайлы зеркалятся по хэшу, чтобы повтор не бросался в глаза.
	var ts: float = GROUND_TILE_SIZE
	var half := view_size * 0.5 + Vector2(ts, ts)
	var min_ix := int(floor((focus_pos.x - half.x) / ts))
	var max_ix := int(ceil((focus_pos.x + half.x) / ts))
	var min_iy := int(floor((focus_pos.y - half.y) / ts))
	var max_iy := int(ceil((focus_pos.y + half.y) / ts))
	for iy in range(min_iy, max_iy + 1):
		for ix in range(min_ix, max_ix + 1):
			var h := _tile_hash(ix * 3 + 7, iy * 5 + 11)
			var sx: float = -1.0 if (h & 1) != 0 else 1.0
			var sy: float = -1.0 if (h & 2) != 0 else 1.0
			var center := Vector2((float(ix) + 0.5) * ts, (float(iy) + 0.5) * ts)
			draw_set_transform(center, 0.0, Vector2(sx, sy))
			draw_texture_rect(tex, Rect2(Vector2(-ts * 0.5, -ts * 0.5), Vector2(ts, ts)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _tile_hash(tx: int, ty: int) -> int:
	var h := (tx * 374761393 + ty * 668265263) ^ (tx * 1274126177)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))

func _draw() -> void:
	var ground := _get_ground_tile()
	if ground != null:
		_draw_tiled_ground(ground)
		_draw_tiles(false)
		return
	var photo := _get_bg_texture()
	if photo != null:
		_draw_photo_bg(photo)
		return
	_draw_tiles(true)

func _draw_tiles(draw_base: bool) -> void:
	var half := view_size * 0.5 + Vector2(TILE_SIZE * 2.0, TILE_SIZE * 2.0)
	var min_tx := int(floor((focus_pos.x - half.x) / float(TILE_SIZE)))
	var max_tx := int(ceil((focus_pos.x + half.x) / float(TILE_SIZE)))
	var min_ty := int(floor((focus_pos.y - half.y) / float(TILE_SIZE)))
	var max_ty := int(ceil((focus_pos.y + half.y) / float(TILE_SIZE)))

	for ty in range(min_ty, max_ty + 1):
		for tx in range(min_tx, max_tx + 1):
			var h := _tile_hash(tx, ty)
			var base := Vector2(float(tx * TILE_SIZE), float(ty * TILE_SIZE))
			var rect := Rect2(base, Vector2(TILE_SIZE, TILE_SIZE))

			# Бетонная плитка двора (в тайловом режиме фон даёт текстура, остаётся только декор)
			if draw_base:
				var col := COL_ASPHALT_A if ((tx + ty) & 1) == 0 else COL_ASPHALT_B
				draw_rect(rect, col, true)
				draw_rect(rect, COL_CRACK, false, 1.5)

			# Тип декора двора по хешу тайла
			var kind := h % 18
			if kind == 0:
				# Лужа, отражающая красный советский закат
				var c := base + Vector2(50.0 + float((h >> 4) % 55), 50.0 + float((h >> 10) % 55))
				draw_circle(c, 26.0, COL_PUDDLE)
				draw_circle(c + Vector2(10.0, -4.0), 16.0, COL_PUDDLE)
				draw_arc(c + Vector2(-4.0, -3.0), 13.0, 0.2, 2.2, 10, COL_PUDDLE_GLINT, 2.0)
			elif kind == 1:
				# Выцветшие детские «классики» на асфальте
				var p := base + Vector2(42.0, 28.0)
				for row in range(4):
					var r := Rect2(p + Vector2(0.0, float(row) * 24.0), Vector2(24.0, 20.0))
					draw_rect(r, COL_CHALK, false, 2.0)
				draw_rect(Rect2(p + Vector2(26.0, 48.0), Vector2(24.0, 20.0)), COL_CHALK, false, 2.0)
			elif kind == 2:
				# Трещина на бетоне
				var p1 := base + Vector2(22.0, 30.0)
				var p2 := p1 + Vector2(44.0, 28.0)
				var p3 := p2 + Vector2(52.0, -14.0)
				var p4 := p3 + Vector2(30.0, 38.0)
				draw_polyline(PackedVector2Array([p1, p2, p3, p4]), COL_CRACK, 2.0, true)
			elif kind == 3:
				# Опавшие осенние листья
				for i in range(4):
					var lx := float((h >> (i * 3)) % 130) + 15.0
					var ly := float((h >> (i * 3 + 7)) % 130) + 15.0
					draw_circle(base + Vector2(lx, ly), 3.2, COL_LEAF)
			elif kind == 4:
				# Покосившийся железный гараж (силуэт сверху + длинная тень)
				var shadow_pts := PackedVector2Array([
					base + Vector2(20.0, 24.0),
					base + Vector2(116.0, 24.0),
					base + Vector2(138.0, 56.0),
					base + Vector2(138.0, 128.0),
					base + Vector2(42.0, 128.0),
					base + Vector2(20.0, 96.0)
				])
				draw_colored_polygon(shadow_pts, COL_SUN_SHADOW)
				var roof := Rect2(base + Vector2(20.0, 24.0), Vector2(96.0, 72.0))
				draw_rect(roof, COL_GARAGE, true)
				draw_rect(Rect2(roof.position + Vector2(5.0, 5.0), roof.size - Vector2(10.0, 10.0)), COL_GARAGE_ROOF, true)
				draw_rect(roof, Color(0.08, 0.07, 0.09, 1.0), false, 2.0)
			elif kind == 5:
				# Ржавые качели / турник (тень + перекладина)
				var bar_l := base + Vector2(30.0, 78.0)
				var bar_r := base + Vector2(126.0, 78.0)
				draw_line(bar_l + Vector2(18.0, 24.0), bar_r + Vector2(18.0, 24.0), COL_SUN_SHADOW, 5.0)
				draw_line(bar_l, bar_r, Color(0.54, 0.25, 0.18, 0.9), 4.0)
				draw_circle(bar_l, 5.0, Color(0.35, 0.18, 0.14, 1.0))
				draw_circle(bar_r, 5.0, Color(0.35, 0.18, 0.14, 1.0))
			elif kind == 6:
				# Тёплый отблеск окна панельки на асфальте
				var glow := base + Vector2(80.0, 80.0)
				var pulse := 0.08 + 0.03 * sin(time_acc * 2.0 + float(h % 7))
				draw_circle(glow, 48.0, Color(0.88, 0.55, 0.22, pulse))
