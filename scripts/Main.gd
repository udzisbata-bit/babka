extends Node

## Корневой контроллер экранов игры «Последняя пятилетка».

var ui_layer: CanvasLayer
var main_menu: MainMenuUI
var kiosk_ui: KioskShopUI
var shop_ui: ShopStubUI
var achievements_ui: AchievementsUI
var game_world: GameWorld

func _ready() -> void:
	ThemeDB.fallback_font = SovietTheme.get_font()
	if OS.has_feature("android") or OS.has_feature("ios"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_PORTRAIT)

	ui_layer = CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)

	_show_main_menu()

func _show_main_menu() -> void:
	if is_instance_valid(game_world):
		game_world.queue_free()
		game_world = null

	if not is_instance_valid(main_menu):
		main_menu = MainMenuUI.new()
		main_menu.play_pressed.connect(_start_game)
		main_menu.kiosk_pressed.connect(_open_kiosk)
		main_menu.shop_pressed.connect(_open_shop)
		main_menu.achievements_pressed.connect(_open_achievements)
		ui_layer.add_child(main_menu)
	else:
		main_menu.visible = true
		main_menu.refresh_stats()

func _open_kiosk() -> void:
	if not is_instance_valid(kiosk_ui):
		kiosk_ui = KioskShopUI.new()
		kiosk_ui.closed.connect(_close_kiosk)
		kiosk_ui.play_from_shop.connect(_start_game)
		ui_layer.add_child(kiosk_ui)
	else:
		kiosk_ui.visible = true
		kiosk_ui.refresh()

func _close_kiosk() -> void:
	if is_instance_valid(kiosk_ui):
		kiosk_ui.visible = false
	if is_instance_valid(main_menu):
		main_menu.refresh_stats()

func _open_shop() -> void:
	if not is_instance_valid(shop_ui):
		shop_ui = ShopStubUI.new()
		shop_ui.closed.connect(_close_shop)
		ui_layer.add_child(shop_ui)
	else:
		shop_ui.visible = true
		shop_ui.refresh()

func _close_shop() -> void:
	if is_instance_valid(shop_ui):
		shop_ui.visible = false
	if is_instance_valid(main_menu):
		main_menu.refresh_stats()

func _open_achievements() -> void:
	if not is_instance_valid(achievements_ui):
		achievements_ui = AchievementsUI.new()
		achievements_ui.closed.connect(_close_achievements)
		ui_layer.add_child(achievements_ui)
	else:
		achievements_ui.visible = true
		achievements_ui.refresh()

func _close_achievements() -> void:
	if is_instance_valid(achievements_ui):
		achievements_ui.visible = false
	if is_instance_valid(main_menu):
		main_menu.refresh_stats()

func _start_game() -> void:
	if is_instance_valid(kiosk_ui):
		kiosk_ui.queue_free()
		kiosk_ui = null
	if is_instance_valid(shop_ui):
		shop_ui.queue_free()
		shop_ui = null
	if is_instance_valid(achievements_ui):
		achievements_ui.queue_free()
		achievements_ui = null
	if is_instance_valid(main_menu):
		main_menu.queue_free()
		main_menu = null

	game_world = GameWorld.new()
	game_world.exit_to_menu.connect(_show_main_menu)
	add_child(game_world)
