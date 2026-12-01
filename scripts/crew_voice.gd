extends Node

signal captured(packet: PackedByteArray)

const SAMPLE_RATE := 16000
const FRAMES := 480
const PACKET_SIZE := FRAMES * 2

var input_bus: StringName
var input: AudioStreamPlayer
var capture: AudioEffectCapture
var receiver: AudioStreamPlayer
var last_packet := -1000


func listen(active: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not active:
		stop_capture()
		return
	if input == null:
		_setup_input()
	if not input.playing:
		capture.clear_buffer()
		input.play()
	var available := roundi(AudioServer.get_mix_rate() * FRAMES / SAMPLE_RATE)
	while capture.can_get_buffer(available):
		var frames := capture.get_buffer(available)
		var packet := PackedByteArray()
		packet.resize(PACKET_SIZE)
		for index in FRAMES:
			var sample: Vector2 = frames[floori(float(index * available) / FRAMES)]
			packet.encode_s16(index * 2, roundi(clampf((sample.x + sample.y) * 0.5, -1.0, 1.0) * 32767))
		captured.emit(packet)


func stop_capture() -> void:
	if input != null and input.playing:
		input.stop()
		capture.clear_buffer()


func _setup_input() -> void:
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	input_bus = StringName("CrewMic%s" % get_instance_id())
	AudioServer.set_bus_name(index, input_bus)
	AudioServer.set_bus_volume_db(index, -80.0)
	capture = AudioEffectCapture.new()
	capture.buffer_length = 0.20
	AudioServer.add_bus_effect(index, capture)
	input = AudioStreamPlayer.new()
	input.bus = input_bus
	input.stream = AudioStreamMicrophone.new()
	add_child(input)


func receive(packet: PackedByteArray) -> void:
	if packet.size() != PACKET_SIZE:
		return
	last_packet = Time.get_ticks_msec()
	if DisplayServer.get_name() == "headless":
		return
	if receiver == null:
		receiver = AudioStreamPlayer.new()
		var stream := AudioStreamGenerator.new()
		stream.mix_rate_mode = AudioStreamGenerator.MIX_RATE_CUSTOM
		stream.mix_rate = SAMPLE_RATE
		stream.buffer_length = 0.18
		receiver.stream = stream
		add_child(receiver)
	if not receiver.playing:
		receiver.play()
	var playback := receiver.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null or not playback.can_push_buffer(FRAMES):
		return
	var frames := PackedVector2Array()
	frames.resize(FRAMES)
	for index in FRAMES:
		var value := float(packet.decode_s16(index * 2)) / 32768.0
		frames[index] = Vector2(value, value)
	playback.push_buffer(frames)


func reset() -> void:
	stop_capture()
	if receiver != null:
		receiver.stop()
	last_packet = -1000


func _exit_tree() -> void:
	reset()
	var index := AudioServer.get_bus_index(input_bus)
	if index > 0:
		AudioServer.remove_bus(index)
