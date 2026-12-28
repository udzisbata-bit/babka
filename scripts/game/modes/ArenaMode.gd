class_name ArenaMode
extends StageMode

## Классическая свободная арена во дворе (Этап 1 и будущие открытые локации).

func update(delta: float, _player: PlayerBabka, _camera: Camera2D, _world: GameWorld) -> void:
	if target_distance > 0.0:
		distance += delta
