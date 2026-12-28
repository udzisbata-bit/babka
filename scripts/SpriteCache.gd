class_name SpriteCache
extends RefCounted

## Кэш PNG-текстур из res://assets/ с безопасным фоллбэком на процедурную отрисовку.

static var _cache: Dictionary = {}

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

static func draw_cover(canvas: CanvasItem, tex: Texture2D, size: Vector2, modulate: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var tex_size := Vector2(float(tex.get_width()), float(tex.get_height()))
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	var cover := maxf(size.x / tex_size.x, size.y / tex_size.y)
	var dsz := tex_size * cover
	canvas.draw_texture_rect(tex, Rect2((size - dsz) * 0.5, dsz), false, modulate)
