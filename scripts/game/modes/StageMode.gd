class_name StageMode
extends RefCounted

## Strategy Pattern для режимов этапа:
## - ArenaMode: свободное перемещение по двору (survivor-like).
## - RunnerMode: беговая дорожка (движение влево-вправо, врата x2/x3, встречные волны).
## Чтобы добавить новый режим (например, защиту точки или босс-комнату) — создайте наследник и пропишите его в create().

var stage_cfg: Dictionary = {}
var distance: float = 0.0
var target_distance: float = 0.0
var scroll_offset: float = 0.0

static func create(cfg: Dictionary) -> StageMode:
	var path := "res://scripts/game/modes/RunnerMode.gd" if String(cfg.get("mode", "arena")) == "runner" else "res://scripts/game/modes/ArenaMode.gd"
	return load(path).new()

func setup(p_cfg: Dictionary, _player: PlayerBabka, _camera: Camera2D, _world: GameWorld) -> void:
	stage_cfg = p_cfg
	target_distance = float(p_cfg.get("target_distance", 0.0))

func update(_delta: float, _player: PlayerBabka, _camera: Camera2D, _world: GameWorld) -> void:
	pass

func constrain_move(move_vec: Vector2, _player: PlayerBabka, _delta: float) -> Vector2:
	return move_vec

func get_default_aim_dir() -> Vector2:
	return Vector2.RIGHT

func get_spawn_pos(player_pos: Vector2, vp: Vector2, zoom: float, _is_boss: bool = false) -> Vector2:
	var ang := randf() * TAU
	var dist := maxf(vp.x, vp.y) * 0.64 + randf_range(35.0, 95.0)
	return player_pos + Vector2(cos(ang), sin(ang)) * dist

func get_far_reposition(player_pos: Vector2) -> Vector2:
	var ang := randf() * TAU
	return player_pos + Vector2(cos(ang), sin(ang)) * 560.0

func camera_anchor(player: PlayerBabka) -> Vector2:
	return player.global_position

func get_progress() -> float:
	if target_distance <= 0.0:
		return -1.0
	return clampf(distance / target_distance, 0.0, 1.0)
