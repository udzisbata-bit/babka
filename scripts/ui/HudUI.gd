class_name HudUI
extends Control

## Боевой интерфейс поверх экрана (адаптирован под вертикальный Android 9:16).

signal pause_pressed

var xp_bar_fill: ColorRect
var xp_bar_bg: ColorRect
var lbl_level: Label
var lbl_timer: Label
var lbl_threat: Label
var lbl_kills: Label
var lbl_talony: Label
var lbl_glasses: Label
var lbl_hp: Label
var lbl_buffs: Label
var lbl_wave_banner: Label
var lbl_ach_toast: Label
var lbl_weapons: Label
var banner_timer: float = 0.0
var ach_timer: float = 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = SovietTheme.create_theme()
	_build_ui()

func _build_ui() -> void:
	xp_bar_bg = ColorRect.new()
	xp_bar_bg.color = Color(0.08, 0.07, 0.10, 0.94)
	xp_bar_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	xp_bar_bg.offset_bottom = 14.0
	xp_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(xp_bar_bg)

	xp_bar_fill = ColorRect.new()
	xp_bar_fill.color = Color(0.28, 0.82, 0.98, 1.0)
	xp_bar_fill.position = Vector2(0.0, 0.0)
	xp_bar_fill.size = Vector2(0.0, 14.0)
	xp_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_bar_bg.add_child(xp_bar_fill)

	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.offset_top = 18.0
	top_margin.offset_bottom = 114.0
	top_margin.add_theme_constant_override("margin_left", 12)
	top_margin.add_theme_constant_override("margin_right", 12)
	top_margin.add_theme_constant_override("margin_top", 4)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_margin)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_row)

	var left_box := VBoxContainer.new()
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.add_theme_constant_override("separation", 3)
	left_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(left_box)

	lbl_level = Label.new()
	lbl_level.text = "БАБА ЗИНА • УР. 1"
	lbl_level.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_level.add_theme_font_size_override("font_size", 17)
	lbl_level.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	lbl_level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_box.add_child(lbl_level)

	lbl_hp = Label.new()
	lbl_hp.text = "HP: 100 / 100"
	lbl_hp.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_hp.add_theme_font_size_override("font_size", 16)
	lbl_hp.add_theme_color_override("font_color", Color(0.96, 0.38, 0.34, 1.0))
	lbl_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_box.add_child(lbl_hp)

	lbl_glasses = Label.new()
	lbl_glasses.text = "Очковшки: 0"
	lbl_glasses.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_glasses.add_theme_font_size_override("font_size", 13)
	lbl_glasses.add_theme_color_override("font_color", Color(0.96, 0.84, 0.34, 1.0))
	lbl_glasses.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_box.add_child(lbl_glasses)

	var center_timer_box := VBoxContainer.new()
	center_timer_box.alignment = BoxContainer.ALIGNMENT_CENTER
	center_timer_box.add_theme_constant_override("separation", -2)
	center_timer_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(center_timer_box)

	lbl_timer = Label.new()
	lbl_timer.text = "00:00"
	lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_timer.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_timer.add_theme_font_size_override("font_size", 30)
	lbl_timer.add_theme_color_override("font_color", SovietTheme.COL_CREAM)
	lbl_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_timer_box.add_child(lbl_timer)

	lbl_threat = Label.new()
	lbl_threat.text = "ХТОНЬ x1.0"
	lbl_threat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_threat.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_threat.add_theme_font_size_override("font_size", 13)
	lbl_threat.add_theme_color_override("font_color", SovietTheme.COL_MUTED)
	lbl_threat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_timer_box.add_child(lbl_threat)

	var right_box := HBoxContainer.new()
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.alignment = BoxContainer.ALIGNMENT_END
	right_box.add_theme_constant_override("separation", 8)
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(right_box)

	var stats_box := VBoxContainer.new()
	stats_box.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.add_child(stats_box)

	lbl_kills = Label.new()
	lbl_kills.text = "Хтонь: 0"
	lbl_kills.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_kills.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_kills.add_theme_font_size_override("font_size", 16)
	lbl_kills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_box.add_child(lbl_kills)

	lbl_talony = Label.new()
	lbl_talony.text = "Талоны: 0"
	lbl_talony.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_talony.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_talony.add_theme_font_size_override("font_size", 16)
	lbl_talony.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	lbl_talony.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_box.add_child(lbl_talony)

	var btn_pause := Button.new()
	btn_pause.text = "II"
	btn_pause.custom_minimum_size = Vector2(54, 54)
	btn_pause.add_theme_font_override("font", SovietTheme.get_font_bold())
	btn_pause.add_theme_font_size_override("font_size", 22)
	btn_pause.pressed.connect(func():
		AudioSynth.play_sfx("click", 0.02, 0.0)
		pause_pressed.emit()
	)
	right_box.add_child(btn_pause)

	# Полоска активных временных баффов
	lbl_buffs = Label.new()
	lbl_buffs.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lbl_buffs.offset_top = 108.0
	lbl_buffs.offset_bottom = 136.0
	lbl_buffs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_buffs.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_buffs.add_theme_font_size_override("font_size", 15)
	lbl_buffs.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))
	lbl_buffs.visible = false
	lbl_buffs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl_buffs)

	# Всплывающий баннер новой волны
	lbl_wave_banner = Label.new()
	lbl_wave_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lbl_wave_banner.offset_top = 138.0
	lbl_wave_banner.offset_bottom = 184.0
	lbl_wave_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_wave_banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_wave_banner.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_wave_banner.add_theme_font_size_override("font_size", 19)
	lbl_wave_banner.add_theme_color_override("font_color", SovietTheme.COL_CREAM)
	lbl_wave_banner.add_theme_stylebox_override("normal", SovietTheme.make_box(Color(0.76, 0.14, 0.14, 0.90), SovietTheme.COL_GOLD, 2, 6, 6))
	lbl_wave_banner.visible = false
	lbl_wave_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl_wave_banner)

	# Всплывающее уведомление об ачивке
	lbl_ach_toast = Label.new()
	lbl_ach_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	lbl_ach_toast.offset_top = 190.0
	lbl_ach_toast.offset_bottom = 236.0
	lbl_ach_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_ach_toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_ach_toast.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_ach_toast.add_theme_font_size_override("font_size", 17)
	lbl_ach_toast.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	lbl_ach_toast.add_theme_stylebox_override("normal", SovietTheme.make_box(Color(0.14, 0.12, 0.16, 0.94), SovietTheme.COL_GOLD, 2, 8, 6))
	lbl_ach_toast.visible = false
	lbl_ach_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl_ach_toast)

	lbl_weapons = Label.new()
	lbl_weapons.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl_weapons.offset_top = -36.0
	lbl_weapons.offset_bottom = -8.0
	lbl_weapons.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_weapons.add_theme_font_override("font", SovietTheme.get_font_bold())
	lbl_weapons.add_theme_font_size_override("font_size", 14)
	lbl_weapons.add_theme_color_override("font_color", Color(0.88, 0.85, 0.80, 0.88))
	lbl_weapons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl_weapons)

func update_hud(player: PlayerBabka, level: int, xp: int, xp_needed: int, elapsed: float, kills: int, run_talony: int, threat_mult: float = 1.0) -> void:
	var vp_w: float = get_viewport_rect().size.x
	var frac := clampf(float(xp) / maxf(1.0, float(xp_needed)), 0.0, 1.0)
	xp_bar_fill.size.x = vp_w * frac

	lbl_level.text = "БАБА ЗИНА • УР. %d" % level
	lbl_hp.text = "HP: %d / %d" % [ceili(player.hp), int(player.max_hp)]
	lbl_glasses.text = "Очковшки: %d (+%d%%)" % [player.glasses_found_run, player.glasses_found_run * 10]
	lbl_timer.text = GameState.format_time(elapsed)
	lbl_threat.text = "ХТОНЬ x%.1f" % threat_mult
	if threat_mult < 1.6:
		lbl_threat.add_theme_color_override("font_color", SovietTheme.COL_MUTED)
	elif threat_mult < 2.4:
		lbl_threat.add_theme_color_override("font_color", SovietTheme.COL_GOLD)
	elif threat_mult < 3.4:
		lbl_threat.add_theme_color_override("font_color", Color(1.0, 0.50, 0.16, 1.0))
	else:
		lbl_threat.add_theme_color_override("font_color", SovietTheme.COL_CRIMSON_HOVER)
	lbl_kills.text = "Хтонь: %d" % kills
	lbl_talony.text = "Талоны: %d" % run_talony

	var buff_parts: Array[String] = []
	if player.power_buff_timer > 0.0:
		buff_parts.append("УРОН x1.4 (%dс)" % ceili(player.power_buff_timer))
	if player.speed_buff_timer > 0.0:
		buff_parts.append("ТУРБО+МАГНИТ (%dс)" % ceili(player.speed_buff_timer))
	if player.shield_buff_timer > 0.0:
		buff_parts.append("ЩИТ (%dс)" % ceili(player.shield_buff_timer))
	if buff_parts.size() > 0:
		lbl_buffs.text = "  •  ".join(PackedStringArray(buff_parts))
		lbl_buffs.visible = true
	else:
		lbl_buffs.visible = false

	var parts: Array[String] = []
	var names := {
		"skalka": "Скалка",
		"avoska": "Авоська",
		"magnitofon": "Весна",
		"zagovor": "Заговор"
	}
	for k in names.keys():
		var lv: int = int(player.weapon_levels.get(k, 0))
		if lv > 0:
			parts.append("%s %d" % [String(names[k]), lv])
	lbl_weapons.text = "  |  ".join(PackedStringArray(parts))

func show_wave_banner(text: String) -> void:
	lbl_wave_banner.text = text
	lbl_wave_banner.visible = true
	banner_timer = 3.2

func show_achievement_toast(title: String, reward: int) -> void:
	lbl_ach_toast.text = "★ ОЧКОВШКА: %s (+%d тал.) ★" % [title, reward]
	lbl_ach_toast.visible = true
	ach_timer = 4.0

func _process(delta: float) -> void:
	if banner_timer > 0.0:
		banner_timer -= delta
		if banner_timer <= 0.0:
			lbl_wave_banner.visible = false
	if ach_timer > 0.0:
		ach_timer -= delta
		if ach_timer <= 0.0:
			lbl_ach_toast.visible = false
