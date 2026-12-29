extends Node

## Корневой контроллер экранов игры «Последняя пятилетка».
## Управляет меню, базой (Квартира/Дача), выбором этапов, катсценами, магазином, ачивками и боевым миром.

var ui_layer: CanvasLayer
var main_menu: MainMenuUI
var stages_ui: StageSelectUI
var base_ui: BaseUI
var communal_ui: CommunalUI
var cutscene_ui: CutsceneUI
var kiosk_ui: KioskShopUI
var shop_ui: ShopStubUI
var achievements_ui: AchievementsUI
var game_world: GameWorld

var _after_cutscene_stage: String = ""
var _cutscene_return_to_stages: bool = false

func _ready() -> void:
	ThemeDB.fallback_font = SovietTheme.get_font()
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	_show_main_menu()

func _ensure_overlay(var_name: String, cls: GDScript) -> Control:
	var node = get(var_name)
	if not is_instance_valid(node):
		node = cls.new()
		set(var_name, node)
		ui_layer.add_child(node)
		match var_name:
			"main_menu":
				node.play_pressed.connect(func(): _start_game("courtyard"))
				node.stages_pressed.connect(func(): _open_overlay("stages_ui", StageSelectUI))
				node.base_pressed.connect(func(): _open_overlay("communal_ui", CommunalUI))
				node.kiosk_pressed.connect(func(): _open_overlay("kiosk_ui", KioskShopUI))
				node.shop_pressed.connect(func(): _open_overlay("shop_ui", ShopStubUI))
				node.achievements_pressed.connect(func(): _open_overlay("achievements_ui", AchievementsUI))
			"stages_ui":
				node.closed.connect(_return_to_menu)
				node.stage_selected.connect(_on_stage_selected)
				node.cutscene_requested.connect(_on_cutscene_requested)
			"communal_ui":
				node.closed.connect(_return_to_menu)
				node.play_pressed.connect(func(): _start_game("courtyard"))
				node.other_pressed.connect(func():
					communal_ui.visible = false
					_open_overlay("base_ui", BaseUI))
			"base_ui":
				node.closed.connect(_return_to_menu)
				node.play_pressed.connect(func(): _start_game("courtyard"))
			"cutscene_ui":
				node.finished.connect(_on_cutscene_finished)
				node.closed.connect(_on_cutscene_closed)
			"kiosk_ui":
				node.closed.connect(_return_to_menu)
				node.play_from_shop.connect(func(): _start_game("courtyard"))
			"shop_ui", "achievements_ui":
				node.closed.connect(_return_to_menu)
	else:
		node.visible = true
		if node.has_method("refresh"):
			node.refresh()
	return node

func _open_overlay(var_name: String, cls: GDScript) -> void:
	var target := _ensure_overlay(var_name, cls)
	if is_instance_valid(main_menu):
		main_menu.visible = false
	target.visible = true

func _return_to_menu() -> void:
	AudioSynth.set_context("menu")
	_after_cutscene_stage = ""
	_cutscene_return_to_stages = false
	for ov in [stages_ui, base_ui, communal_ui, kiosk_ui, shop_ui, achievements_ui, cutscene_ui]:
		if is_instance_valid(ov):
			ov.visible = false
	if is_instance_valid(main_menu):
		main_menu.visible = true
		main_menu.refresh_stats()

func _show_main_menu() -> void:
	if is_instance_valid(game_world):
		game_world.queue_free()
		game_world = null
	_ensure_overlay("main_menu", MainMenuUI)
	_return_to_menu()

func _on_stage_selected(stage_id: String, with_intro: bool) -> void:
	if not GameState.is_stage_unlocked(stage_id):
		return
	var st := StagesData.get_stage(stage_id)
	var intro_id := String(st.get("intro_cutscene", ""))
	if with_intro and intro_id != "":
		_play_cutscene(intro_id, stage_id, false, true)
	else:
		_start_game(stage_id)

func _on_cutscene_requested(cutscene_id: String, stage_id: String, locked: bool) -> void:
	_play_cutscene(cutscene_id, "" if locked else stage_id, locked, true)

func _play_cutscene(cutscene_id: String, then_stage_id: String, locked: bool = false, return_to_stages: bool = false) -> void:
	_after_cutscene_stage = then_stage_id
	_cutscene_return_to_stages = return_to_stages
	AudioSynth.set_context("cutscene")
	for ov in [main_menu, stages_ui, base_ui, communal_ui, kiosk_ui, shop_ui, achievements_ui]:
		if is_instance_valid(ov):
			ov.visible = false
	var cui := _ensure_overlay("cutscene_ui", CutsceneUI) as CutsceneUI
	if not cui.play(cutscene_id, then_stage_id, locked):
		_on_cutscene_finished()

func _on_cutscene_closed() -> void:
	var target := _after_cutscene_stage
	_after_cutscene_stage = ""
	if target == "__next_day__":
		GameState.advance_story_day()
		_show_main_menu()
		return
	if is_instance_valid(game_world):
		_show_main_menu()
		return
	if is_instance_valid(cutscene_ui):
		cutscene_ui.visible = false
	if _cutscene_return_to_stages and is_instance_valid(stages_ui):
		_cutscene_return_to_stages = false
		stages_ui.refresh()
		stages_ui.visible = true
	else:
		_return_to_menu()

func _on_cutscene_finished() -> void:
	var target := _after_cutscene_stage
	var ret_stages := _cutscene_return_to_stages
	_after_cutscene_stage = ""
	_cutscene_return_to_stages = false
	if target == "__next_day__":
		GameState.advance_story_day()
		_start_game("courtyard")
	elif target != "":
		_start_game(target)
	elif is_instance_valid(game_world):
		_show_main_menu()
	elif ret_stages and is_instance_valid(stages_ui):
		if is_instance_valid(cutscene_ui):
			cutscene_ui.visible = false
		stages_ui.refresh()
		stages_ui.visible = true
	else:
		_show_main_menu()

func _start_game(stage_id: String = "courtyard") -> void:
	var safe_stage := stage_id if (stage_id != "" and GameState.is_stage_unlocked(stage_id)) else "courtyard"
	for field in ["main_menu", "stages_ui", "base_ui", "communal_ui", "cutscene_ui", "kiosk_ui", "shop_ui", "achievements_ui"]:
		var node: Node = get(field)
		if is_instance_valid(node):
			node.visible = false
	if is_instance_valid(game_world):
		game_world.queue_free()

	game_world = GameWorld.new()
	game_world.stage_id = safe_stage
	game_world.exit_to_menu.connect(_on_exit_game_world)
	add_child(game_world)

func _on_exit_game_world(action: Dictionary) -> void:
	var kind := String(action.get("action", ""))
	var outro_id := String(action.get("cutscene", ""))
	var next_id := String(action.get("stage_id", ""))
	if kind == "next_day":
		if outro_id != "":
			_show_menu_shell_only()
			_play_cutscene(outro_id, "__next_day__", false, false)
			return
		GameState.advance_story_day()
		_start_game("courtyard")
		return
	if kind == "next_stage":
		if outro_id != "":
			_show_menu_shell_only()
			_play_cutscene(outro_id, next_id, false, false)
			return
		if next_id != "":
			_start_game(next_id)
			return
	elif kind == "outro_only" and outro_id != "":
		_show_menu_shell_only()
		_play_cutscene(outro_id, "", false, false)
		return
	_show_main_menu()

func _show_menu_shell_only() -> void:
	if is_instance_valid(game_world):
		game_world.queue_free()
		game_world = null
	_ensure_overlay("main_menu", MainMenuUI)
	_return_to_menu()
