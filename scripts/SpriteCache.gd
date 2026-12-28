class_name SpriteCache
extends RefCounted

## Автоматически подгружает PNG-спрайты из res://assets/sprites/, если они добавлены.
## Если файла нет — игра плавно использует встроенную векторную отрисовку.

static var _cache: Dictionary = {}

static func get_tex(file_name: String) -> Texture2D:
	if _cache.has(file_name):
		return _cache[file_name]
	var path := "res://assets/sprites/" + file_name
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			_cache[file_name] = res
			return res
	_cache[file_name] = null
	return null

static func draw_fitted(canvas: CanvasItem, tex: Texture2D, center: Vector2, target_size: Vector2, modulate: Color = Color(1, 1, 1, 1), flip_x: bool = false) -> void:
	if tex == null:
		return
	var rect := Rect2(center - target_size * 0.5, target_size)
	if not flip_x:
		canvas.draw_texture_rect(tex, rect, false, modulate)
	else:
		var flipped := Rect2(Vector2(center.x + target_size.x * 0.5, center.y - target_size.y * 0.5), Vector2(-target_size.x, target_size.y))
		canvas.draw_texture_rect(tex, flipped, false, modulate)
