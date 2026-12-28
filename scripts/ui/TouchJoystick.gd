class_name TouchJoystick
extends Control

## Плавающий виртуальный стик для Android (один палец) + поддержка мыши и WASD на ПК.

var active_touch_index: int = -1
var touch_origin: Vector2 = Vector2.ZERO
var touch_current: Vector2 = Vector2.ZERO
var max_radius: float = 64.0
var dead_zone: float = 8.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20

func reset_stick() -> void:
	active_touch_index = -1
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if active_touch_index == -1:
				active_touch_index = st.index
				touch_origin = st.position
				touch_current = st.position
				queue_redraw()
		else:
			if st.index == active_touch_index:
				active_touch_index = -1
				queue_redraw()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == active_touch_index:
			touch_current = sd.position
			var diff := touch_current - touch_origin
			if diff.length() > max_radius:
				touch_origin = touch_current - diff.normalized() * max_radius
			queue_redraw()

func get_move_vector() -> Vector2:
	var v := Vector2.ZERO
	if active_touch_index != -1:
		var diff := touch_current - touch_origin
		var dist := diff.length()
		if dist > dead_zone:
			var strength := clampf((dist - dead_zone) / (max_radius - dead_zone), 0.0, 1.0)
			v = diff.normalized() * strength

	# Поддержка клавиатуры WASD / стрелки для удобного теста на ПК
	var kb := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if kb.length_squared() > 0.0:
		v = kb.normalized()

	return v

func _draw() -> void:
	if active_touch_index == -1:
		return
	# Внешнее кольцо стика
	draw_circle(touch_origin, max_radius, Color(0.10, 0.08, 0.12, 0.34))
	draw_arc(touch_origin, max_radius, 0.0, TAU, 32, Color(0.86, 0.22, 0.20, 0.65), 2.5, true)
	# Ползунок под пальцем
	var diff := (touch_current - touch_origin).limit_length(max_radius)
	var knob := touch_origin + diff
	draw_circle(knob, 24.0, Color(0.84, 0.18, 0.16, 0.72))
	draw_arc(knob, 24.0, 0.0, TAU, 24, Color(0.96, 0.91, 0.82, 0.90), 2.0, true)
