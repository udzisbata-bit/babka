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
	# Вписываем текстуру в target_size с сохранением пропорций (contain),
	# чтобы не рисованные спрайты (напр. 313x512) не растягивались в квадрат.
	var tex_size := Vector2(tex.get_width(), tex.get_height())
	if tex_size.x <= 0.0 or tex_size.y <= 0.0:
		return
	var fit: float = minf(target_size.x / tex_size.x, target_size.y / tex_size.y)
	var draw_size: Vector2 = tex_size * fit
	var rect := Rect2(center - draw_size * 0.5, draw_size)
	if not flip_x:
		canvas.draw_texture_rect(tex, rect, false, modulate)
	else:
		var flipped := Rect2(Vector2(center.x + draw_size.x * 0.5, center.y - draw_size.y * 0.5), Vector2(-draw_size.x, draw_size.y))
		canvas.draw_texture_rect(tex, flipped, false, modulate)
