class_name PauseUI
extends Control

## Оверлей паузы с переключением музыки и звуков.

signal resume_pressed
signal quit_pressed

var btn_music: Button
var btn_track: Button
var btn_sfx: Button

func _ready() -> void:
	var vb := SovietTheme.setup_modal(self, "ПЕРЕКУР (ПАУЗА)", 420, SovietTheme.COL_CRIMSON, 0.78, SovietTheme.COL_GOLD, 26, 14)
	vb.add_child(SovietTheme.make_button("ПРОДОЛЖИТЬ БОЙ", "primary", func(): resume_pressed.emit(), 22))

	btn_music = SovietTheme.make_button("", "secondary", func():
		GameState.set_music_enabled(not GameState.music_enabled)
		refresh_labels()
	, 19)
	vb.add_child(btn_music)

	btn_track = SovietTheme.make_button("", "secondary", func():
		AudioSynth.cycle_track()
		refresh_labels()
	, 15)
	vb.add_child(btn_track)

	btn_sfx = SovietTheme.make_button("", "secondary", func():
		GameState.set_sfx_enabled(not GameState.sfx_enabled)
		refresh_labels()
	, 19)
	vb.add_child(btn_sfx)

	vb.add_child(SovietTheme.make_button("ЗАВЕРШИТЬ ЗАБЕГ", "secondary", func(): quit_pressed.emit(), 19))

func refresh_labels() -> void:
	btn_music.text = "МУЗЫКА: %s" % ("ВКЛ" if GameState.music_enabled else "ВЫКЛ")
	btn_track.text = "♪ ТРЕК: %s" % AudioSynth.get_track_label().to_upper()
	btn_sfx.text = "ЗВУКИ БОЯ: %s" % ("ВКЛ" if GameState.sfx_enabled else "ВЫКЛ")
