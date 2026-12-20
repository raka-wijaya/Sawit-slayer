extends Node
## Autoload Singleton: AudioManager
## Menghasilkan efek suara retro 8-bit/16-bit secara prosedural (tanpa aset eksternal)
## dan mengelola volume SFX serta opsi tampilan kontrol sentuh.

const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 10

var sfx_volume_db: float = -4.0
var sfx_muted: bool = false
var touch_controls_mode: int = 0 # 0 = Otomatis (Mobile + Klik di PC), 1 = Selalu Tampil, 2 = Sembunyikan

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_players.append(p)
	_build_all_sfx()


func _build_all_sfx() -> void:
	_streams["ui_click"] = _make_tone(660.0, 520.0, 0.055, "square", 0.35)
	_streams["slash"] = _make_noise_sweep(540.0, 180.0, 0.11, 0.45)
	_streams["laser"] = _make_tone(920.0, 320.0, 0.16, "saw", 0.42)
	_streams["hit"] = _make_tone(220.0, 95.0, 0.09, "square", 0.5)
	_streams["dash"] = _make_noise_sweep(340.0, 720.0, 0.13, 0.35)
	_streams["spray"] = _make_noise_sweep(780.0, 420.0, 0.24, 0.4)
	_streams["player_hurt"] = _make_tone(180.0, 75.0, 0.18, "saw", 0.55)
	_streams["enemy_die"] = _make_tone(320.0, 110.0, 0.16, "square", 0.45)
	_streams["chest_open"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.07, "square", 0.42)
	_streams["checkpoint"] = _make_arpeggio([440.0, 554.37, 659.25], 0.08, "triangle", 0.45)
	_streams["sawit_clean"] = _make_arpeggio([523.25, 659.25, 783.99, 987.77, 1046.5], 0.065, "triangle", 0.48)
	_streams["level_up"] = _make_arpeggio([440.0, 554.37, 659.25, 880.0], 0.09, "square", 0.48)
	_streams["item_use"] = _make_arpeggio([392.0, 523.25, 659.25], 0.06, "triangle", 0.4)
	_streams["boss_appear"] = _make_arpeggio([146.83, 138.59, 130.81, 110.0], 0.13, "saw", 0.5)
	_streams["boss_phase2"] = _make_arpeggio([220.0, 277.18, 329.63, 440.0], 0.08, "saw", 0.5)
	_streams["boss_defeat"] = _make_arpeggio([392.0, 523.25, 659.25, 783.99, 1046.5], 0.11, "square", 0.55)
	_streams["harvest_pickup"] = _make_arpeggio([659.25, 880.0], 0.06, "triangle", 0.45)
	_streams["harvest_setor"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.065, "square", 0.5)
	_streams["mission_complete"] = _make_arpeggio([493.88, 587.33, 739.99, 987.77], 0.085, "triangle", 0.45)
	_streams["error"] = _make_tone(160.0, 130.0, 0.12, "square", 0.35)


func play_sfx(sfx_name: String, pitch_jitter: float = 0.04) -> void:
	if sfx_muted:
		return
	var stream: AudioStreamWAV = _streams.get(sfx_name, null)
	if stream == null:
		return
	var player := _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	player.stream = stream
	player.volume_db = sfx_volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func set_volume_percent(pct: float) -> void:
	var clamped := clampf(pct, 0.0, 100.0)
	if clamped <= 0.5:
		sfx_muted = true
	else:
		sfx_muted = false
		sfx_volume_db = linear_to_db(clamped / 100.0)


func get_volume_percent() -> float:
	if sfx_muted:
		return 0.0
	return clampf(db_to_linear(sfx_volume_db) * 100.0, 0.0, 100.0)


func _make_tone(freq_start: float, freq_end: float, duration: float, wave: String, amp: float) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * duration))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := (1.0 - t) * minf(1.0, float(i) / 40.0)
		var sample := _sample_wave(phase, wave) * amp * env
		var val := clampi(int(sample * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, val)
	return _to_wav(data)


func _make_noise_sweep(freq_start: float, freq_end: float, duration: float, amp: float) -> AudioStreamWAV:
	var count := maxi(1, int(SAMPLE_RATE * duration))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq_start * 13.0 + freq_end)
	for i in range(count):
		var t := float(i) / float(count)
		var freq := lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := (1.0 - t)
		var tone := sin(phase) * 0.45
		var noise := rng.randf_range(-1.0, 1.0) * 0.55
		var sample := (tone + noise) * amp * env
		var val := clampi(int(sample * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, val)
	return _to_wav(data)


func _make_arpeggio(freqs: Array, note_dur: float, wave: String, amp: float) -> AudioStreamWAV:
	var samples_per_note := maxi(1, int(SAMPLE_RATE * note_dur))
	var total := samples_per_note * freqs.size()
	var data := PackedByteArray()
	data.resize(total * 2)
	var phase := 0.0
	for n_idx in range(freqs.size()):
		var freq: float = freqs[n_idx]
		for i in range(samples_per_note):
			var t := float(i) / float(samples_per_note)
			phase += TAU * freq / float(SAMPLE_RATE)
			var env := (1.0 - t * 0.75) * minf(1.0, float(i) / 30.0)
			var sample := _sample_wave(phase, wave) * amp * env
			var idx := (n_idx * samples_per_note + i) * 2
			data.encode_s16(idx, clampi(int(sample * 32767.0), -32768, 32767))
	return _to_wav(data)


func _sample_wave(phase: float, wave: String) -> float:
	var p := fposmod(phase, TAU) / TAU
	match wave:
		"square":
			return 1.0 if p < 0.5 else -1.0
		"saw":
			return 2.0 * p - 1.0
		"triangle":
			return 4.0 * absf(p - 0.5) - 1.0
		_:
			return sin(phase)


func _to_wav(pcm_data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm_data
	return wav
