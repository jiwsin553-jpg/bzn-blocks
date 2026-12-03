extends Node
## Fully procedural audio. Every sound effect and the ambient music loop
## are synthesised into AudioStreamWAV buffers at runtime, so the build
## ships without binary audio assets and every theme/combo can pitch the
## same synth Voice freely.

const RATE := 22050
const MUSIC_RATE := 11025
const POOL_SIZE := 10

var sfx_enabled: bool = true
var music_enabled: bool = true
var haptics_enabled: bool = true
var sfx_db: float = -5.0
var music_db: float = -16.0

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _pool_index: int = 0
var _music_built: bool = false


func _ready() -> void:
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = "Master"
		add_child(player)
		_players.append(player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Master"
	add_child(_music_player)
	_build_sfx()


func configure(settings: Dictionary) -> void:
	sfx_enabled = bool(settings.get("sfx", true))
	music_enabled = bool(settings.get("music", true))
	haptics_enabled = bool(settings.get("haptics", true))
	sfx_db = Config.as_float("audio/sfx_db", -5.0)
	music_db = Config.as_float("audio/music_db", -16.0)
	if music_player():
		_music_player.volume_db = music_db
		if music_enabled:
			start_music()
		else:
			_music_player.stop()


func music_player() -> AudioStreamPlayer:
	return _music_player


func start_music() -> void:
	if not music_enabled:
		return
	if not _music_built:
		_build_music()
		_music_built = true
	if _music_player.stream == null:
		return
	_music_player.volume_db = music_db
	if not _music_player.playing:
		_music_player.play()


func _build_sfx() -> void:
	_streams["select"] = _tone(720.0, 0.055, "sine", 0.30, 0.004, 0.05)
	_streams["place"] = _tone(420.0, 0.09, "tri", 0.42, 0.003, 0.08, -0.30)
	_streams["invalid"] = _tone(150.0, 0.13, "square", 0.20, 0.003, 0.11)
	_streams["menu"] = _tone(980.0, 0.045, "sine", 0.20, 0.003, 0.04)
	_streams["clear1"] = _chord([523.25, 659.25, 783.99], 0.26, 0.34)
	_streams["clear2"] = _chord([659.25, 783.99, 987.77], 0.30, 0.36)
	_streams["clear3"] = _chord([783.99, 987.77, 1174.66], 0.34, 0.38)
	_streams["clear4"] = _chord([1046.5, 1318.5, 1568.0], 0.38, 0.40)
	_streams["combo"] = _arpeggio([523.25, 659.25, 783.99, 1046.5], 0.055, 0.34)
	_streams["perfect"] = _arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0], 0.075, 0.42)
	_streams["record"] = _arpeggio([392.0, 523.25, 659.25, 783.99, 1046.5], 0.085, 0.44)
	_streams["win"] = _arpeggio([523.25, 659.25, 783.99, 1046.5], 0.10, 0.40)
	_streams["lose"] = _descend([392.0, 329.63, 261.63, 196.0], 0.14, 0.34)
	_streams["tap"] = _tone(1200.0, 0.03, "sine", 0.14, 0.002, 0.02)


func play(name: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not sfx_enabled:
		return
	if not _streams.has(name):
		return
	var player := _players[_pool_index % _players.size()]
	_pool_index += 1
	player.stream = _streams[name]
	player.pitch_scale = clampf(pitch, 0.4, 2.4)
	player.volume_db = sfx_db + volume_db
	player.play()


func play_clear(lines: int, combo: int) -> void:
	var key := "clear1"
	if lines >= 3:
		key = "clear4"
	elif lines == 2:
		key = "clear3"
	elif lines == 1:
		key = "clear1" if combo <= 1 else "clear2"
	var pitch := 1.0 + minf(float(combo - 1) * 0.045, 0.55)
	play(key, pitch)
	if combo >= 2:
		play("combo", 1.0 + minf(float(combo - 2) * 0.06, 0.6), -4.0)


func haptic(kind: String = "light") -> void:
	if not haptics_enabled:
		return
	var duration := 18
	match kind:
		"medium":
			duration = 30
		"heavy":
			duration = 55
		"success":
			duration = 40
		"error":
			duration = 60
	Input.vibrate_handheld(duration)


func _envelope(t: float, duration: float, attack: float, release: float) -> float:
	if t < attack:
		return t / maxf(attack, 0.0001)
	var remaining := duration - t
	if remaining < release:
		return clampf(remaining / maxf(release, 0.0001), 0.0, 1.0)
	return 1.0


func _wave(phase: float, kind: String) -> float:
	match kind:
		"square":
			return 1.0 if sin(phase) >= 0.0 else -1.0
		"tri":
			return 2.0 / PI * asin(sin(phase))
		"noise":
			return randf_range(-1.0, 1.0)
		"soft":
			return sin(phase) * 0.7 + sin(phase * 2.0) * 0.2 + sin(phase * 3.0) * 0.1
		_:
			return sin(phase)


func _tone(freq: float, duration: float, kind: String = "sine", volume: float = 0.4,
		attack: float = 0.006, release: float = 0.08, sweep: float = 0.0) -> AudioStreamWAV:
	var count := int(duration * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(RATE)
		var f := freq * (1.0 + sweep * (t / duration))
		phase += TAU * f / float(RATE)
		var env := _envelope(t, duration, attack, release)
		buffer[i] = _wave(phase, kind) * env * volume
	return _to_wav(buffer, RATE)


func _chord(freqs: Array, duration: float, volume: float) -> AudioStreamWAV:
	var count := int(duration * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(count)
	var phases: Array[float] = []
	for i in freqs.size():
		phases.append(randf() * TAU)
	for i in count:
		var t := float(i) / float(RATE)
		var env := _envelope(t, duration, 0.01, duration * 0.55)
		var value := 0.0
		for n in freqs.size():
			var f: float = freqs[n]
			phases[n] += TAU * f / float(RATE)
			value += sin(phases[n]) * (0.7 + 0.3 * sin(TAU * 3.0 * t))
		value /= float(freqs.size())
		buffer[i] = value * env * volume
	return _to_wav(buffer, RATE)


func _arpeggio(freqs: Array, step: float, volume: float) -> AudioStreamWAV:
	var duration := step * float(freqs.size()) + 0.28
	var count := int(duration * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(count)
	var phases: Array[float] = []
	for i in freqs.size():
		phases.append(0.0)
	for i in count:
		var t := float(i) / float(RATE)
		var value := 0.0
		for n in freqs.size():
			var start: float = step * float(n)
			var local := t - start
			if local < 0.0:
				continue
			var f: float = freqs[n]
			phases[n] += TAU * f / float(RATE)
			var env := _envelope(local, 0.28 + step * float(n), 0.004, 0.24)
			value += sin(phases[n]) * env
		buffer[i] = value * volume * 0.7
	return _to_wav(buffer, RATE)


func _descend(freqs: Array, step: float, volume: float) -> AudioStreamWAV:
	var duration := step * float(freqs.size()) + 0.2
	var count := int(duration * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(count)
	var phase := 0.0
	for i in count:
		var t := float(i) / float(RATE)
		var index := mini(int(t / step), freqs.size() - 1)
		var f: float = freqs[index]
		phase += TAU * f / float(RATE)
		var local := fmod(t, step)
		var env := _envelope(local, step, 0.004, step * 0.7)
		buffer[i] = sin(phase) * env * volume
	return _to_wav(buffer, RATE)


func _build_music() -> void:
	var bars := [[130.81, 164.81, 196.0, 246.94], [110.0, 130.81, 164.81, 196.0],
		[87.31, 130.81, 164.81, 174.61], [98.0, 123.47, 146.83, 196.0]]
	var bar_time := 2.0
	var total := bar_time * bars.size()
	var count := int(total * MUSIC_RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(count)
	for i in count:
		var t := float(i) / float(MUSIC_RATE)
		var bar := mini(int(t / bar_time), bars.size() - 1)
		var chord: Array = bars[bar]
		var local := t - float(bar) * bar_time
		var swell := sin(PI * clampf(local / bar_time, 0.0, 1.0))
		var value := 0.0
		for n in chord.size():
			var f: float = chord[n]
			var detune := 1.0 + float(n) * 0.0007
			value += sin(TAU * f * detune * t) * 0.32
			value += sin(TAU * f * 2.0 * t) * 0.06
		# gentle bell pulse every half bar
		var pulse := fmod(local, 1.0)
		value += sin(TAU * (chord[2] * 2.0) * t) * exp(-pulse * 5.0) * 0.10
		value *= swell * 0.30
		buffer[i] = value
	var wav := _to_wav(buffer, MUSIC_RATE)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = count
	_music_player.stream = wav


func _to_wav(samples: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var value := int(clampf(samples[i], -1.0, 1.0) * 32000.0)
		bytes.encode_s16(i * 2, value)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = bytes
	return wav
