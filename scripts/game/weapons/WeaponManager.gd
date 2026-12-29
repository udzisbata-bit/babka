class_name WeaponManager
extends RefCounted

## Менеджер модульных оружий: загружает классы из GameData.WEAPONS и обновляет их в одном цикле.

var active: Dictionary = {}
var levels: Dictionary = {}

func sync_from_levels(p_levels: Dictionary) -> void:
	levels = p_levels
	for id in levels.keys():
		var lv := int(levels[id])
		if lv > 0 and not active.has(id):
			var info: Dictionary = GameData.WEAPONS.get(id, {})
			var script_path := String(info.get("script", ""))
			if script_path != "" and ResourceLoader.exists(script_path):
				var scr = load(script_path)
				if scr != null:
					var inst: WeaponBase = scr.new()
					inst.id = String(id)
					active[id] = inst

func apply_upgrade(id: String, max_lv: int = 6) -> void:
	levels[id] = mini(max_lv, int(levels.get(id, 0)) + 1)
	sync_from_levels(levels)

func update(delta: float, player: PlayerBabka, world: GameWorld) -> void:
	sync_from_levels(levels)
	for id in active.keys():
		var lv := int(levels.get(id, 0))
		if lv > 0:
			(active[id] as WeaponBase).update(delta, lv, player, world)

func draw_back(canvas: CanvasItem, player: PlayerBabka) -> void:
	for id in active.keys():
		var lv := int(levels.get(id, 0))
		if lv > 0:
			(active[id] as WeaponBase).draw_back(canvas, lv, player)

func draw_front(canvas: CanvasItem, player: PlayerBabka) -> void:
	for id in active.keys():
		var lv := int(levels.get(id, 0))
		if lv > 0:
			(active[id] as WeaponBase).draw_front(canvas, lv, player)

func is_skalka_slashing() -> bool:
	return skalka_slash_progress() >= 0.0

## Прогресс удара скалкой 0..1, или -1.0, если удара сейчас нет.
## Нужен, чтобы PlayerBabka проигрывала 6 кадров взмаха синхронно с хитбоксом.
func skalka_slash_progress() -> float:
	if not active.has("skalka"):
		return -1.0
	var st: Dictionary = (active["skalka"] as WeaponBase).state
	var timer: float = float(st.get("slash_timer", 0.0))
	if timer <= 0.0:
		return -1.0
	return clampf(1.0 - timer / maxf(0.01, float(st.get("slash_len", 0.2))), 0.0, 1.0)
