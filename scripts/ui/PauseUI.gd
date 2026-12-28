class_name PauseUI
extends Control

## Оверлей паузы с переключением музыки и звуков.

signal resume_pressed
signal quit_pressed

var btn_music: Button
var btn_sfx: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = SovietTheme.create_theme()
	_build_ui()

func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.04, 0.07, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 0)
	panel.add_theme_stylebox_override("panel", SovietTheme.make_box(Color(0.13, 0.11, 0.15, 0.97), SovietTheme.COL_CRIMSON, 3, 12, 20))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "ПЕРЕКУР (ПАУЗА)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", SovietTheme.get_font_bold())
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	vb.add_child(title)

	var btn_resume := Button.new()
	btn_resume.text = "ПРОДОЛЖИТЬ БОЙ"
	SovietTheme.style_primary_button(btn_resume, 22)
	btn_resume.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		resume_pressed.emit()
	)
	vb.add_child(btn_resume)

	btn_music = Button.new()
	SovietTheme.style_secondary_button(btn_music, 19)
	btn_music.pressed.connect(func():
		GameState.set_music_enabled(not GameState.music_enabled)
		AudioSynth.play_sfx("click", 0.02, 0.0)
		refresh_labels()
	)
	vb.add_child(btn_music)

	btn_sfx = Button.new()
	SovietTheme.style_secondary_button(btn_sfx, 19)
	btn_sfx.pressed.connect(func():
		GameState.set_sfx_enabled(not GameState.sfx_enabled)
		AudioSynth.play_sfx("click", 0.02, 0.0)
		refresh_labels()
	)
	vb.add_child(btn_sfx)

	var btn_quit := Button.new()
	btn_quit.text = "ЗАВЕРШИТЬ ЗАБЕГ"
	SovietTheme.style_secondary_button(btn_quit, 19)
	btn_quit.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		quit_pressed.emit()
	)
	vb.add_child(btn_quit)

func refresh_labels() -> void:
	btn_music.text = "ПОСТ-ПАНК МУЗЫКА: %s" % ("ВКЛ" if GameState.music_enabled else "ВЫКЛ")
	btn_sfx.text = "ЗВУКИ БОЯ: %s" % ("ВКЛ" if GameState.sfx_enabled else "ВЫКЛ")
