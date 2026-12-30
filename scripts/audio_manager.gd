extends Node
## Lightweight procedural SFX synthesizer using pre-baked 16-bit mono 22050 Hz AudioStreamWAV buffers.
## Avoids AudioStreamGenerator runtime streaming overhead on integrated laptops.

signal mute_changed(muted: bool)

const MIX_RATE: int = 22050
const POOL_SIZE: int = 4

var is_muted: bool = false

var _clips: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx: int = 0


func _ready() -> void:
	_build_player_pool()
	_synthesize_all_clips()
	_apply_mute_state()


func play_sfx(sound_name: String) -> void:
	if is_muted or not _clips.has(sound_name):
		return
	var stream := _clips[sound_name] as AudioStreamWAV
	if stream == null or _players.is_empty():
		return

	var player: AudioStreamPlayer = _pick_player()
	player.stream = stream
	player.play()


func set_muted(muted: bool) -> void:
	is_muted = muted
	_apply_mute_state()
	mute_changed.emit(is_muted)


func toggle_mute() -> void:
	set_muted(not is_muted)


func get_clip_names() -> Array:
	return _clips.keys()


func _apply_mute_state() -> void:
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, is_muted)


func _build_player_pool() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPlayer_%d" % i
		p.volume_db = -3.0
		p.bus = "Master"
		add_child(p)
		_players.append(p)


func _pick_player() -> AudioStreamPlayer:
	for i in range(_players.size()):
		if not _players[i].playing:
			return _players[i]
	var p: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	return p


func _synthesize_all_clips() -> void:
	_clips["jump"] = _synth_jump()
	_clips["boost"] = _synth_boost()
	_clips["collect"] = _synth_collect()
	_clips["checkpoint"] = _synth_checkpoint()
	_clips["malus"] = _synth_malus()
	_clips["victory"] = _synth_victory()


func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var pcm: int = int(clampf(samples[i], -1.0, 1.0) * 32767.0)
		bytes.encode_s16(i * 2, pcm)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav


func _triangle(phase: float) -> float:
	var frac: float = phase - floor(phase)
	return 4.0 * absf(frac - 0.5) - 1.0


func _envelope(t: float, duration: float, attack: float, decay: float) -> float:
	var env: float = 1.0
	if attack > 0.0 and t < attack:
		env *= t / attack
	var rem: float = duration - t
	if decay > 0.0 and rem < decay:
		env *= maxf(0.0, rem / decay)
	return env


func _synth_jump() -> AudioStreamWAV:
	var dur: float = 0.16
	var count: int = int(MIX_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	var phase: float = 0.0
	var noise_lp: float = 0.0

	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var freq: float = lerpf(240.0, 680.0, u * u)
		phase += freq / float(MIX_RATE)
		var raw_n: float = rng.randf_range(-1.0, 1.0)
		noise_lp = lerpf(noise_lp, raw_n, 0.22)
		var env: float = _envelope(t, dur, 0.012, 0.09)
		samples[i] = (sin(phase * TAU) * 0.58 + noise_lp * 0.24) * env * 0.65

	return _make_wav(samples)


func _synth_boost() -> AudioStreamWAV:
	var dur: float = 0.28
	var count: int = int(MIX_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)

	var phase1: float = 0.0
	var phase2: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var freq: float = 523.25 if t < 0.11 else 783.99
		phase1 += freq / float(MIX_RATE)
		phase2 += (freq * 1.5) / float(MIX_RATE)
		var local_t: float = t if t < 0.11 else (t - 0.11)
		var local_dur: float = 0.11 if t < 0.11 else 0.17
		var env: float = _envelope(local_t, local_dur, 0.008, local_dur * 0.72)
		var sig: float = _triangle(phase1) * 0.48 + sin(phase2 * TAU) * 0.28
		samples[i] = sig * env * 0.7

	return _make_wav(samples)


func _synth_collect() -> AudioStreamWAV:
	var dur: float = 0.14
	var count: int = int(MIX_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)

	var phase1: float = 0.0
	var phase2: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		phase1 += 1046.5 / float(MIX_RATE)
		phase2 += 2093.0 / float(MIX_RATE)
		var env: float = _envelope(t, dur, 0.005, dur * 0.85)
		samples[i] = (sin(phase1 * TAU) * 0.65 + sin(phase2 * TAU) * 0.2) * env * 0.62

	return _make_wav(samples)


func _synth_checkpoint() -> AudioStreamWAV:
	var dur: float = 0.24
	var count: int = int(MIX_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)

	var p1: float = 0.0
	var p2: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var f1: float = 440.0 if t < 0.11 else 554.37
		var f2: float = 659.25 if t < 0.11 else 880.0
		p1 += f1 / float(MIX_RATE)
		p2 += f2 / float(MIX_RATE)
		var lt: float = t if t < 0.11 else (t - 0.11)
		var ld: float = 0.11 if t < 0.11 else 0.13
		var env: float = _envelope(lt, ld, 0.01, ld * 0.78)
		samples[i] = (sin(p1 * TAU) * 0.5 + sin(p2 * TAU) * 0.3) * env * 0.6

	return _make_wav(samples)


func _synth_malus() -> AudioStreamWAV:
	var dur: float = 0.38
	var count: int = int(MIX_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)

	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	var phase: float = 0.0
	var lp: float = 0.0

	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var u: float = t / dur
		var freq: float = lerpf(185.0, 72.0, u)
		phase += freq / float(MIX_RATE)
		var buzz: float = _triangle(phase) * 0.55 + sin(phase * TAU * 0.5) * 0.25
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.12)
		var splash_env: float = exp(-t * 6.5)
		var main_env: float = _envelope(t, dur, 0.01, 0.18)
		samples[i] = (buzz * main_env * 0.65 + lp * splash_env * 0.42) * 0.72

	return _make_wav(samples)


func _synth_victory() -> AudioStreamWAV:
	var dur: float = 0.60
	var count: int = int(MIX_RATE * dur)
	var samples := PackedFloat32Array()
	samples.resize(count)

	var notes: Array[float] = [523.25, 659.25, 783.99]
	var note_starts: Array[float] = [0.0, 0.16, 0.32]
	var note_durs: Array[float] = [0.16, 0.16, 0.28]

	var phase: float = 0.0
	var phase_hi: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var idx: int = 0
		if t >= note_starts[2]:
			idx = 2
		elif t >= note_starts[1]:
			idx = 1

		var freq: float = notes[idx]
		var lt: float = t - note_starts[idx]
		var ld: float = note_durs[idx]
		phase += freq / float(MIX_RATE)
		phase_hi += (freq * 2.0) / float(MIX_RATE)
		var env: float = _envelope(lt, ld, 0.01, ld * 0.75)
		var sig: float = _triangle(phase) * 0.52 + sin(phase * TAU) * 0.32 + sin(phase_hi * TAU) * 0.14
		samples[i] = sig * env * 0.68

	return _make_wav(samples)
