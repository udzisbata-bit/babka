extends Node

## Процедурный lo-fi пост-панк саундтрек и звуковые эффекты (100% бесплатно и без авторских прав).

const SR := 22050
const SFX_POOL_SIZE := 8

var music_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index: int = 0
var sfx_cache: Dictionary = {}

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
	_build_postpunk_loop()
	GameState.changed.connect(_sync_music_state)
	_sync_music_state()

func _sync_music_state() -> void:
	if GameState.music_enabled:
		if not music_player.playing:
			music_player.play()
	else:
		if music_player.playing:
			music_player.stop()

func play_sfx(id: String, pitch_jitter: float = 0.06, volume_offset_db: float = 0.0) -> void:
	if not GameState.sfx_enabled:
		return
	if not sfx_cache.has(id):
		return
	var p := sfx_players[sfx_index]
	sfx_index = (sfx_index + 1) % SFX_POOL_SIZE
	p.stream = sfx_cache[id]
	p.volume_db = -6.0 + volume_offset_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()

func _build_postpunk_loop() -> void:
	# 16 долей при 126 BPM — классический мрачный советский пост-панк в ля-миноре (Am - F - C/G - Em)
	var bpm := 126.0
	var beat := 60.0 / bpm
	var total_beats := 16.0
	var dur := total_beats * beat
	var count := int(round(dur * SR))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)

	# Басовая линия (8-е ноты, 32 шага)
	var bass_notes: Array[float] = [
		55.0, 55.0, 55.0, 55.0, 55.0, 55.0, 65.41, 55.0, # Am
		43.65, 43.65, 43.65, 43.65, 43.65, 43.65, 49.0, 43.65, # F
		65.41, 65.41, 65.41, 65.41, 49.0, 49.0, 49.0, 49.0, # C -> G
		41.20, 41.20, 41.20, 41.20, 49.0, 49.0, 55.0, 49.0  # Em -> G
	]

	# Холодное гитарное арпеджио с лёгким хорусом (8-е ноты)
	var arp_notes: Array[float] = [
		220.0, 261.63, 329.63, 261.63, 220.0, 329.63, 392.0, 329.63,
		174.61, 220.0, 261.63, 220.0, 174.61, 261.63, 329.63, 261.63,
		261.63, 329.63, 392.0, 329.63, 196.0, 246.94, 293.66, 246.94,
		164.81, 196.0, 246.94, 329.63, 246.94, 196.0, 220.0, 196.0
	]

	var step_dur := beat * 0.5
	var noise_seed := 1234567
	for i in range(count):
		var t := float(i) / float(SR)
		var beat_f := t / beat
		var beat_idx := int(beat_f)
		var beat_pos := fmod(t, beat)
		var step_idx := int(t / step_dur) % 32
		var step_pos := fmod(t, step_dur)

		# 1. Плотный пост-панк бас (пилообразно-синусный с лёгким перегрузом)
		var bf := bass_notes[step_idx]
		var b_env := exp(-step_pos * 6.5) * minf(1.0, step_pos * 160.0)
		var bass_raw := sin(TAU * bf * t) + 0.35 * sin(TAU * bf * 2.0 * t) + 0.15 * sin(TAU * bf * 3.0 * t)
		var bx := bass_raw * 1.4
		var bass := (bx / (1.0 + absf(bx))) * b_env * 0.46

		# 2. Бочка (на каждую долю — four-on-the-floor)
		var kick_env := exp(-beat_pos * 24.0)
		var kick_freq := 52.0 + 105.0 * exp(-beat_pos * 36.0)
		var kick := sin(TAU * kick_freq * beat_pos) * kick_env * 0.50

		# 3. Малый барабан (на 2-ю и 4-ю доли) + хай-хэт (на слабые 8-е)
		noise_seed = (noise_seed * 1103515245 + 12345) & 0x7fffffff
		var white := (float(noise_seed) / 1073741824.0) - 1.0
		var drum := 0.0
		if beat_idx % 2 == 1 and beat_pos < 0.16:
			var snare_env := exp(-beat_pos * 22.0)
			var snare_body := sin(TAU * 185.0 * beat_pos) * exp(-beat_pos * 32.0)
			drum += (white * 0.55 + snare_body * 0.45) * snare_env * 0.36
		elif step_pos < 0.045:
			var hat_env := exp(-step_pos * 65.0)
			drum += white * hat_env * 0.10

		# 4. Холодная гитара с хорусом
		var af := arp_notes[step_idx]
		var a_env := exp(-step_pos * 7.5) * minf(1.0, step_pos * 120.0)
		var chorus := sin(TAU * (af * 1.004) * t) + sin(TAU * (af * 0.996) * t)
		var guitar := (chorus * 0.45 + sin(TAU * af * 2.0 * t) * 0.18) * a_env * 0.16

		var sample := clampf(bass + kick + drum + guitar, -0.95, 0.95)
		bytes.encode_s16(i * 2, int(sample * 32767.0))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SR
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	music_player.stream = stream

func _make_tone_wav(dur: float, f_start: float, f_end: float, decay: float, wave_type: String, amp: float = 0.6) -> AudioStreamWAV:
	var count := int(dur * SR)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	var noise_seed := 98765
	for i in range(count):
		var t := float(i) / float(SR)
		var frac := t / maxf(0.0001, dur)
		var freq := lerpf(f_start, f_end, frac)
		phase += TAU * freq / float(SR)
		var env := exp(-t * decay) * minf(1.0, t * 250.0)
		var val := 0.0
		match wave_type:
			"sine":
				val = sin(phase)
			"square":
				val = 0.65 if sin(phase) >= 0.0 else -0.65
			"tri":
				val = (2.0 / PI) * asin(sin(phase))
			"noise":
				noise_seed = (noise_seed * 1103515245 + 12345) & 0x7fffffff
				var n := (float(noise_seed) / 1073741824.0) - 1.0
				val = n * 0.65 + sin(phase) * 0.35
		var s := clampf(val * env * amp, -0.95, 0.95)
		bytes.encode_s16(i * 2, int(s * 32767.0))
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
		var s := clampf(val * env * amp, -0.95, 0.95)
		bytes.encode_s16(i * 2, int(s * 32767.0))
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
