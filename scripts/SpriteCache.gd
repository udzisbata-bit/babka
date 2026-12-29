class_name SpriteCache
extends RefCounted

## Кэш PNG-текстур из res://assets/ с безопасным фоллбэком на процедурную отрисовку.

static var _cache: Dictionary = {}
static var _frames_cache: Dictionary = {}

static func get_tex(file_name: String, base_dir: String = "res://assets/sprites/") -> Texture2D:
	var key := base_dir + file_name
	if _cache.has(key):
		return _cache[key]
	if ResourceLoader.exists(key):
		var res = load(key)
		if res is Texture2D:
			_cache[key] = res
			return res
	_cache[key] = null
	return null

static func get_bg(file_name: String) -> Texture2D:
	return get_tex(file_name, "res://assets/bg/")

## Кадры анимации: `<prefix>0.png`, `<prefix>1.png`, ... `<prefix>(count-1).png`.
## Пустой массив, если не нашёлся хотя бы один кадр — вызывающий рисует статичный спрайт.
static func get_frames(prefix: String, count: int, base_dir: String = "res://assets/sprites/") -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	if prefix == "" or count <= 0:
		return out
	var key := base_dir + prefix + "#" + str(count)
	if _frames_cache.has(key):
		var cached: Array[Texture2D] = _frames_cache[key]
		return cached
	for i in range(count):
		var tex := get_tex("%s%d.png" % [prefix, i], base_dir)
		if tex == null:
			out.clear()
			break
		out.append(tex)
	_frames_cache[key] = out
	return out

static func draw_fitted(canvas: CanvasItem, tex: Texture2D, center: Vector2, target_size: Vector2, modulate: Color = Color.WHITE, flip_x: bool = false) -> void:
	if tex == null:
		return
	var tex_size := Vector2(float(tex.get_width()), float(tex.get_height()))
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	var fit := minf(target_size.x / tex_size.x, target_size.y / tex_size.y)
	var draw_size := tex_size * fit
	if not flip_x:
		canvas.draw_texture_rect(tex, Rect2(center - draw_size * 0.5, draw_size), false, modulate)
	else:
		canvas.draw_set_transform(center, 0.0, Vector2(-1.0, 1.0))
		canvas.draw_texture_rect(tex, Rect2(-draw_size * 0.5, draw_size), false, modulate)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Тот же fitted-режим, но точка привязки — «линия опоры» (ступни) на высоте foot_frac от верха кадра.
## Нужна, чтобы персонаж не прыгал вверх-вниз между кадрами разной высоты.
static func draw_feet(canvas: CanvasItem, tex: Texture2D, feet_pos: Vector2, target_size: Vector2, foot_frac: float = 0.96, modulate: Color = Color.WHITE, flip_x: bool = false) -> void:
	if tex == null:
		return
	var tex_size := Vector2(float(tex.get_width()), float(tex.get_height()))
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	var fit := minf(target_size.x / tex_size.x, target_size.y / tex_size.y)
	var draw_size := tex_size * fit
	var center := Vector2(feet_pos.x, feet_pos.y - draw_size.y * (foot_frac - 0.5))
	draw_fitted(canvas, tex, center, target_size, modulate, flip_x)

static func draw_cover(canvas: CanvasItem, tex: Texture2D, size: Vector2, modulate: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var tex_size := Vector2(float(tex.get_width()), float(tex.get_height()))
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	var cover := maxf(size.x / tex_size.x, size.y / tex_size.y)
	var dsz := tex_size * cover
	canvas.draw_texture_rect(tex, Rect2((size - dsz) * 0.5, dsz), false, modulate)
