class_name RunnerMode
extends StageMode

## Режим «Беговая дорожка» (Этап 2: Трасса в закат):
## Баба Зина бежит вперёд, маневрирует влево-вправо по асфальту, ловит врата x2 / x3 и закидывает монстров мандаринами!

const ROAD_SPEED := 165.0
const ROAD_HALF_W := 205.0
const PLAYER_Y := 215.0
## Отступ бабки от нижнего края экрана (в игровых единицах). Меньше — ниже.
const BOTTOM_MARGIN := 80.0

func setup(p_cfg: Dictionary, player: PlayerBabka, camera: Camera2D, _world: GameWorld) -> void:
	super.setup(p_cfg, player, camera, _world)
	player.global_position = Vector2(0.0, -PLAYER_Y)
	camera.global_position = Vector2.ZERO

func update(delta: float, player: PlayerBabka, _camera: Camera2D, _world: GameWorld) -> void:
	scroll_offset += ROAD_SPEED * delta
	distance += ROAD_SPEED * delta * 0.24
	player.global_position.y = -PLAYER_Y

func camera_anchor(player: PlayerBabka) -> Vector2:
	var half_h := player.get_viewport_rect().size.y / GameWorld.CAMERA_ZOOM * 0.5
	return Vector2(0.0, player.global_position.y - half_h + BOTTOM_MARGIN)

func constrain_move(move_vec: Vector2, player: PlayerBabka, delta: float) -> Vector2:
	var horiz := clampf(move_vec.x, -1.0, 1.0)
	player.is_moving = true
	if absf(horiz) > 0.08:
		player.global_position.x = clampf(
			player.global_position.x + horiz * player.get_effective_move_speed() * 1.18 * delta,
			-ROAD_HALF_W,
			ROAD_HALF_W
		)
		player.facing_dir = Vector2(signf(horiz), 0.0)
	else:
		player.facing_dir = Vector2(0.0, -1.0)
	return Vector2.ZERO

func get_default_aim_dir() -> Vector2:
	return Vector2.UP

func get_spawn_pos(player_pos: Vector2, vp: Vector2, zoom: float, is_boss: bool = false) -> Vector2:
	var ahead := vp.y / zoom - BOTTOM_MARGIN  # всё, что видно над бабкой
	var sx := 0.0 if is_boss else randf_range(-ROAD_HALF_W + 26.0, ROAD_HALF_W - 26.0)
	var sy := player_pos.y - ahead - (20.0 if is_boss else randf_range(35.0, 110.0))
	return Vector2(sx, sy)

func get_far_reposition(player_pos: Vector2) -> Vector2:
	return Vector2(randf_range(-ROAD_HALF_W + 30.0, ROAD_HALF_W - 30.0), player_pos.y - 800.0)
