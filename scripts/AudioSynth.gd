extends Node

## Процедурный мульти-трековый саундтрек (пост-панк, советский гимн, славянская сказка, синт-панк, думер)
## и звуковые эффекты (100% бесплатно и без авторских прав).
## Конфигурация треков лежит в scripts/data/MusicTracks.gd.

signal track_changed(track_id: String)

const SR := 22050
const SFX_POOL_SIZE := 8
const NOTE_SEMI := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

const SHORT_TITLES := {
	"auto": "АВТО",
	"doomer_postpunk": "ПАНЕЛЬНАЯ ТОСКА",
	"soviet_anthem": "ГИМН ПЯТИЛЕТКИ",
	"slavic_tale": "СКАЗКА У БОЛОТА",
	"sovietwave_drive": "НОЧНАЯ ТРАССА",
	"dark_doomer": "ПОДЪЕЗД В ТУМАНЕ"
}

var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index: int = 0
var sfx_cache: Dictionary = {}
var track_cache: Dictionary = {}
var _hz_cache: Dictionary = {}

var current_track_id: String = ""
var _context: String = "menu"
var _stage_id: String = "courtyard"

func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.volume_db = -8.5
	add_child(music_player)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		sfx_players.append(p)

	_build_all_sfx()
	GameState.changed.connect(_sync_music_state)
	_sync_music_state()

func set_context(context: String, stage_id: String = "") -> void:
	_context = context
	if stage_id != "":
		_stage_id = stage_id
	_sync_music_state()

func cycle_track() -> String:
	var order := MusicTracks.ORDER
	var cur := GameState.music_track
	var next_id := "auto"
	if cur == "auto":
		next_id = String(order[0])
	else:
		var idx := order.find(cur)
		if idx >= 0 and idx + 1 < order.size():
			next_id = String(order[idx + 1])
		else:
			next_id = "auto"
	GameState.set_music_track(next_id)
	return get_short_label()

func get_short_label() -> String:
	var key := GameState.music_track
	return String(SHORT_TITLES.get(key, key.to_upper()))

func get_track_label() -> String:
	if GameState.music_track == "auto":
		var auto_title := MusicTracks.get_title(current_track_id if current_track_id != "" else "doomer_postpunk")
		return "АВТО (%s)" % auto_title
	return MusicTracks.get_title(GameState.music_track)

func _resolve_track_id() -> String:
	if _context == "warning":
		return "boss_warning"
	var forced := GameState.music_track
	if forced != "auto" and MusicTracks.TRACKS.has(forced):
		return forced
	match _context:
		"boss":
			return String(StagesData.get_stage(_stage_id).get("boss_music", "soviet_anthem"))
		"cutscene", "stage_alt":
			return "slavic_tale"
		"stage":
			return String(StagesData.get_stage(_stage_id).get("music", "doomer_postpunk"))
		_:
			return "doomer_postpunk"

func _sync_music_state() -> void:
	if not GameState.music_enabled:
		if music_player.playing:
			music_player.stop()
		return
	var target := _resolve_track_id()
	if target != current_track_id or music_player.stream == null:
		_play_track_now(target)
	elif not music_player.playing:
		music_player.play()

func _play_track_now(track_id: String) -> void:
	if not track_cache.has(track_id):
		track_cache[track_id] = _build_track_wav(MusicTracks.get_track(track_id))
	current_track_id = track_id
	music_player.stream = track_cache[track_id]
	music_player.play()
	track_changed.emit(track_id)

func play_sfx(id: String, pitch_jitter: float = 0.06, volume_offset_db: float = 0.0) -> void:
	if not GameState.sfx_enabled or not sfx_cache.has(id):
		return
	var p := sfx_players[sfx_index]
	sfx_index = (sfx_index + 1) % SFX_POOL_SIZE
	p.stream = sfx_cache[id]
	p.volume_db = -6.0 + volume_offset_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()

func note_to_hz(note: String) -> float:
	if note == "" or note == "-":
		return 0.0
	if _hz_cache.has(note):
		return float(_hz_cache[note])
	var base := note.substr(0, 1).to_upper()
	if not NOTE_SEMI.has(base):
		return 0.0
	var semi := int(NOTE_SEMI[base])
	var oct_str := note.substr(1)
	if oct_str.begins_with("#"):
		semi += 1
		oct_str = oct_str.substr(1)
	elif oct_str.begins_with("b"):
		semi -= 1
		oct_str = oct_str.substr(1)
	var midi := (int(oct_str) + 1) * 12 + semi
	var hz := 440.0 * pow(2.0, float(midi - 69) / 12.0)
	_hz_cache[note] = hz
	return hz

func _build_track_wav(cfg: Dictionary) -> AudioStreamWAV:
	var bpm := float(cfg.get("bpm", 120.0))
	var beat := 60.0 / bpm
	var voices: Array = cfg.get("voices", [])
	var spb := maxi(1, int(cfg.get("steps_per_beat", 1)))
	var total_beats := _measure_voice_beats(voices[0], beat, beat / float(spb)) if not voices.is_empty() else 32.0
	if total_beats <= 0.0:
		total_beats = 32.0

	var count := int(round(total_beats * beat * float(SR)))
	var buf := PackedFloat32Array()
	buf.resize(count)

	for v in voices:
		_render_voice(buf, count, v, beat, beat / float(spb))

	if cfg.has("drums"):
		_render_drums(buf, count, beat, cfg["drums"])

	# Нормализация, мягкий аналоговый клиппер и микро-фейд на стыке цикла (без щелчков)
	var peak := 0.001
	for i in range(count):
		var s := buf[i]
		s = s / (1.0 + 0.30 * absf(s))
		buf[i] = s
		var a := absf(s)
		if a > peak:
			peak = a

	var gain := minf(0.95 / peak, 1.45)
	var fade_n := mini(260, count / 4)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var s := buf[i] * gain
		if i < fade_n:
			s *= float(i) / float(fade_n)
		elif i >= count - fade_n:
			s *= float(count - 1 - i) / float(fade_n)
		bytes.encode_s16(i * 2, int(clampf(s, -0.96, 0.96) * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SR
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	return stream

func _measure_voice_beats(v: Dictionary, beat: float, step_dur: float) -> float:
	var total := 0.0
	for entry in (v.get("notes", []) as Array):
		if entry is Array and (entry as Array).size() >= 2:
			total += float(entry[1]) * beat
		else:
			total += step_dur
	return total

func _render_voice(buf: PackedFloat32Array, total: int, v: Dictionary, beat: float, step_dur: float) -> void:
	var timbre := String(v.get("timbre", "postpunk_bass"))
	var amp := float(v.get("amp", 0.3))
	var gate := float(v.get("gate", 0.92))
	var notes: Array = v.get("notes", [])
	var cursor := 0.0

	for entry in notes:
		var freqs: Array[float] = []
		var dur := step_dur
		if entry is Array and (entry as Array).size() >= 2:
			var pitch = entry[0]
			if pitch is Array:
				for pn in (pitch as Array):
					var hz := note_to_hz(String(pn))
					if hz > 0.0:
						freqs.append(hz)
			else:
				var hz := note_to_hz(String(pitch))
				if hz > 0.0:
					freqs.append(hz)
			dur = float(entry[1]) * beat
		elif entry is Array:
			for pn in (entry as Array):
				var hz := note_to_hz(String(pn))
				if hz > 0.0:
					freqs.append(hz)
		else:
			var hz := note_to_hz(String(entry))
			if hz > 0.0:
				freqs.append(hz)

		if not freqs.is_empty():
			var start_i := int(round(cursor * float(SR)))
			var dur_s := dur * gate
			_render_note(buf, total, start_i, int(round(dur_s * float(SR))), freqs, timbre, amp / sqrt(float(freqs.size())))
		cursor += dur

func _render_note(buf: PackedFloat32Array, total: int, start_i: int, len_i: int, freqs: Array[float], timbre: String, amp: float) -> void:
	if start_i >= total or len_i <= 0:
		return
	var end_i := mini(total, start_i + len_i)
	var atk_n := maxf(1.0, float(SR) * _attack_sec(timbre, float(len_i) / float(SR)))
	var decay := _decay_rate(timbre)
	var inv_f := 1.0 / float(freqs.size())

	for i in range(start_i, end_i):
		var t := float(i - start_i) / float(SR)
		var env := exp(-t * decay) * minf(1.0, float(i - start_i) / atk_n)
		var sig := 0.0
		match timbre:
			"postpunk_bass":
				var f := freqs[0]
				var raw := sin(TAU * f * t) + 0.38 * sin(TAU * f * 2.0 * t) + 0.16 * sin(TAU * f * 3.0 * t)
				var bx := raw * 1.45
				sig = bx / (1.0 + absf(bx))
			"chorus_guitar":
				var f := freqs[0]
				var shimmer := exp(-t * 5.0)
				var ch := sin(TAU * (f * 1.0045) * t) + sin(TAU * (f * 0.9955) * t)
				sig = ch * 0.46 + sin(TAU * f * 2.0 * t) * (0.24 * shimmer) + sin(TAU * f * 3.0 * t) * (0.10 * shimmer)
			"doomer_lead":
				var f := freqs[0] * (1.0 + 0.0055 * sin(TAU * 5.2 * t))
				var warm := exp(-t * 3.2)
				sig = sin(TAU * f * t) * 0.62 + sin(TAU * f * 3.0 * t) * (0.18 * warm) + sin(TAU * f * 5.0 * t) * (0.07 * warm)
			"brass_chord":
				for f in freqs:
					var bright := exp(-t * 2.0)
					var det := sin(TAU * (f * 1.0035) * t) + sin(TAU * (f * 0.9965) * t)
					sig += det * 0.42 + sin(TAU * f * 2.0 * t) * (0.26 * bright) + sin(TAU * f * 3.0 * t) * (0.15 * bright) + sin(TAU * f * 4.0 * t) * (0.07 * bright)
				sig *= inv_f
			"brass_lead":
				var f := freqs[0] * (1.0 + 0.004 * sin(TAU * 5.0 * t))
				var br := 0.55 + 0.45 * exp(-t * 4.5)
				sig = sin(TAU * f * t) * 0.56 + sin(TAU * f * 2.0 * t) * (0.36 * br) + sin(TAU * f * 3.0 * t) * (0.22 * br) + sin(TAU * f * 4.0 * t) * (0.11 * br)
			"gusli":
				var f := freqs[0]
				var pl := exp(-t * 12.0)
				sig = sin(TAU * f * t) * 0.54 + sin(TAU * f * 2.0 * t) * (0.34 * pl) + sin(TAU * f * 3.0 * t) * (0.22 * pl) + sin(TAU * f * 4.0 * t) * (0.12 * pl)
			"flute":
				var f := freqs[0] * (1.0 + 0.007 * sin(TAU * 5.6 * t))
				sig = sin(TAU * f * t) * 0.80 + sin(TAU * f * 2.0 * t) * 0.14 + sin(TAU * f * 3.0 * t) * 0.04
			"drone":
				for f in freqs:
					sig += sin(TAU * f * t) * 0.65 + sin(TAU * f * 2.0 * t) * 0.25 + sin(TAU * f * 3.0 * t) * 0.10
				sig = (sig * inv_f) * (0.86 + 0.14 * sin(TAU * 1.8 * t))
			"synth_arp":
				var f := freqs[0]
				var bright := exp(-t * 10.0)
				var det := sin(TAU * (f * 1.003) * t) + sin(TAU * (f * 0.997) * t)
				sig = det * 0.42 + sin(TAU * f * 2.0 * t) * (0.30 * bright) + sin(TAU * f * 3.0 * t) * (0.18 * bright)
			"bell_lead":
				var f := freqs[0]
				var mod := 0.85 * exp(-t * 6.5) * sin(TAU * f * 2.0 * t)
				sig = sin(TAU * f * t + mod) * 0.78 + sin(TAU * f * 0.5 * t) * 0.22
		buf[i] += sig * env * amp

func _attack_sec(timbre: String, dur_s: float) -> float:
	match timbre:
		"brass_chord": return minf(0.075, dur_s * 0.24)
		"brass_lead": return minf(0.028, dur_s * 0.16)
		"flute": return minf(0.048, dur_s * 0.20)
		"drone": return minf(0.12, dur_s * 0.22)
		"bell_lead": return minf(0.015, dur_s * 0.12)
		_: return 0.006

func _decay_rate(timbre: String) -> float:
	match timbre:
		"gusli": return 8.5
		"synth_arp": return 9.0
		"postpunk_bass": return 5.2
		"chorus_guitar": return 5.8
		"bell_lead": return 2.6
		"doomer_lead": return 1.8
		"brass_lead": return 1.2
		"flute": return 1.1
		"brass_chord": return 0.85
		"drone": return 0.20
		_: return 4.0

func _render_drums(buf: PackedFloat32Array, total: int, beat: float, drums: Dictionary) -> void:
	var step_dur := beat * float(drums.get("step_beats", 0.5))
	var base_pat := String(drums.get("pattern", "KHSK"))
	var fill_pat := String(drums.get("fill_last_bar", base_pat))
	var steps_per_bar := maxi(1, int(round((4.0 * beat) / step_dur)))
	var total_steps := int(floor((float(total) / float(SR)) / step_dur))
	var t_pitch_toggle := false

	for st in range(total_steps):
		var pos_in_bar := st % steps_per_bar
		var pat := fill_pat if st >= total_steps - steps_per_bar else base_pat
		if pos_in_bar >= pat.length():
			continue
		var ch := pat.substr(pos_in_bar, 1)
		if ch == "." or ch == " ":
			continue
		var start_i := int(round(float(st) * step_dur * float(SR)))
		var kind := 0
		match ch:
			"K": kind = 1
			"S": kind = 2
			"R": kind = 3
			"H": kind = 4
			"O": kind = 5
			"T":
				kind = 6
				t_pitch_toggle = not t_pitch_toggle
			"B": kind = 7
			"J": kind = 8
			_: continue
		var t_f := (98.0 if t_pitch_toggle else 65.41) if kind == 6 else 0.0
		_mix_perc(buf, total, start_i, kind, t_f)

func _mix_perc(buf: PackedFloat32Array, total: int, start_i: int, kind: int, tf: float) -> void:
	var durs := [0.0, 0.15, 0.16, 0.10, 0.05, 0.14, 0.32, 0.22, 0.09]
	var amps := [0.0, 0.50, 0.36, 0.24, 0.10, 0.13, 0.48, 0.40, 0.15]
	var end_i := mini(total, start_i + int(round(durs[kind] * float(SR))))
	var rng := 24681357 + start_i
	for i in range(start_i, end_i):
		rng = (rng * 1103515245 + 12345) & 0x7fffffff
		var n := (float(rng) / 1073741824.0) - 1.0
		var dt := float(i - start_i) / float(SR)
		var s := 0.0
		match kind:
			1: s = sin(TAU * (50.0 + 110.0 * exp(-dt * 36.0)) * dt) * exp(-dt * 22.0)
			2: s = (n * 0.58 + sin(TAU * 188.0 * dt) * exp(-dt * 34.0) * 0.42) * exp(-dt * 20.0)
			3: s = (n * 0.65 + sin(TAU * 230.0 * dt) * 0.35) * exp(-dt * 32.0)
			4: s = n * exp(-dt * 68.0)
			5: s = n * exp(-dt * 18.0)
			6: s = (sin(TAU * tf * (1.0 + 0.16 * exp(-dt * 24.0)) * dt) * 0.85 + n * exp(-dt * 50.0) * 0.20) * exp(-dt * 7.5)
			7: s = (sin(TAU * (74.0 + 55.0 * exp(-dt * 28.0)) * dt) * 0.82 + n * 0.18) * exp(-dt * 12.0)
			8: s = (n * 0.50 + sin(TAU * 4320.0 * dt) * 0.35 + sin(TAU * 6180.0 * dt) * 0.25) * exp(-dt * 34.0)
		buf[i] += s * amps[kind]

func _make_tone_wav(dur: float, f_start: float, f_end: float, decay: float, wave_type: String, amp: float = 0.6) -> AudioStreamWAV:
	var count := int(dur * SR)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	var noise_seed := 98765
	for i in range(count):
		var t := float(i) / float(SR)
		var freq := lerpf(f_start, f_end, t / maxf(0.0001, dur))
		phase += TAU * freq / float(SR)
		var env := exp(-t * decay) * minf(1.0, t * 250.0)
		var val := 0.0
		match wave_type:
			"sine": val = sin(phase)
			"square": val = 0.65 if sin(phase) >= 0.0 else -0.65
			"tri": val = (2.0 / PI) * asin(sin(phase))
			"noise":
				noise_seed = (noise_seed * 1103515245 + 12345) & 0x7fffffff
				val = ((float(noise_seed) / 1073741824.0) - 1.0) * 0.65 + sin(phase) * 0.35
		bytes.encode_s16(i * 2, int(clampf(val * env * amp, -0.95, 0.95) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SR
	stream.stereo = false
	stream.data = bytes
	return stream

func _make_chord_wav(dur: float, freqs: Array[float], decay: float, amp: float = 0.5) -> AudioStreamWAV:
	var count := int(dur * SR)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(SR)
		var env := exp(-t * decay) * minf(1.0, t * 140.0)
		var val := 0.0
		for f in freqs:
			val += sin(TAU * f * t) * 0.65 + sin(TAU * f * 2.0 * t) * 0.20
		val /= maxf(1.0, float(freqs.size()))
		bytes.encode_s16(i * 2, int(clampf(val * env * amp, -0.95, 0.95) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SR
	stream.stereo = false
	stream.data = bytes
	return stream

func _build_all_sfx() -> void:
	sfx_cache["xp"] = _make_tone_wav(0.11, 520.0, 880.0, 26.0, "tri", 0.32)
	sfx_cache["talon"] = _make_chord_wav(0.18, [1046.5, 1568.0], 18.0, 0.42)
	sfx_cache["hit"] = _make_tone_wav(0.09, 220.0, 68.0, 32.0, "noise", 0.48)
	sfx_cache["wave"] = _make_chord_wav(0.36, [110.0, 164.8, 220.0], 7.5, 0.46)
	sfx_cache["zap"] = _make_tone_wav(0.14, 920.0, 260.0, 20.0, "square", 0.28)
	sfx_cache["hurt"] = _make_tone_wav(0.22, 160.0, 58.0, 14.0, "square", 0.46)
	sfx_cache["levelup"] = _make_chord_wav(0.55, [261.63, 329.63, 392.0, 523.25], 5.2, 0.56)
	sfx_cache["revive"] = _make_chord_wav(0.65, [220.0, 329.63, 440.0, 659.25], 4.0, 0.65)
	sfx_cache["gameover"] = _make_chord_wav(0.85, [196.0, 155.56, 130.81], 3.0, 0.58)
	sfx_cache["click"] = _make_tone_wav(0.06, 640.0, 420.0, 45.0, "tri", 0.30)
