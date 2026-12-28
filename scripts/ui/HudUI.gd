class_name HudUI
extends Control

## Боевой HUD (адаптирован под вертикальный Android 9:16).
## Имена оружия и активные баффы читаются автоматически из GameData и PlayerBabka.

signal pause_pressed

var xp_bar_fill: ColorRect
var progress_bar_fill: ColorRect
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
	theme = SovietTheme.get_theme()
	_build_ui()

func _build_ui() -> void:
	var xp_bg := ColorRect.new()
	xp_bg.color = Color(0.08, 0.07, 0.10, 0.94)
	xp_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	xp_bg.offset_bottom = 14.0
	xp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(xp_bg)

	xp_bar_fill = ColorRect.new()
	xp_bar_fill.color = Color(0.28, 0.82, 0.98, 1.0)
	xp_bar_fill.size = Vector2(0.0, 14.0)
	xp_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	xp_bg.add_child(xp_bar_fill)

	var prog_bg := ColorRect.new()
	prog_bg.color = Color(0.08, 0.07, 0.10, 0.72)
	prog_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	prog_bg.offset_top = 14.0
	prog_bg.offset_bottom = 19.0
	prog_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(prog_bg)

	progress_bar_fill = ColorRect.new()
	progress_bar_fill.color = SovietTheme.COL_GOLD
	progress_bar_fill.size = Vector2(0.0, 5.0)
	progress_bar_fill.visible = false
	progress_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prog_bg.add_child(progress_bar_fill)

	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.offset_top = 20.0
	top_margin.offset_bottom = 114.0
	top_margin.add_theme_constant_override("margin_left", 12)
	top_margin.add_theme_constant_override("margin_right", 12)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_margin)

	var top_row := SovietTheme.make_hbox(8)
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_row)

	var left_box := SovietTheme.make_vbox(3)
	left_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(left_box)

	lbl_level = SovietTheme.make_label("БАБА ЗИНА • УР. 1", 17, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_LEFT)
	lbl_hp = SovietTheme.make_label("HP: 100 / 100", 16, Color(0.96, 0.38, 0.34, 1.0), true, HORIZONTAL_ALIGNMENT_LEFT)
	lbl_glasses = SovietTheme.make_label("Очковшки: 0", 13, Color(0.96, 0.84, 0.34, 1.0), true, HORIZONTAL_ALIGNMENT_LEFT)
	for l in [lbl_level, lbl_hp, lbl_glasses]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		left_box.add_child(l)

	var center_box := SovietTheme.make_vbox(-2)
	center_box.alignment = BoxContainer.ALIGNMENT_CENTER
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(center_box)

	lbl_timer = SovietTheme.make_label("00:00", 30, SovietTheme.COL_CREAM, true)
	lbl_threat = SovietTheme.make_label("ХТОНЬ x1.0", 13, SovietTheme.COL_MUTED, true)
	lbl_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_threat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_box.add_child(lbl_timer)
	center_box.add_child(lbl_threat)

	var right_box := SovietTheme.make_hbox(8)
	right_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_box.alignment = BoxContainer.ALIGNMENT_END
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(right_box)

	var stats_box := SovietTheme.make_vbox(2)
	stats_box.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.add_child(stats_box)

	lbl_kills = SovietTheme.make_label("Хтонь: 0", 16, SovietTheme.COL_CREAM, true, HORIZONTAL_ALIGNMENT_RIGHT)
	lbl_talony = SovietTheme.make_label("Талоны: 0", 16, SovietTheme.COL_GOLD, true, HORIZONTAL_ALIGNMENT_RIGHT)
	lbl_kills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_talony.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_box.add_child(lbl_kills)
	stats_box.add_child(lbl_talony)

	var btn_pause := SovietTheme.make_button("II", "secondary", func(): pause_pressed.emit(), 22)
	btn_pause.custom_minimum_size = Vector2(54, 54)
	right_box.add_child(btn_pause)

	lbl_buffs = _make_banner_slot(108.0, 136.0, 15, Color(1.0, 0.88, 0.42, 1.0), null)
	lbl_wave_banner = _make_banner_slot(138.0, 184.0, 19, SovietTheme.COL_CREAM, SovietTheme.make_box(Color(0.76, 0.14, 0.14, 0.90), SovietTheme.COL_GOLD, 2, 6, 6))
	lbl_ach_toast = _make_banner_slot(190.0, 236.0, 17, SovietTheme.COL_GOLD, SovietTheme.make_box(Color(0.14, 0.12, 0.16, 0.94), SovietTheme.COL_GOLD, 2, 8, 6))

	lbl_weapons = SovietTheme.make_label("", 14, Color(0.88, 0.85, 0.80, 0.88), true)
	lbl_weapons.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl_weapons.offset_top = -36.0
	lbl_weapons.offset_bottom = -8.0
	lbl_weapons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl_weapons)

func _make_banner_slot(top: float, bottom: float, fsize: int, col: Color, box: StyleBox) -> Label:
	var l := SovietTheme.make_label("", fsize, col, true)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = top
	l.offset_bottom = bottom
	if box != null:
		l.add_theme_stylebox_override("normal", box)
	l.visible = false
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func update_hud(player: PlayerBabka, level: int, xp: int, xp_needed: int, elapsed: float, kills: int, run_talony: int, threat_mult: float = 1.0, stage_progress: float = -1.0) -> void:
	var vp_w := get_viewport_rect().size.x
	xp_bar_fill.size.x = vp_w * clampf(float(xp) / maxf(1.0, float(xp_needed)), 0.0, 1.0)
	progress_bar_fill.visible = stage_progress >= 0.0
	if stage_progress >= 0.0:
		progress_bar_fill.size.x = vp_w * clampf(stage_progress, 0.0, 1.0)

	lbl_level.text = "БАБА ЗИНА • УР. %d" % level
	lbl_hp.text = "HP: %d / %d" % [ceili(player.hp), int(player.max_hp)]
	lbl_glasses.text = "Очковшки: %d (+%d%%)" % [player.glasses_found_run, player.glasses_found_run * 10]
	lbl_timer.text = GameState.format_time(elapsed)
	lbl_threat.text = "ТРАССА %d%% • x%.1f" % [int(round(stage_progress * 100.0)), threat_mult] if stage_progress >= 0.0 else "ХТОНЬ x%.1f" % threat_mult
	lbl_threat.add_theme_color_override("font_color", _threat_color(threat_mult))
	lbl_kills.text = "Хтонь: %d" % kills
	lbl_talony.text = "Талоны: %d" % run_talony

	var buffs := player.get_active_buff_summaries()
	lbl_buffs.visible = not buffs.is_empty()
	if not buffs.is_empty():
		lbl_buffs.text = "  •  ".join(PackedStringArray(buffs))

	var parts: Array[String] = []
	for wid in GameData.WEAPONS.keys():
		var lv := int(player.weapon_levels.get(wid, 0))
		if lv > 0:
			parts.append("%s %d" % [String(GameData.WEAPONS[wid]["short"]), lv])
	lbl_weapons.text = "  |  ".join(PackedStringArray(parts))

func _threat_color(m: float) -> Color:
	if m < 1.6: return SovietTheme.COL_MUTED
	if m < 2.4: return SovietTheme.COL_GOLD
	if m < 3.4: return Color(1.0, 0.50, 0.16, 1.0)
	return SovietTheme.COL_CRIMSON_HOVER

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
