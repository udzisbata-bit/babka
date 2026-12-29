class_name TouchJoystick
extends Control

## Джойстик с фиксированным радиусом прямо вокруг Бабы Зины (одно касание + WASD на ПК).
## Центр кольца всегда привязан к игроку, поэтому джойстик не убегает за экран.

var target: Node2D = null
var active_touch_index: int = -1
var touch_origin: Vector2 = Vector2.ZERO
var touch_current: Vector2 = Vector2.ZERO
var max_radius: float = 56.0
var knob_radius: float = 12.0
var dead_zone: float = 6.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		reset_stick()

func reset_stick() -> void:
	if active_touch_index != -1:
		active_touch_index = -1
		queue_redraw()

func _get_center() -> Vector2:
	if is_instance_valid(target):
		return target.get_global_transform_with_canvas().origin
	return get_viewport_rect().size * 0.5

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not st.canceled:
			if active_touch_index == -1:
				active_touch_index = st.index
				touch_origin = st.position
				touch_current = st.position
				queue_redraw()
		elif st.index == active_touch_index:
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
		var diff := (touch_current - touch_origin).limit_length(max_radius)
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

func _process(_delta: float) -> void:
	if visible:
		queue_redraw()

## Джойстик работает, но не рисуется. Поставь true, чтобы вернуть кольцо.
const SHOW_STICK := false

func _draw() -> void:
	if not SHOW_STICK:
		return
	var center := _get_center()
	var mv := get_move_vector()
	var active := active_touch_index != -1 or mv.length_squared() > 0.001
	var diff := mv * max_radius
	if active_touch_index != -1 and mv.length_squared() <= 0.001:
		diff = (touch_current - touch_origin).limit_length(dead_zone)

	# Кольцо-радиус вокруг бабки
	draw_circle(center, max_radius, Color(0.08, 0.06, 0.10, 0.28 if active else 0.16))
	draw_arc(center, max_radius, 0.0, TAU, 36, Color(0.95, 0.90, 0.82, 0.65 if active else 0.28), 2.0, true)

	# Ползунок и сектор направления на кольце вокруг бабки
	var knob := center + diff
	if diff.length() > dead_zone:
		var ang := diff.angle()
		draw_arc(center, max_radius, ang - 0.42, ang + 0.42, 16, Color(0.90, 0.22, 0.20, 0.92), 3.6, true)
		draw_line(center, knob, Color(0.90, 0.22, 0.20, 0.48), 2.0, true)
		draw_circle(knob, knob_radius, Color(0.86, 0.18, 0.16, 0.78))
		draw_arc(knob, knob_radius, 0.0, TAU, 20, Color(0.96, 0.91, 0.82, 0.92), 1.8, true)
