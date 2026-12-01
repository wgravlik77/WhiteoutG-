extends Node3D

const RATE := 16000

var foot: AudioStreamPlayer3D
var scratch: AudioStreamPlayer3D
var truck_impact: AudioStreamPlayer3D
var capture_sound: AudioStreamPlayer3D
var pry_strain: AudioStreamPlayer3D
var pry_effort: AudioStreamPlayer
var pounce_hit: AudioStreamPlayer3D
var assault_sources: Array[AudioStreamPlayer3D] = []
var sources: Array[AudioStreamPlayer3D] = []
var scratch_delay := 0.0
var crew_steps: Array[AudioStreamPlayer3D] = []
var crew_step_samples: Array[AudioStreamWAV] = []
var next_crew_step := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	foot = _emitter(_sample(0.27, 0), 26.0, -3.0)
	scratch = _emitter(_sample(0.85, 1), 17.0, -2.0)
	crew_step_samples = [_sample(0.22, 14), _sample(0.19, 15)]
	for voice in 4:
		crew_steps.append(_emitter(crew_step_samples[0], 14.0, -13.0))
	truck_impact = _emitter(_sample(0.63, 5), 55.0, -2.5)
	capture_sound = _emitter(_sample(0.58, 6), 32.0, -2.0)
	pounce_hit = _emitter(_sample(0.55, 13), 33.0, -1.8)
	pry_strain = _emitter(_sample(0.44, 8), 16.0, -6.0)
	pry_effort = AudioStreamPlayer.new()
	pry_effort.stream = _sample(2.6, 9)
	pry_effort.volume_db = -9.0
	add_child(pry_effort)
	assault_sources = [
		_emitter(_sample(1.30, 10), 52.0, -1.0),
		_emitter(_sample(0.59, 11), 35.0, -1.0),
		_emitter(_sample(0.62, 12), 49.0, -1.0),
	]
	sources = [
		_emitter(_sample(0.21, 2), 22.0, -7.0),
		_emitter(_sample(0.65, 3), 36.0, -11.0),
		_emitter(_sample(0.35, 4), 23.0, -6.0),
		_emitter(preload("res://audio/radio.wav"), 40.0, -5.0),
		_emitter(_sample(0.49, 7), 28.0, -3.0),
	]


func _emitter(stream: AudioStream, reach: float, level: float) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.stream = stream
	source.unit_size = 4.0
	source.max_distance = reach
	source.volume_db = level
	source.max_db = level
	add_child(source)
	return source


func _sample(duration: float, kind: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1687 + kind
	var pcm := PackedByteArray()
	var frames := int(duration * RATE)
	pcm.resize(frames * 2)
	var filtered := 0.0
	for index in frames:
		var t := float(index) / RATE
		var grain := rng.randf_range(-1.0, 1.0)
		filtered = lerpf(filtered, grain, 0.115)
		var envelope := minf(t * 580.0, 1.0) * exp(-t * 11.0)
		var wave := 0.0
		match kind:
			0:
				wave = envelope * (0.80 * sin(TAU * (64.0 - 106.0 * t) * t) + 0.30 * filtered + 0.095 * grain)
			1:
				var stroke := maxf(0.0, sin(t * TAU * 4.0 + 0.4))
				wave = (grain * 0.17 + filtered * 0.36 + sin(TAU * (460.0 + t * 540.0) * t) * 0.10) * pow(stroke, 2.0) * (1.0 - t / duration)
			2:
				wave = envelope * (0.4 * filtered + 0.40 * sin(TAU * 112.0 * t) + grain * 0.24)
			3:
				var rev := 58.0 + t * 45.0
				wave = minf(t * 12.0, 1.0) * (1.0 - t / duration) * (sin(TAU * rev * t) * 0.46 + sin(TAU * rev * t * 2.0) * 0.18 + filtered * 0.40)
			4:
				var bounce := 0.29 * exp(-absf(t - 0.125) * 46.0)
				wave = (envelope + bounce) * (0.33 * sin(TAU * 175.0 * t) + 0.23 * sin(TAU * 495.0 * t) + 0.28 * filtered)
			5:
				var body := exp(-t * 8.0) * sin(TAU * (52.0 - t * 17.0) * t) * 0.64
				var steel := exp(-t * 21.0) * (sin(TAU * 291.0 * t) * 0.18 + sin(TAU * 710.0 * t) * 0.065)
				wave = minf(t * 240.0, 1.0) * (body + steel + envelope * (0.20 * grain + 0.30 * filtered))
			6:
				var snarl := sin(TAU * (56.0 + 52.0 * t) * t) + 0.34 * sin(TAU * 134.0 * t)
				var snap := exp(-absf(t - 0.10) * 34.0)
				wave = minf(t * 180.0, 1.0) * (snarl * exp(-t * 5.2) * 0.40 + (0.48 * grain + 0.36 * filtered) * snap)
			7:
				var knock := envelope * (0.40 * sin(TAU * 137.0 * t) + 0.34 * grain)
				var splinter := exp(-absf(t - 0.065) * 48.0) * (0.44 * grain + 0.27 * filtered)
				var fall := 0.22 * exp(-absf(t - 0.27) * 48.0) * (sin(TAU * 103.0 * t) + grain * 0.35)
				wave = knock + splinter + fall
			8:
				var bite := exp(-t * 31.0) * (0.23 * sin(TAU * 630.0 * t) + 0.14 * grain)
				var creak := sin(TAU * (133.0 + 470.0 * t) * t) * 0.32 + filtered * 0.55
				wave = envelope * bite + sin(PI * t / duration) * creak * (0.55 + 0.45 * sin(TAU * 21.0 * t))
			9:
				var breath := sin(PI * fposmod(t * 1.15, 1.0))
				var heartbeat := fposmod(t + 0.40, 0.54)
				var pulse := exp(-heartbeat * 37.0) + 0.65 * exp(-absf(heartbeat - 0.105) * 35.0)
				wave = 0.37 * pulse * sin(TAU * 48.0 * heartbeat) + breath * breath * (0.50 * filtered + 0.08 * grain)
				wave *= minf(t * 22.0, 1.0) * (1.0 - smoothstep(1.90, duration, t))
			10:
				var growl := sin(TAU * (47.0 + 6.0 * sin(t * 3.0)) * t) * 0.43 + sin(TAU * 108.0 * t) * 0.13
				var breath := filtered * 0.70 + grain * 0.087
				wave = sin(PI * t / duration) * (growl + breath) * (0.77 + 0.22 * sin(TAU * 17.0 * t))
			11:
				var thump := sin(TAU * (95.0 - 92.0 * t) * t) * 0.63
				var wood := filtered * 0.35 + grain * 0.21
				wave = envelope * (thump + wood) + 0.22 * sin(TAU * 128.0 * t) * exp(-absf(t - 0.14) * 33.0)
			12:
				var boom := sin(TAU * (61.0 - t * 29.0) * t) * 0.63 * exp(-t * 9.0)
				var metal := sin(TAU * 286.0 * t) * 0.28 + sin(TAU * 625.0 * t) * 0.17 + grain * 0.23
				wave = minf(t * 310.0, 1.0) * (boom + metal * exp(-t * 10.0)) + 0.19 * grain * exp(-absf(t - 0.17) * 18.0)
			13:
				var impact := 0.66 * sin(TAU * (73.0 - t * 37.0) * t) + 0.29 * grain + 0.31 * filtered
				var growl := (sin(TAU * 57.0 * t) + 0.27 * sin(TAU * 111.0 * t)) * exp(-absf(t - 0.18) * 10.0)
				wave = impact * envelope + 0.26 * growl * minf(t * 32.0, 1.0)
			14:
				var crunch := 0.36 * grain + 0.79 * filtered
				wave = crunch * (0.77 * envelope + 0.24 * exp(-absf(t - 0.068) * 41.0))
			15:
				var heel := 0.40 * sin(TAU * (111.0 - t * 76.0) * t) + 0.21 * grain + filtered * 0.26
				wave = heel * envelope + 0.12 * filtered * exp(-absf(t - 0.081) * 45.0)
		pcm.encode_s16(index * 2, roundi(clampf(wave, -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = pcm
	return stream


func play_noise(kind: int, at: Vector3) -> void:
	if kind <= 0 or kind > sources.size():
		return
	var source := sources[kind - 1]
	source.global_position = at
	source.play()


func play_pry_strain(at: Vector3, pull: int) -> void:
	if pry_strain == null:
		return
	pry_strain.global_position = at
	pry_strain.pitch_scale = 1.15 - pull * 0.12
	pry_strain.play()


func play_assault(kind: int, at: Vector3, tier: int) -> void:
	if kind <= 0 or kind > assault_sources.size():
		return
	var source := assault_sources[kind - 1]
	source.global_position = at
	source.pitch_scale = 1.0 - minf(tier - 1, 7) * 0.032
	source.play()


func start_pry_effort() -> void:
	if pry_effort != null:
		pry_effort.play()


func stop_pry_effort() -> void:
	if pry_effort != null:
		pry_effort.stop()


func play_truck_impact(at: Vector3, landed: bool) -> void:
	if truck_impact == null:
		return
	truck_impact.global_position = at
	truck_impact.pitch_scale = 0.92 if landed else 1.28
	truck_impact.play()


func play_capture(at: Vector3, pitch_scale: float) -> void:
	if capture_sound == null:
		return
	capture_sound.global_position = at
	capture_sound.pitch_scale = pitch_scale
	capture_sound.play()


func play_pounce_impact(at: Vector3) -> void:
	if pounce_hit != null:
		pounce_hit.global_position = at
		pounce_hit.play()


func play_player_step(at: Vector3, indoors: bool, speed: float) -> void:
	if crew_steps.is_empty():
		return
	var source := crew_steps[next_crew_step]
	next_crew_step = (next_crew_step + 1) % crew_steps.size()
	source.stream = crew_step_samples[int(indoors)]
	source.global_position = at
	source.pitch_scale = lerpf(0.88, 1.06, speed) + randf_range(-0.055, 0.055)
	source.volume_db = lerpf(-21.0, -12.0, speed)
	source.play()


func update_bigfoot(delta: float, body: Vector3, at: Vector3, step: int, running: bool, active: bool, near_window: bool) -> void:
	if foot == null:
		return
	scratch_delay -= delta
	if not active:
		return
	if step >= 0:
		var heavy := step == 0
		foot.global_position = at
		foot.pitch_scale = randf_range(0.78, 0.94) if running else (0.68 if heavy else 0.89)
		foot.volume_db = -1.0 if heavy else -5.1
		foot.play()
	if near_window and scratch_delay <= 0.0:
		scratch.global_position = body + Vector3.UP * 1.6
		scratch.pitch_scale = randf_range(0.89, 1.08)
		scratch.play()
		scratch_delay = 3.1
