extends Node3D

const Mountain := preload("res://scripts/mountain.gd")
const SurvivorRig := preload("res://scripts/survivor_rig.gd")
const Interface := preload("res://scripts/interface.gd")
const CrewVoice := preload("res://scripts/crew_voice.gd")
const SecurityConsole := preload("res://scripts/security_console.gd")
const GateRaidScene := preload("res://scripts/gate_raid_scene.gd")
const EncounterAudio := preload("res://scripts/encounter_audio.gd")
const MAX_DISTANCE := 2.85
const TICK_INTERVAL := 0.05
const REMOTE_TIMEOUT := 800
const MAX_SNAPSHOT_BYTES := 16384
const SHOT := 17
const LEAVE := 18
const DROP := 19
const HEADLIGHTS := 32
const TERMINAL := 37
const TERMINAL_PIN := 38
const RADIO_DECOY := 56
const DROP_CROWBAR := 58
const BODY_TARGET_BASE := 1000
const REVIVE_TARGET_BASE := 2147484648
const DROP_BODY := 59
const PROFILE_PATH := "user://expedition_profile.cfg"
const ROUTE_CALLS := ["На развилке налево.", "На развилке направо.", "Продолжай прямо.", "Остановись здесь."]

var mountain: Node3D
var ui: CanvasLayer
var native_rules: RefCounted
var camera: Camera3D
var flashlight: SpotLight3D
var pounce_fill: OmniLight3D
var wind: AudioStreamPlayer
var cue: AudioStreamPlayer
var flare: AudioStreamPlayer
var motor: AudioStreamPlayer
var gate_impact: AudioStreamPlayer
var crew_voice: Node
var encounter_audio: EncounterAudio
var console: Control
var gate_raid: GateRaidScene
var hands: Node3D
var hand_crowbar: Node3D
var sleeves: Array[MeshInstance3D] = []
var third_person := false
var orbit_zoom := 1.0
var orbit_zoom_target := 1.0
var orbit_probe := SphereShape3D.new()
var roster := {}
var skins := {}
var actors := {}
var corpses := {}
var inputs := {}
var net_poses := {}
var last_radio := {}
var last_use := {}
var state := {}
var local_id := 1
var hosting := false
var connecting := false
var started := false
var nickname := "Север"
var chosen_skin := 0
var listen_port := 7707
var yaw := 0.0
var pitch := 0.0
var focus := -1
var travel_time := 0.0
var input_time := 0.0
var time := 0.0
var step := 0
var latest_step := -1
var caught_count := 0
var spectator_target := 0
var use_light := true
var ignore_mouse_until := 0
var gait_phase := 0.0
var landing_dip := 0.0
var head_offset := Vector3.ZERO
var head_roll := 0.0
var truck_shake := 0.0
var adrenaline := 0.0
var pry_adrenaline := 0.0
var pry_kick := 0.0
var house_shake := 0.0
var pounce_fade := 0.0


func _ready() -> void:
	if not ClassDB.class_exists(&"WhiteoutRules") and FileAccess.file_exists("res://bin/whiteout.gdextension"):
		GDExtensionManager.load_extension("res://bin/whiteout.gdextension")
	if ClassDB.class_exists(&"WhiteoutRules"):
		native_rules = ClassDB.instantiate(&"WhiteoutRules")
	mountain = Mountain.new()
	if native_rules != null:
		mountain.route_layout = JSON.parse_string(native_rules.exchange("layout"))
	add_child(mountain)
	camera = Camera3D.new()
	camera.fov = 77.0
	camera.near = 0.045
	camera.far = 620.0
	orbit_probe.radius = 0.16
	add_child(camera)
	camera.make_current()
	camera.position = Mountain.LOBBY_EYE
	camera.rotation = Vector3(-0.07, -0.16, 0)
	flashlight = SpotLight3D.new()
	flashlight.light_color = Color("#d6e5ff")
	flashlight.light_energy = 2.20
	flashlight.spot_range = 14.5
	flashlight.spot_angle = 29.0
	flashlight.spot_angle_attenuation = 2.1
	flashlight.shadow_enabled = true
	flashlight.shadow_reverse_cull_face = true
	flashlight.shadow_bias = 0.13
	flashlight.shadow_normal_bias = 1.45
	flashlight.shadow_blur = 1.3
	flashlight.position = Vector3(0.24, -0.16, -0.18)
	camera.add_child(flashlight)
	flashlight.hide()
	pounce_fill = OmniLight3D.new()
	pounce_fill.light_color = Color("#a7b7ca")
	pounce_fill.omni_range = 3.1
	pounce_fill.omni_attenuation = 1.4
	camera.add_child(pounce_fill)
	pounce_fill.position = Vector3(0.24, 0.15, 0.04)
	pounce_fill.hide()
	_build_hands()
	ui = Interface.new()
	ui.route_layout = mountain.route_layout
	add_child(ui)
	ui.create_group.connect(_host)
	ui.join_group.connect(_join)
	ui.profile_changed.connect(_change_profile)
	_load_profile()
	ui.start_match.connect(_start)
	ui.leave_group.connect(_exit_group)
	ui.radio_sent.connect(_send_radio)
	ui.resume_game.connect(func(): ui.pause(false))
	ui.mouse_captured.connect(func(): ignore_mouse_until = Time.get_ticks_msec() + 240)
	ui.equipment.dismissed.connect(func(): _set_equipment(false))
	console = SecurityConsole.new()
	ui.root.add_child(console)
	console.setup(get_world_3d(), mountain.security_feeds())
	console.pin_entered.connect(_submit_pin)
	console.closed.connect(_close_console)
	console.gate_requested.connect(func(): _submit_use(54))
	gate_raid = GateRaidScene.new()
	ui.root.add_child(gate_raid)
	gate_raid.setup(get_world_3d(), mountain.world_environment)
	crew_voice = CrewVoice.new()
	add_child(crew_voice)
	crew_voice.captured.connect(_submit_voice)
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.connection_failed.connect(_network_failed)
	multiplayer.server_disconnected.connect(_host_left)
	if native_rules == null:
		ui.show_menu("Не загрузился C++-модуль. Соберите whiteout по инструкции в README.")
		ui.connection.modulate = Color(0.73, 0.73, 0.73)
	_start_audio()
	encounter_audio = EncounterAudio.new()
	add_child(encounter_audio)
	if native_rules != null:
		mountain.apply_state(JSON.parse_string(native_rules.exchange("state")))
	mountain.weather.hide()
	mountain.creature.hide()
	mountain.cockpit.hide()
	mountain.flight_creature.hide()


func _exit_tree() -> void:
	for sound in [wind, cue, flare, motor, gate_impact]:
		if is_instance_valid(sound):
			sound.stop()


func _build_hands() -> void:
	hands = Node3D.new()
	camera.add_child(hands)
	for side in [-1, 1]:
		var arm := Node3D.new()
		hands.add_child(arm)
		arm.position = Vector3(side * 0.32, -0.22, -0.38)
		var sleeve: MeshInstance3D = mountain._round(arm, Vector3(0.017 * side, -0.052, 0.052), Vector3(0.159, 0.151, 0.326), "seat")
		sleeve.rotation.x = -0.26
		sleeves.append(sleeve)
		mountain._round(arm, Vector3(0, -0.035, -0.054), Vector3(0.129, 0.117, 0.112), "fleece")
		mountain._round(arm, Vector3(0, -0.025, -0.132), Vector3(0.115, 0.097, 0.135), "suit")
		for finger in 4:
			var knuckle := Vector3((float(finger) - 1.5) * 0.024, -0.009, -0.177 + absf(float(finger) - 1.4) * 0.012)
			mountain._round(arm, knuckle, Vector3(0.032, 0.065, 0.079), "boot")
		mountain._round(arm, Vector3(-side * 0.047, -0.014, -0.158), Vector3(0.048, 0.061, 0.091), "black").rotation.y = side * 0.4
		if side == 1:
			hand_crowbar = mountain.crowbar_model(arm)
			hand_crowbar.position = Vector3(-0.044, -0.005, -0.175)
			hand_crowbar.rotation = Vector3(-0.08, 0.73, 0.70)
			hand_crowbar.hide()
	for mesh in hands.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hands.hide()


func _start_audio() -> void:
	wind = _audio("wind", -19.0)
	cue = _audio("radio", -11.0)
	flare = _audio("flare", -9.0)
	motor = _audio("motor", -24.0)
	gate_impact = _audio("flare", -11.0)
	gate_impact.pitch_scale = 0.59
	if DisplayServer.get_name() != "headless":
		wind.play()


func _audio(asset: String, volume: float) -> AudioStreamPlayer:
	var sound := AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://audio/%s.wav" % asset)
	if stream != null and asset in ["wind", "motor"]:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
	sound.stream = stream
	sound.volume_db = volume
	add_child(sound)
	return sound


func _clean_name(value: String) -> String:
	var clean := value.strip_escapes().strip_edges().left(20)
	return clean if not clean.is_empty() else "Север"


func _skin(value: int) -> int:
	return clampi(value, 0, Mountain.SKIN_NAMES.size() - 1)


func _load_profile() -> void:
	var profile := ConfigFile.new()
	if profile.load(PROFILE_PATH) == OK:
		nickname = _clean_name(str(profile.get_value("player", "name", nickname)))
		chosen_skin = _skin(int(profile.get_value("player", "skin", chosen_skin)))
	ui.set_profile(nickname, chosen_skin)
	ui.show_profile_avatar(mountain.avatar(ui.profile_stage, chosen_skin, ""))


func _set_local_profile(player_name: String, skin: int) -> void:
	var clean := _clean_name(player_name)
	var selected := _skin(skin)
	if selected != chosen_skin:
		ui.show_profile_avatar(mountain.avatar(ui.profile_stage, selected, ""))
	if clean != nickname or selected != chosen_skin:
		var profile := ConfigFile.new()
		profile.set_value("player", "name", clean)
		profile.set_value("player", "skin", selected)
		profile.save(PROFILE_PATH)
	nickname = clean
	chosen_skin = selected
	ui.set_profile(nickname, chosen_skin)


func _change_profile(player_name: String, skin: int) -> void:
	if started:
		return
	_set_local_profile(player_name, skin)
	if not roster.has(local_id):
		return
	if str(roster[local_id]) == nickname and int(skins.get(local_id, 0)) == chosen_skin:
		return
	if hosting:
		_set_group_profile(local_id, nickname, chosen_skin)
	else:
		_request_profile.rpc_id(1, nickname, chosen_skin)


@rpc("any_peer", "call_remote", "reliable")
func _request_profile(player_name: String, skin: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if hosting and not started and roster.has(id):
		_set_group_profile(id, player_name, skin)


func _set_group_profile(id: int, player_name: String, skin: int) -> void:
	roster[id] = _clean_name(player_name)
	skins[id] = _skin(skin)
	_update_lobby()
	_receive_lobby.rpc(roster, skins)


func _host(player_name: String, port: int, skin := 0) -> void:
	if native_rules == null or hosting or connecting:
		return
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, 6)
	if error != OK:
		ui.status.text = "Порт %s занят или недоступен. Код ошибки %s." % [port, error]
		return
	multiplayer.multiplayer_peer = peer
	local_id = 1
	hosting = true
	listen_port = port
	_set_local_profile(player_name, skin)
	roster = {1: nickname}
	skins = {1: chosen_skin}
	_update_lobby()


func _join(player_name: String, address: String, port: int, skin := 0) -> void:
	if native_rules == null or connecting or address.strip_edges().is_empty():
		return
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address.strip_edges(), port)
	if error != OK:
		ui.status.text = "Не удалось начать подключение. Проверьте адрес и порт."
		return
	_set_local_profile(player_name, skin)
	connecting = true
	multiplayer.multiplayer_peer = peer
	ui.status.text = "Подключение к %s:%s…" % [address, port]
	get_tree().create_timer(10).timeout.connect(func():
		if connecting and multiplayer.multiplayer_peer == peer:
			_clear_group("Ведущий не ответил. Проверьте IP-адрес и UDP-порт."))


func _connected() -> void:
	local_id = multiplayer.get_unique_id()
	_register.rpc_id(1, nickname, chosen_skin)


@rpc("any_peer", "call_remote", "reliable")
func _register(player_name: String, skin: int) -> void:
	if not hosting or started:
		return
	var id := multiplayer.get_remote_sender_id()
	if id <= 1 or roster.has(id) or roster.size() >= 7:
		return
	_set_group_profile(id, player_name, skin)


@rpc("authority", "call_remote", "reliable")
func _receive_lobby(group: Dictionary, appearances: Dictionary) -> void:
	if started:
		return
	connecting = false
	roster = group
	skins = appearances
	_update_lobby()


func _update_lobby() -> void:
	var caption := "Ожидание ведущего."
	if hosting:
		var addresses := PackedStringArray()
		for address in IP.get_local_addresses():
			if (address.begins_with("192.168.") or address.begins_with("10.") or address.begins_with("172.")) and addresses.size() < 3:
				addresses.append(address)
		var ip_text := "  /  ".join(addresses) if not addresses.is_empty() else "127.0.0.1"
		caption = "%s  •  UDP %s\nМожно начать одному." % [ip_text, listen_port]
	ui.show_lobby(roster, skins, local_id, hosting, caption)


func _peer_left(id: int) -> void:
	if not hosting or not roster.has(id):
		return
	roster.erase(id)
	skins.erase(id)
	inputs.erase(id)
	last_use.erase(id)
	last_radio.erase(id)
	if started:
		native_rules.exchange("remove %s" % id)
		_refresh_rules()
		_receive_roster.rpc(roster)
		_drop_actor(id)
	else:
		_update_lobby()
		_receive_lobby.rpc(roster, skins)


@rpc("authority", "call_remote", "reliable")
func _receive_roster(group: Dictionary) -> void:
	for id in roster:
		if not group.has(id):
			_drop_actor(id)
			skins.erase(id)
	roster = group


func _exit_group() -> void:
	_clear_group()


func _network_failed() -> void:
	_clear_group("Подключение не удалось. Проверьте IP-адрес и UDP-порт.")


func _host_left() -> void:
	_clear_group("Связь с ведущим потеряна.")


func _clear_group(message := "") -> void:
	hosting = false
	connecting = false
	started = false
	if multiplayer.has_multiplayer_peer():
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	for id in actors.keys():
		_drop_actor(id)
	roster.clear()
	skins.clear()
	inputs.clear()
	net_poses.clear()
	last_radio.clear()
	last_use.clear()
	state.clear()
	if native_rules != null:
		native_rules.exchange("reset 1 0")
		var resting: Dictionary = JSON.parse_string(native_rules.exchange("state"))
		mountain.apply_state(resting)
		mountain.car.position = mountain.car_at(resting)
		mountain.car.rotation.y = resting.car[2]
	mountain.creature.hide()
	mountain.cockpit.hide()
	mountain.flight_creature.hide()
	mountain.weather.hide()
	mountain.show_car_interior(false)
	mountain.show_pilot_view(false)
	mountain.reset_nightfall()
	encounter_audio.stop_pry_effort()
	console.close()
	gate_raid.close()
	hands.hide()
	ui.route_sheet.hide()
	crew_voice.reset()
	camera.position = Mountain.LOBBY_EYE
	camera.rotation = Vector3(-0.07, -0.16, 0)
	flashlight.hide()
	pounce_fill.hide()
	motor.stop()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.show_menu(message)


func _start(difficulty: int) -> void:
	if not hosting or started:
		return
	multiplayer.multiplayer_peer.refuse_new_connections = true
	for id in multiplayer.get_peers():
		if not roster.has(id):
			multiplayer.multiplayer_peer.disconnect_peer(id)
	native_rules.exchange("reset %s 0" % difficulty)
	for id in roster:
		native_rules.exchange("add %s" % id)
	native_rules.exchange("start " + mountain.barricade_setup())
	var snapshot: String = native_rules.exchange("state")
	_begin_game(roster, snapshot, skins)
	_begin_game.rpc(roster, snapshot, skins)


@rpc("authority", "call_remote", "reliable")
func _begin_game(group: Dictionary, snapshot: String, appearances: Dictionary) -> void:
	roster = group
	skins = appearances
	state = JSON.parse_string(snapshot)
	started = true
	step = 0
	latest_step = -1
	caught_count = 0
	spectator_target = 0
	travel_time = 0
	input_time = 0
	yaw = 0
	pitch = 0
	third_person = false
	orbit_zoom = 1.0
	orbit_zoom_target = 1.0
	gait_phase = 0
	landing_dip = 0
	head_offset = Vector3.ZERO
	head_roll = 0
	truck_shake = 0.0
	adrenaline = 0.0
	pry_adrenaline = 0.0
	pry_kick = 0.0
	house_shake = 0.0
	pounce_fade = 0.0
	encounter_audio.stop_pry_effort()
	use_light = true
	var index := 0
	for id in roster:
		var offset := Vector3((index % 3 - 1) * 1.13, 0, floorf(index / 3.0) * 0.96)
		_spawn_actor(id, Mountain.SPAWN + offset)
		index += 1
	mountain.apply_state(state)
	ui.local_id = local_id
	ui.play(bool(state.peaceful))
	var role := int(_player(local_id)[0])
	var skin := int(skins.get(local_id, 0))
	ui.equipment.set_player(mountain.avatar(ui.equipment.model_stage, skin, ""), str(roster[local_id]), ui.ROLE_NAMES[role])
	for sleeve in sleeves:
		sleeve.material_override = mountain.palette["skin_%d" % skin]
	var role_task: String = ui.ROLE_TASKS[role]
	if state.peaceful and role == 6:
		role_task = "Показывайте группе дорогу к аэродрому."
	ui.notify(role_task)


func _spawn_actor(id: int, at: Vector3) -> void:
	var body := CharacterBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	body.floor_snap_length = 0.24
	add_child(body)
	body.position = at
	var solid := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.67
	capsule.radius = 0.29
	solid.shape = capsule
	solid.position.y = 0.835
	body.add_child(solid)
	var model: Node3D = mountain.avatar(body, int(skins.get(id, 0)), "" if id == local_id else str(roster[id]))
	var tool: Node3D = mountain.crowbar_model(model.wrists[1])
	tool.position = Vector3(-0.01, -0.08, -0.067)
	tool.rotation = Vector3(0.42, -1.32, -0.10)
	tool.hide()
	model.set_meta("crowbar", tool)
	model.visible = id != local_id
	actors[id] = [body, model]


func _drop_actor(id: int) -> void:
	if actors.has(id):
		actors[id][0].queue_free()
		actors.erase(id)
	net_poses.erase(id)
	var key := str(id)
	if corpses.has(key):
		corpses[key].queue_free()
		corpses.erase(key)


func _player(id: int) -> Array:
	return state.get("players", {}).get(str(id), [0, -1, -1, -1, 0, 0, 3, 37.0, 0])


func _carried_body(id: int) -> int:
	var bodies: Dictionary = state.rescue.bodies
	for key in bodies:
		if int(bodies[key][0]) == id:
			return int(key)
	return 0


func _medkit_count(id: int) -> int:
	var count := 0
	for owner in state.rescue.kits:
		count += int(int(owner) == id)
	return count


func _refresh_rules() -> void:
	var snapshot: String = native_rules.exchange("state")
	_apply_snapshot(JSON.parse_string(snapshot))


func _apply_snapshot(next: Dictionary) -> void:
	var prev_stage := int(state.get("stage", 0))
	var prev_broken := bool(state.get("gate_broken", false))
	var prev_hits := int(state.get("truck_hits", 0))
	var prev_seat := int(_player(local_id)[2])
	var prev_note := int(state.get("note", 0))
	var prev_attack := bool(state.get("flight_attack", false))
	var prev_power := bool(state.get("powered", true))
	var prev_light := int(state.get("broken_light", -1))
	var prev_breaker := int(state.get("breaker_step", 0))
	var prev_sound := int(state.get("sound", [0])[0])
	var previous_motion: Dictionary = state.get("truck_motion", {})
	var previous_attack: Array = state.get("car_attack", [0, 1, -1])
	var previous_assault: Array = state.get("assault", [0, -1, -1, 0])
	var previous_pounce: Array = state.get("pounce", [0, -1.0])
	var previous_revivals: Dictionary = state.get("rescue", {}).get("revivals", {})
	_prying_feedback(state, next)
	state = next
	mountain.apply_state(state)
	var player := _player(local_id)
	_pounce_feedback(previous_pounce, state.pounce)
	var assault: Array = state.assault
	if int(assault[3]) > int(previous_assault[3]):
		var at: Vector3 = mountain._ground_position(Vector2(assault[5], assault[6]), 1.32)
		encounter_audio.play_assault(int(assault[4]), at, int(assault[0]))
		if int(assault[4]) >= 2 and actors.has(local_id):
			var gap: float = actors[local_id][0].position.distance_to(at)
			house_shake = maxf(house_shake, 1.0 - smoothstep(3.0, 22.0, gap))
	for key in state.rescue.revivals:
		var revival: Array = state.rescue.revivals[key]
		var id := int(key)
		if not actors.has(id) or int(revival[0]) <= int(previous_revivals.get(key, [0])[0]):
			continue
		var body: CharacterBody3D = actors[id][0]
		body.position = Vector3(revival[1], revival[2], revival[3]) + Vector3.UP * 0.07
		body.velocity = Vector3.ZERO
		if id == local_id:
			caught_count = int(player[5])
			spectator_target = 0
			ui.notify("Вас вернули в строй. Осталась одна жизнь.")
			_play_cue()
	if not prev_broken and state.gate_broken and DisplayServer.get_name() != "headless":
		gate_impact.play()
	if player[2] >= 0 and int(state.truck_hits) > prev_hits:
		truck_shake = 0.72
	var motion: Dictionary = state.truck_motion
	var car_attack: Array = state.car_attack
	if int(motion.rear_strikes) > int(previous_motion.get("rear_strikes", 0)):
		encounter_audio.play_truck_impact(mountain.car_at(state), false)
	if int(motion.throws) > int(previous_motion.get("throws", 0)):
		encounter_audio.play_truck_impact(mountain.car_at(state), false)
		if player[2] >= 0:
			truck_shake = 0.85
	if int(motion.landings) > int(previous_motion.get("landings", 0)):
		encounter_audio.play_truck_impact(mountain.car_at(state), true)
		if player[2] >= 0:
			truck_shake = 1.0
	if int(car_attack[0]) != 0 and float(car_attack[2]) >= 0.0:
		var now := float(car_attack[2])
		var before := float(previous_attack[2])
		if before < 0.53 and now >= 0.53:
			encounter_audio.play_truck_impact(mountain.car_at(state), false)
		if (before < 1.87 and now >= 1.87) or (before < 2.34 and now >= 2.34):
			encounter_audio.play_capture(mountain.creature.position + Vector3.UP * 1.4, 0.87 if now < 2.34 else 1.04)
		if before < 0.0 and int(car_attack[0]) == local_id:
			_close_console()
			ui.pause(false)
			if ui.chat_wrap.visible:
				ui.close_radio()
			ui.equipment.close()
			ui.route_sheet.hide()
	if prev_light != int(state.broken_light) and player[2] >= 0 and int(state.broken_light) >= 0:
		ui.notify("Фара разбита. Ремонт возможен у освещённых дорожных карманов.")
	if prev_breaker == 0 and int(state.breaker_step) == 1:
		var actor: CharacterBody3D = actors[local_id][0] if actors.has(local_id) else null
		if actor != null and actor.position.distance_to(Mountain.BREAKER_POINT) < 4.0:
			ui.notify("Предохранитель заменён. Отпустите E и удерживайте снова, чтобы вернуть питание.")
	var noise: Array = state.sound
	if int(noise[0]) != prev_sound:
		var at: Vector3 = mountain._ground_position(Vector2(noise[2], noise[3]), 0.33)
		if int(noise[1]) == 4:
			at.y = float(state.radio[3]) + 0.15
		elif int(noise[1]) == 5:
			at = mountain.targets[100 + int(state.broken_barricade[0])][0]
		encounter_audio.play_noise(int(noise[1]), at)
	if player[5] > caught_count and actors.has(local_id):
		caught_count = int(player[5])
		if int(player[6]) > 0:
			actors[local_id][0].position = Mountain.SPAWN if state.stage == 1 else Mountain.SAFE_SPAWN
			actors[local_id][0].velocity = Vector3.ZERO
			var reason := "Вы потеряли сознание от холода." if int(player[8]) == 3 else "Вас настиг Бигфут."
			ui.notify("%s Вы снова в доме • жизни %d/3" % [reason, int(player[6])])
			_play_cue()
		else:
			_close_console()
			if ui.chat_wrap.visible:
				ui.close_radio()
			ui.equipment.close()
			ui.route_sheet.hide()
			ui.journal.hide()
	if prev_seat < 0 and player[2] >= 0:
		mountain.car.position = mountain.car_at(state)
		mountain.car.rotation.y = state.car[2]
		yaw = 0
		pitch = -0.25
	elif prev_seat >= 0 and player[2] < 0:
		yaw = wrapf(yaw + float(state.car[2]) + PI, -PI, PI)
		pitch = 0
	if int(state.map_reader) != local_id:
		ui.route_sheet.hide()
	if prev_note == 0 and int(state.note) > 0:
		ui.notify("Записка дежурного. Пароль компьютера: %04d" % int(state.note))
	if prev_power != bool(state.powered):
		if not state.powered:
			if console.visible:
				_close_console()
			ui.notify("Пропал свет. Щиток снаружи, у южной двери.")
			_play_cue()
		else:
			ui.notify("Электричество восстановлено.")
	if prev_stage != 6 and int(state.stage) == 6:
		yaw = 0
		pitch = 0
		_close_console()
		ui.pause(false)
		if ui.chat_wrap.visible:
			ui.close_radio()
		ui.equipment.close()
	if not prev_attack and state.flight_attack:
		if ui.equipment.visible:
			_set_equipment(false)
		third_person = false
		yaw = 0
		pitch = 0
		ui.notify("Посмотрите на крыло. У экипажа один выстрел.")
	elif prev_attack and state.stage == 6 and float(state.recovery[0]) >= 0.0:
		yaw = 0
		pitch = 0
		ui.notify("Бигфут сброшен. Выравнивайте самолёт и запускайте турбины.")
	if prev_stage < 7 and int(state.stage) >= 7:
		if DisplayServer.get_name() != "headless" and int(state.ending) in [1, 2, 3]:
			flare.play()
		ui.finish(int(state.ending))
	if ui.equipment.visible:
		_update_equipment(player)


func _input_active() -> bool:
	return started and state.stage < 7 and int(_player(local_id)[6]) > 0 and int(state.car_attack[0]) != local_id and int(state.pounce[0]) != local_id and not ui.pause_panel.visible and not ui.chat_wrap.visible and not console.visible and not ui.equipment.visible


func _local_input() -> Vector4:
	if not _input_active():
		return Vector4(0, 0, yaw, pitch)
	return Vector4(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)),
		yaw, pitch)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _send_input(motion: Vector4, modifier: bool, jump: bool, holding_use: bool) -> void:
	if not hosting or not started or not motion.is_finite():
		return
	var id := multiplayer.get_remote_sender_id()
	if not actors.has(id):
		return
	inputs[id] = [
		Vector4(clampf(motion.x, -1, 1), clampf(motion.y, -1, 1), wrapf(motion.z, -PI, PI), clampf(motion.w, -1.28, 1.28)),
		modifier, Time.get_ticks_msec(), jump, holding_use,
	]


func _physics_process(delta: float) -> void:
	if not started or state.stage >= 7:
		return
	var local_motion := _local_input()
	var seated := int(_player(local_id)[2]) >= 0
	var modifier := _input_active() and Input.is_physical_key_pressed(KEY_SPACE if seated else KEY_SHIFT)
	var jump := _input_active() and not seated and Input.is_physical_key_pressed(KEY_SPACE)
	var holding_use := _input_active() and Input.is_physical_key_pressed(KEY_E)
	if hosting:
		inputs[local_id] = [local_motion, modifier, Time.get_ticks_msec(), jump, holding_use]
		for id in actors:
			var record: Array = inputs.get(id, [Vector4.ZERO, false, 0, false])
			var fresh := Time.get_ticks_msec() - int(record[2]) < REMOTE_TIMEOUT
			_move_actor(id, record[0], bool(record[1]) and fresh, delta, record[2], bool(record[3]) and fresh)
		travel_time += delta
		if travel_time >= TICK_INTERVAL:
			_advance_world(travel_time)
			travel_time = 0
	else:
		input_time += delta
		if input_time >= 0.032:
			_send_input.rpc_id(1, local_motion, modifier, jump, holding_use)
			input_time = 0
		_move_actor(local_id, local_motion, modifier, delta, Time.get_ticks_msec(), jump)
		for id in net_poses:
			if not actors.has(id):
				continue
			var body: CharacterBody3D = actors[id][0]
			var pose: Array = net_poses[id]
			if id == local_id:
				var error := body.position.distance_to(pose[0])
				if error > 3:
					body.position = pose[0]
				elif error > 0.34 and _player(id)[2] < 0:
					body.position = body.position.lerp(pose[0], minf(delta * 3.2, 1))
			else:
				body.position = body.position.lerp(pose[0], minf(delta * 14, 1))
				body.rotation.y = lerp_angle(body.rotation.y, pose[1], minf(delta * 14, 1))


func _move_actor(id: int, motion: Vector4, sprint: bool, delta: float, updated: int, jump := false) -> void:
	if not actors.has(id):
		return
	var body: CharacterBody3D = actors[id][0]
	var player := _player(id)
	if int(player[6]) == 0 or int(state.pounce[0]) == id:
		body.velocity = Vector3.ZERO
		return
	if player[2] >= 0:
		var seat := int(player[2])
		var heading := float(state.car[2])
		var truck_pose: Dictionary = state.truck_motion
		var rear_pitch := float(truck_pose.rear_pitch)
		var orientation := Basis(Vector3.UP, heading) * Basis.from_euler(Vector3(float(truck_pose.pitch) + rear_pitch, 0.0, truck_pose.roll))
		var pivot_raise := Vector3.UP * sin(rear_pitch) * 1.47
		body.position = mountain.car_at(state) + (orientation * Mountain.seat_offset(seat) + pivot_raise) * mountain.vehicle_scale
		body.rotation.y = heading + PI
		body.velocity = Vector3.ZERO
		return
	if player[3] >= 0 or player[4] or state.stage >= 6:
		body.velocity = Vector3.ZERO
		return
	var walk := Vector3(motion.x, 0, -motion.y).limit_length()
	if Time.get_ticks_msec() - updated >= REMOTE_TIMEOUT:
		walk = Vector3.ZERO
	walk = walk.rotated(Vector3.UP, motion.z)
	var carrying_body := _carried_body(id) != 0
	var speed := 2.75 if carrying_body else (5.85 if sprint else 4.1)
	if player[1] >= 0:
		speed *= 0.85
	if motion.y < -0.1:
		speed *= 0.78
	var grounded := body.is_on_floor()
	var acceleration := (20.0 if not walk.is_zero_approx() else 27.0) if grounded else 5.0
	var horizontal := Vector2(body.velocity.x, body.velocity.z).move_toward(Vector2(walk.x, walk.z) * speed, acceleration * delta)
	body.velocity.x = horizontal.x
	body.velocity.z = horizontal.y
	body.velocity.y = -0.6 if grounded else body.velocity.y - 19.0 * delta
	if grounded and jump and not carrying_body:
		body.velocity.y = 4.4
	var impact := body.velocity.y
	body.rotation.y = motion.z
	body.move_and_slide()
	if id == local_id and not grounded and body.is_on_floor() and impact < -3.3:
		landing_dip = minf(-impact * 0.014, 0.105)
	if body.position.y < -22.0:
		body.position = Mountain.SAFE_SPAWN if state.stage >= 2 else Mountain.SPAWN
		body.velocity = Vector3.ZERO
		if id == local_id:
			ui.notify("Вы вернулись в укрытие со склона.")


func _advance_world(delta: float) -> void:
	var throttle := 0
	var steering := 0.0
	var brake := false
	var points := PackedStringArray()
	var spotter := Vector3.ZERO
	var checks_sight: bool = not state.peaceful and state.stage >= 2 and state.stage <= 5 and int(state.pounce[0]) == 0
	if checks_sight:
		spotter = mountain._ground_position(Vector2(state.monster[0], state.monster[1]))
	for id in actors:
		if int(_player(id)[6]) == 0:
			continue
		var body: CharacterBody3D = actors[id][0]
		points.append("%s %.3f %.3f" % [id, body.position.x, body.position.z])
		var record: Array = inputs.get(id, [Vector4.ZERO, false, 0, false, false])
		var fresh := Time.get_ticks_msec() - int(record[2]) < REMOTE_TIMEOUT
		var side := float(record[0].x) if fresh else 0.0
		var holding_use := fresh and record.size() > 4 and bool(record[4])
		var seen := checks_sight and _monster_can_see(spotter, body.position)
		native_rules.exchange("controls %d %.3f %d %.3f %d" % [id, side, int(holding_use), body.position.y, int(seen)])
		if _player(id)[2] == 0 and fresh:
			throttle = roundi(record[0].y)
			steering = side
			brake = record[1]
	native_rules.exchange("tick %.5f %s %.4f %s %s" % [delta, throttle, steering, int(brake), " ".join(points)])
	var old := state
	var snapshot: String = native_rules.exchange("state")
	_apply_snapshot(JSON.parse_string(snapshot))
	for id in actors:
		var before: Array = old.players.get(str(id), [])
		var player := _player(id)
		if not before.is_empty() and int(player[6]) > 0 and player[5] > before[5]:
			actors[id][0].position = Mountain.SPAWN if state.stage == 1 else Mountain.SAFE_SPAWN
			actors[id][0].velocity = Vector3.ZERO
	var poses := {}
	for id in actors:
		var body: CharacterBody3D = actors[id][0]
		poses[id] = [body.position, body.rotation.y]
	step += 1
	if roster.size() > 1:
		if state.stage >= 7:
			_important_snapshot.rpc(step, snapshot, poses)
		else:
			var packet := snapshot.to_utf8_buffer().compress(FileAccess.COMPRESSION_DEFLATE)
			_receive_snapshot.rpc(step, packet, poses)


func _monster_can_see(monster_at: Vector3, at: Vector3) -> bool:
	var gap := Vector2(monster_at.x - at.x, monster_at.z - at.z).length()
	if gap > float(mountain.route_layout.get("monster_sight", 18.0)):
		return false
	var space := get_world_3d().direct_space_state
	var eye_line := PhysicsRayQueryParameters3D.create(monster_at + Vector3.UP * 1.70, at + Vector3.UP * 1.36, 1)
	var body_line := PhysicsRayQueryParameters3D.create(monster_at + Vector3.UP * 0.75, at + Vector3.UP * 0.75, 1)
	return space.intersect_ray(eye_line).is_empty() and space.intersect_ray(body_line).is_empty()


@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_snapshot(serial: int, packet: PackedByteArray, poses: Dictionary) -> void:
	var snapshot := packet.decompress_dynamic(MAX_SNAPSHOT_BYTES, FileAccess.COMPRESSION_DEFLATE)
	if not snapshot.is_empty():
		_sync(serial, snapshot.get_string_from_utf8(), poses)


@rpc("authority", "call_remote", "reliable")
func _important_snapshot(serial: int, snapshot: String, poses: Dictionary) -> void:
	_sync(serial, snapshot, poses)


func _sync(serial: int, snapshot: String, poses: Dictionary) -> void:
	if not started or serial <= latest_step:
		return
	latest_step = serial
	net_poses = poses
	_apply_snapshot(JSON.parse_string(snapshot))


func _process(delta: float) -> void:
	time += delta
	if not started or not actors.has(local_id):
		return
	var stage := int(state.stage)
	orbit_zoom = lerpf(orbit_zoom, orbit_zoom_target, 1.0 - exp(-delta * 13.0))
	var player := _player(local_id)
	var spectating := int(player[6]) == 0 and stage < 7
	var body: CharacterBody3D = actors[local_id][0]
	var seated := int(player[2]) >= 0 and stage < 6
	var attack: Array = state.car_attack
	var victim := int(attack[0])
	var capture := float(attack[2])
	var being_taken := victim == local_id and capture >= 0.0
	var pounce: Array = state.pounce
	var pinned := int(pounce[0]) == local_id
	pounce_fill.visible = pinned
	crew_voice.listen(_input_active() and int(state.map_reader) == local_id and player[2] > 0
		and _driver_id() != 0 and Input.is_physical_key_pressed(KEY_V))
	ui.voice_label.text = "ШТУРМАН  /  ГОЛОС" if Time.get_ticks_msec() - int(crew_voice.last_packet) < 360 else "РАЦИЯ   /   T"
	var active_view: Vector3 = console.camera.global_position if console.visible and console.feed_panel.visible else camera.position
	mountain.animate(delta, state, active_view, false)
	var creature_at: Vector3 = mountain.creature.position
	var pounce_phase: float = mountain.pounce_visual_time
	var near_window := creature_at.z >= 9.0 and creature_at.z < 13.7 and (
		absf(creature_at.x + 7.5) < 2.2 or absf(creature_at.x) < 2.2 or absf(creature_at.x - 6.75) < 2.2)
	var monster_step: int = mountain.creature.step_contact if mountain.creature.visible else -1
	var monster_foot: Vector3 = mountain.creature.foot_point(monster_step) if monster_step >= 0 else creature_at
	encounter_audio.update_bigfoot(delta, creature_at, monster_foot, monster_step, bool(state.monster_run),
		mountain.creature.visible, near_window)
	gate_raid.show_raid(float(state.gate_scene) if stage < 6 else -1.0, mountain.creature.position)
	if gate_raid.visible:
		var night := Mountain.night_progress(float(state.elapsed))
		Mountain.apply_night_lighting(gate_raid.camera.environment, night, mountain._under_roof(gate_raid.camera.position), bool(state.powered))
	truck_shake = move_toward(truck_shake, 0.0, delta * 1.25)
	mountain.show_car_interior(seated and not third_person and not being_taken, int(player[2]) == 0)
	mountain.show_pilot_view(stage == 6 and not third_person and not spectating)
	if seated:
		var seat := Mountain.seat_offset(int(player[2]))
		var vibration := 0.007 * sin(time * 19.0) * clampf(absf(state.speed) / 6.0, 0.0, 1.0)
		var shake := truck_shake * truck_shake
		var orient: Basis = mountain.chassis.global_basis.orthonormalized() * Basis.from_euler(Vector3(pitch + sin(time * 39) * shake * 0.12,
			yaw + PI + cos(time * 27) * shake * 0.08, sin(time * 35) * shake * 0.10))
		if third_person:
			_orbit_camera(mountain.car.position + Vector3.UP * 1.66 * mountain.vehicle_scale, orient, 5.7)
		else:
			camera.global_position = mountain.chassis.to_global(seat + Vector3(0, 0.72 + vibration, 0.07))
			camera.global_basis = orient
	else:
		_walk_camera(body, delta)
	if stage >= 6 and int(state.ending) != 6:
		var pilot: Transform3D = mountain.cockpit.global_transform
		var orient := pilot.basis * Basis.from_euler(Vector3(pitch, yaw, sin(time * 2.3) * (0.035 if state.flight_attack else 0.010)))
		if third_person:
			_orbit_camera(mountain.plane.position + Vector3.UP * 2.65, orient, 10.5)
		else:
			camera.global_position = pilot.origin
			camera.global_basis = orient
	elif player[3] >= 0:
		camera.global_transform = mountain.closet_view(int(player[3]))
	elif third_person and not seated:
		_orbit_camera(body.position + Vector3.UP * 1.54, camera.basis, 3.35, Vector2(0.84, 0.38))
	if spectating:
		_observe_survivor(stage)
	else:
		ui.update_spectator(false)
	var eye_target: Vector3 = mountain.car.position if seated else body.position
	var danger := 0.0
	if mountain.creature.visible and not spectating:
		danger = 1.0 - smoothstep(1.25, 8.8, eye_target.distance_to(creature_at))
		if player[3] >= 0:
			danger *= 0.42
	adrenaline = lerpf(adrenaline, danger, 1.0 - exp(-delta * (5.0 if danger > adrenaline else 1.5)))
	if being_taken:
		_show_car_capture(capture, float(attack[1]))
	elif pinned:
		_show_pounce(body, pounce_phase, delta)
	elif adrenaline > 0.001 and not spectating:
		camera.rotate_object_local(Vector3.RIGHT, sin(time * 17.0) * adrenaline * 0.020)
		camera.rotate_object_local(Vector3.FORWARD, sin(time * 26.0) * adrenaline * 0.019)
		camera.position += camera.global_basis.x * sin(time * 21.0) * adrenaline * 0.018
	pounce_fade = move_toward(pounce_fade, 0.0, delta * 3.8)
	if not being_taken and not pinned and pounce_fade > 0.0:
		ui.capture_shade.color = Color(0.013, 0.014, 0.018, pounce_fade)
	ui.capture_shade.visible = being_taken or pinned or pounce_fade > 0.0
	if stage < 7:
		ui.hud.visible = not being_taken and not pinned and not spectating
		ui.vitals_panel.visible = not being_taken and not pinned
	var walking: bool = stage > 0 and stage < 6 and not spectating and not seated and not pinned and player[3] < 0 and not player[4]
	house_shake = move_toward(house_shake, 0.0, delta * 3.8)
	if not spectating and not being_taken and not pinned and house_shake > 0.0:
		camera.rotate_object_local(Vector3.FORWARD, sin(time * 44.0) * house_shake * 0.033)
		camera.rotate_object_local(Vector3.RIGHT, cos(time * 35.0) * house_shake * 0.023)
	hands.visible = walking and not third_person
	hands.position = Vector3(head_offset.x * -0.85, -head_offset.y * 0.80, 0)
	hands.rotation.z = head_roll * -0.48
	var step_weight := minf(Vector2(body.velocity.x, body.velocity.z).length() / 5.85, 1.0) if body.is_on_floor() else 0.0
	hands.rotation.x = sin(gait_phase) * step_weight * 0.052
	hands.position.z = cos(gait_phase) * step_weight * 0.022
	var crowbar_owner := int(state.crowbar[0])
	var pry: Array = state.prying
	var prying := int(pry[0]) >= 0
	var pull := Mountain.pry_pull(float(pry[1])) if prying else 0.0
	_animate_prying(delta, walking, prying and crowbar_owner == local_id, pull, step_weight)
	flashlight.visible = use_light and walking
	flashlight.global_position = body.position + Vector3.UP * 1.5 + camera.global_basis.x * 0.22
	hand_crowbar.visible = crowbar_owner == local_id and int(player[1]) < 0 and _carried_body(local_id) == 0
	for id in actors:
		var teammate := _player(id)
		var model: Node3D = actors[id][1]
		var in_seat := int(teammate[2]) >= 0
		var bearing_body := _carried_body(id) != 0
		var falling := smoothstep(0.31, 0.56, pounce_phase) if int(pounce[0]) == id else 0.0
		model.visible = int(teammate[6]) > 0 and (id != local_id or third_person) and stage < 6 and ((seated and in_seat and not third_person) or (not in_seat and teammate[3] < 0 and not teammate[4]))
		model.scale = Vector3.ONE * (0.50 if in_seat else 1.0)
		model.position = Vector3(0.0, -0.22 if in_seat else 0.0, 0.0)
		model.rotation = Vector3(-float(state.truck_motion.pitch) - float(state.truck_motion.rear_pitch), 0.0, -float(state.truck_motion.roll)) if in_seat else Vector3.ZERO
		if falling > 0.0:
			model.position += Vector3(0, 0.17, 0.13) * falling
			model.rotation = Vector3(-1.39, 0.10, 0.22) * falling
			if id == local_id:
				model.hide()
		if id == victim and capture >= 0.72:
			model.visible = (id != local_id or capture < 1.68) and capture < 2.75
			model.scale = Vector3.ONE * lerpf(0.55, 0.91, smoothstep(0.72, 1.55, capture))
			var from: Vector3 = mountain.chassis.to_global(Mountain.seat_offset(int(teammate[2])))
			var held: Vector3 = mountain.creature.to_global(Vector3(0.0, 0.66 + sin(time * 18.0) * 0.026, -0.72))
			model.global_position = from.lerp(held, smoothstep(0.72, 1.50, capture))
			model.rotation.x = -0.28 + sin(time * 21.0) * 0.13
			model.rotation.z = float(attack[1]) * 0.24
		if model.visible:
			var tool: Node3D = model.get_meta("crowbar")
			tool.visible = id == crowbar_owner and not in_seat and int(teammate[1]) < 0 and not bearing_body
			var actor: CharacterBody3D = actors[id][0]
			var previous_at: Vector3 = model.get_meta("last_position", actor.position)
			var velocity := (actor.position - previous_at) / maxf(delta, 0.001)
			var grounded: bool = actor.is_on_floor() or (id != local_id and absf(velocity.y) < 1.35)
			velocity = actor.basis.inverse() * Vector3(velocity.x, 0.0, velocity.z).limit_length(6.7)
			var local_cycle := gait_phase / TAU if id == local_id and walking else -1.0
			model.pose(delta, velocity, grounded, in_seat, bearing_body, tool.visible, pull if prying else -1.0, falling, local_cycle)
			if id != local_id and int(model.step_side) >= 0 and falling <= 0.01:
				var foot_at: Vector3 = model.boots[int(model.step_side)].global_position
				encounter_audio.play_player_step(foot_at, mountain._under_roof(foot_at), minf(velocity.length() / 5.85, 1.0))
			model.set_meta("last_position", actor.position)
	_update_corpses(stage)
	if stage < 7 and not spectating:
		ui.route_sheet.track(mountain.car.position if seated else body.position, mountain.car.global_basis.z if seated else -camera.global_basis.z)
		ui.update_game(state, player, "" if pinned else _use_prompt(player), delta, mountain._under_roof(body.position))
		if console.visible:
			console.update_gate(ui.gate_summary(state))
	_update_audio(delta, player)


func _update_corpses(stage: int) -> void:
	var bodies: Dictionary = state.rescue.bodies
	for key in corpses.keys():
		if not bodies.has(key) or stage >= 6:
			corpses[key].queue_free()
			corpses.erase(key)
	if stage >= 6:
		return
	for key in bodies:
		var data: Array = bodies[key]
		var id := int(key)
		if not corpses.has(key):
			var model: Node3D = mountain.avatar(self, int(skins.get(id, 0)), "")
			var limbs: Array = model.get_meta("limbs")
			limbs[0].rotation.x = -0.10
			limbs[2].rotation.x = 0.21
			limbs[1].rotation.z = -0.36
			limbs[3].rotation.z = 0.32
			corpses[key] = model
		var corpse: Node3D = corpses[key]
		var carrier := int(data[0])
		if carrier != 0 and actors.has(carrier):
			var carrier_body: CharacterBody3D = actors[carrier][0]
			var stride := clampf(carrier_body.velocity.length() / 2.75, 0.0, 1.0)
			var offset := Vector3(-0.82, 1.31 + sin(time * 8.0) * stride * 0.045, 0.27)
			var pose := Basis(Vector3.FORWARD, 1.42) * Basis(Vector3.UP, -1.30)
			corpse.global_transform = carrier_body.global_transform * Transform3D(pose, offset)
			corpse.visible = carrier != local_id or third_person or int(_player(local_id)[6]) == 0
		else:
			corpse.position = Vector3(data[1], data[2] + 0.21, data[3] - 0.75)
			corpse.rotation = Vector3(PI / 2.0, 0, 0.06)
			corpse.visible = true


func _prying_feedback(previous: Dictionary, next: Dictionary) -> void:
	var before: Array = previous.get("prying", [-1, 0.0])
	var pry: Array = next.prying
	var door := int(pry[0])
	var ours := int(next.crowbar[0]) == local_id
	if door >= 0:
		var old_pull := floori(float(before[1]) * 3.0) if int(before[0]) == door else -1
		var new_pull := floori(float(pry[1]) * 3.0)
		if old_pull != new_pull:
			encounter_audio.play_pry_strain(mountain.targets[100 + door][0], new_pull)
			if ours:
				pry_kick = 0.30 + new_pull * 0.21
				if old_pull < 0:
					encounter_audio.start_pry_effort()
	var broken := int(next.broken_barricade[0])
	var broke_board: bool = broken >= 0 and mountain.door_boarded(previous, broken) and not mountain.door_boarded(next, broken)
	if ours and broke_board:
		pry_kick = 1.0
		pry_adrenaline = 1.0
		ui.notify("Доски сорваны. Дверь можно открыть.")
	elif door < 0 and int(before[0]) >= 0 and int(previous.crowbar[0]) == local_id:
		encounter_audio.stop_pry_effort()


func _animate_prying(delta: float, walking: bool, active: bool, pull: float, pace: float) -> void:
	active = active and walking
	var effort := 0.68 + pull * 0.32 if active else 0.0
	pry_adrenaline = lerpf(pry_adrenaline, effort, 1.0 - exp(-delta * (6.0 if active else 2.8)))
	var recoil := pry_kick
	pry_kick *= exp(-delta * 10.0)
	var right: Node3D = hand_crowbar.get_parent()
	var left := hands.get_child(0) as Node3D
	var arm_blend := minf(delta * 18.0, 1.0)
	var swing := sin(gait_phase) * pace if walking else 0.0
	right.rotation.x = lerpf(right.rotation.x, 0.32 + pull * 0.48 - recoil * 0.49 if active else swing * 0.15 - recoil * 0.32, arm_blend)
	left.rotation.x = lerpf(left.rotation.x, 0.08 if active else -swing * 0.21, arm_blend)
	var reach := 0.048 if int(state.crowbar[0]) == local_id else 0.081
	right.position = right.position.lerp(Vector3(0.28 - pull * 0.08, -0.19, -0.43) if active else Vector3(0.32, -0.22 - swing * 0.022, -0.38 - swing * reach), arm_blend)
	left.position = left.position.lerp(Vector3(0.10, -0.20 + pull * 0.07, -0.48) if active else Vector3(-0.32, -0.22 + swing * 0.025, -0.38 + swing * 0.086), arm_blend)
	left.rotation.y = lerpf(left.rotation.y, -0.40 if active else 0.0, arm_blend)
	if not walking or (pry_adrenaline < 0.005 and recoil < 0.005):
		return
	var angle_scale := 0.68 if third_person else 1.0
	var tension := pull * 0.035 if active else 0.0
	camera.rotate_object_local(Vector3.RIGHT, (tension - recoil * 0.086 + sin(time * 34.0) * pry_adrenaline * 0.024) * angle_scale)
	camera.rotate_object_local(Vector3.FORWARD, (tension + sin(time * 43.0) * pry_adrenaline * 0.027 + recoil * 0.035) * angle_scale)
	if not third_person:
		camera.position += camera.global_basis.z * (recoil * 0.066 - tension) + Vector3.UP * sin(time * 24.0) * pry_adrenaline * 0.013


func _observable_players() -> Array[int]:
	var living: Array[int] = []
	for id in roster:
		if actors.has(id) and int(_player(id)[6]) > 0:
			living.append(int(id))
	return living


func _observe_survivor(stage: int) -> void:
	var living := _observable_players()
	if living.is_empty():
		return
	if spectator_target not in living:
		spectator_target = living[0]
	var watched := _player(spectator_target)
	ui.update_spectator(true, str(roster[spectator_target]), watched, living.size() > 1, stage < 6 and state.rescue.bodies.has(str(local_id)))
	if stage == 6 or bool(watched[4]):
		var basis: Basis = mountain.cockpit.global_basis * Basis.from_euler(Vector3(-0.22, 0.26, 0))
		_orbit_camera(mountain.plane.position + Vector3.UP * 2.5, basis, 9.8)
	elif int(watched[2]) >= 0:
		var basis: Basis = Basis.from_euler(Vector3(-0.24, float(state.car[2]) + PI + 0.20, 0))
		_orbit_camera(mountain.car.position + Vector3.UP * 1.7, basis, 5.4)
	elif int(watched[3]) >= 0:
		camera.global_transform = mountain.closet_view(int(watched[3]))
	else:
		var observed: CharacterBody3D = actors[spectator_target][0]
		var basis := Basis.from_euler(Vector3(-0.22, observed.rotation.y, 0))
		_orbit_camera(observed.position + Vector3.UP * 1.46, basis, 3.25, Vector2(0.53, 0.31))


func _pounce_feedback(previous: Array, attack: Array) -> void:
	var target := int(attack[0])
	var phase := float(attack[1])
	if target != 0 and target != int(previous[0]):
		encounter_audio.play_capture(mountain.creature.position + Vector3.UP, 1.13)
		if target == local_id:
			_close_console()
			ui.pause(false)
			ui.equipment.close()
			ui.route_sheet.hide()
			if ui.chat_wrap.visible:
				ui.close_radio()
	if target != 0 and phase >= 0.46 and float(previous[1]) < 0.46:
		var at: Vector3 = mountain._ground_position(Vector2(attack[2], attack[3]), 0.28)
		encounter_audio.play_pounce_impact(at)
	if target == 0 and int(previous[0]) == local_id:
		pounce_fade = 0.92


func _show_pounce(body: CharacterBody3D, phase: float, delta: float) -> void:
	var victim_at := body.global_position
	var head_at: Vector3 = mountain.creature.face_point()
	var back: Vector3 = victim_at - mountain.creature.global_position
	var away := Vector3(back.x, 0.0, back.z).normalized()
	if away.is_zero_approx():
		away = body.global_basis.z
	var turn := smoothstep(0.015, 0.25, phase)
	var fall := smoothstep(0.30, 0.58, phase)
	var eye := victim_at + Vector3.UP * lerpf(1.57, 0.44, fall) + away * fall * 0.31
	eye += away * maxf(0.0, 0.71 - (eye - head_at).dot(away)) * fall
	var target := head_at.lerp(victim_at + Vector3.UP * 1.15, (1.0 - turn) * 0.12)
	var framing := Transform3D(Basis.IDENTITY, eye).looking_at(target)
	camera.global_transform = camera.global_transform.interpolate_with(framing, maxf(turn, fall))
	var hit := exp(-pow((phase - 0.47) * 13.0, 2.0))
	camera.rotate_object_local(Vector3.FORWARD, fall * -0.38 + sin(time * 61.0) * hit * 0.16)
	camera.rotate_object_local(Vector3.RIGHT, hit * 0.13 + sin(time * 32.0) * fall * 0.018)
	camera.fov = lerpf(camera.fov, lerpf(80.0, 62.0, fall), 1.0 - exp(-delta * 10.0))
	pounce_fill.light_energy = lerpf(0.18, 0.67, fall)
	ui.capture_shade.color = Color(0.019, 0.014, 0.017, hit * 0.20 + smoothstep(0.92, 1.18, phase) * 0.76)


func _show_car_capture(phase: float, side: float) -> void:
	var grip := smoothstep(0.70, 1.63, phase)
	var bite := exp(-pow((phase - 1.93) * 10.0, 2.0)) + exp(-pow((phase - 2.39) * 12.0, 2.0))
	var jaw: Vector3 = mountain.creature.jaw.global_position
	if phase < 1.68:
		var door: Vector3 = mountain.chassis.to_global(Vector3(side * 0.93, 1.10, 0.42))
		camera.global_position = mountain.chassis.to_global(Vector3(side * 3.97, 1.74, -2.99 - 0.32 * grip))
		camera.look_at(door.lerp(jaw, 0.37 + 0.18 * grip))
	else:
		var toward_captive: Vector3 = -mountain.creature.global_basis.z.normalized()
		var side_step: Vector3 = mountain.creature.global_basis.x.normalized() * side * 0.14
		camera.global_position = jaw + toward_captive * (1.18 - 0.29 * bite) + Vector3.UP * 0.12 + side_step
		camera.look_at(jaw + Vector3.UP * 0.16)
	var shake := 0.013 + 0.052 * grip + 0.10 * bite
	camera.rotate_object_local(Vector3.RIGHT, shake * sin(time * 41.0))
	camera.rotate_object_local(Vector3.FORWARD, shake * sin(time * 33.0 + 0.7))
	camera.global_position += camera.global_basis.x * shake * sin(time * 47.0)
	var cover := smoothstep(2.30, 3.13, phase)
	ui.capture_shade.color = Color(lerpf(0.20, 0.017, cover), 0.009, 0.013, clampf(0.10 * grip + 0.40 * bite + cover, 0.0, 1.0))


func _walk_camera(body: CharacterBody3D, delta: float) -> void:
	var planar := Vector3(body.velocity.x, 0, body.velocity.z)
	var speed := planar.length()
	var stride := clampf(speed / 4.2, 0.0, 1.35) if body.is_on_floor() else 0.0
	var previous_foot := floori(gait_phase / PI)
	if stride > 0.0:
		gait_phase = fposmod(gait_phase + speed * delta * TAU / SurvivorRig.stride_length(speed), TAU)
	landing_dip = move_toward(landing_dip, 0.0, delta * 0.43)
	var basis_right := Vector3(cos(yaw), 0, -sin(yaw))
	var foot := floori(gait_phase / PI)
	if previous_foot != foot and speed > 0.6:
		var foot_at := body.position + basis_right * (float(foot * 2 - 1) * 0.16) + Vector3.UP * 0.08
		encounter_audio.play_player_step(foot_at, mountain._under_roof(foot_at), minf(speed / 5.85, 1.0))
	var travel_sway := cos(gait_phase) * 0.033 * stride
	var heel_load := exp(-pow(fposmod(gait_phase / PI, 1.0) / 0.16, 2.0))
	var vertical := (sin(gait_phase * 2.0) * 0.024 - heel_load * 0.025) * stride - landing_dip
	head_offset = head_offset.lerp(basis_right * travel_sway + Vector3.UP * vertical, minf(delta * 13.0, 1.0))
	var roll := -planar.dot(basis_right) * 0.004 + sin(gait_phase) * 0.012 * stride
	head_roll = lerpf(head_roll, roll, minf(delta * 9.0, 1.0))
	camera.position = body.position + Vector3.UP * 1.56 + head_offset
	camera.rotation = Vector3(pitch + 0.006 * cos(gait_phase) * stride, yaw, head_roll)
	camera.fov = lerpf(camera.fov, 77.0 + maxf(stride - 0.92, 0.0) * 9.0, minf(delta * 7.0, 1.0))


func _orbit_camera(anchor: Vector3, orientation: Basis, distance: float, shoulder := Vector2.ZERO) -> void:
	var motion := orientation.z * distance * orbit_zoom + orientation.x * shoulder.x + orientation.y * shoulder.y
	var space := get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = orbit_probe
	probe.transform = Transform3D(Basis.IDENTITY, anchor)
	probe.motion = motion
	probe.collision_mask = 1
	var clearance := space.cast_motion(probe)
	var fraction := float(clearance[0]) if clearance.size() > 0 else 1.0
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(anchor, anchor + motion, 1))
	if not wall.is_empty():
		fraction = minf(fraction, maxf(0.0, anchor.distance_to(wall.position) - orbit_probe.radius) / motion.length())
	camera.global_position = anchor + motion * fraction
	camera.global_basis = orientation
	if not shoulder.is_zero_approx():
		camera.look_at(anchor - orientation.z * 6.0)


func _update_audio(delta: float, player: Array) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var outdoors: bool = camera.position.z > 10 or state.stage >= 6
	wind.volume_db = lerpf(wind.volume_db, -11.0 if outdoors else -22.0, minf(delta * 3, 1))
	var running: bool = state.stage >= 6 or absf(state.speed) > 0.25 or player[2] >= 0
	if running and not motor.playing:
		motor.play()
	elif not running and motor.playing:
		motor.stop()
	motor.pitch_scale = 0.78 + float(state.aircraft[3]) * 0.027 if state.stage >= 6 else 0.77 + absf(state.speed) * 0.039
	motor.volume_db = -13.0 if state.stage >= 6 or player[2] >= 0 else -29.0


func _play_cue() -> void:
	if DisplayServer.get_name() != "headless":
		cue.play()


func _use_prompt(player: Array) -> String:
	focus = -1
	if state.stage == 6:
		if float(state.recovery[0]) >= 0.0:
			if int(state.alive) == 1:
				return "A / D   Выдержать курс     Удерживать E   Запустить турбины"
			if int(state.recovery[4]) == local_id:
				return "A / D   Выдержать курс"
			return "Удерживать E   Запустить турбины"
		return "ЛКМ   Единственный выстрел" if state.flight_attack else ""
	if player[3] >= 0:
		return "E   Выйти из укрытия"
	if player[4]:
		return "E   Сойти с борта"
	if player[2] >= 0:
		if int(state.car_attack[0]) == local_id:
			return ""
		if state.truck_motion.active:
			return "Машина в воздухе" if state.truck_motion.airborne else "Машину заносит"
		if player[2] == 0:
			var controls := "WASD   Руль и педали    Пробел   Тормоз    H   Фары"
			if Vector2(state.car[0] - 18.4, state.car[1] - 10.0).length() <= 25.0:
				controls += "    K   Ворота"
			return controls + "    M   Карта" if int(state.map_reader) == local_id else controls
		if int(state.map_reader) == local_id:
			return "M   Карта    V   Говорить    T   Текст    E   Выйти"
		return "E   Выйти"
	if int(state.crowbar[0]) == local_id and int(state.prying[0]) >= 0:
		return "Удерживайте E   Срываем доски   %d%%" % roundi(float(state.prying[1]) * 100.0)
	var direction := -camera.global_basis.z
	var origin: Vector3 = actors[local_id][0].position + Vector3.UP * 1.56
	var sight := camera.global_position if third_person else origin
	var best := 0.0
	for id in mountain.targets:
		if not mountain.available(id, state):
			continue
		var at: Vector3 = mountain.targets[id][0]
		var offset := at - origin
		var distance := offset.length()
		var alignment := direction.dot((at - sight).normalized())
		var score := alignment - distance * 0.082
		if distance > MAX_DISTANCE or alignment < 0.87 or score < best or not _clear_view(origin, at):
			continue
		best = score
		focus = id
	var carrying := _carried_body(local_id)
	if carrying == 0:
		for key in state.rescue.bodies:
			var corpse: Array = state.rescue.bodies[key]
			if int(corpse[0]) != 0 or absf(float(corpse[2]) - (origin.y - 1.56)) > 1.05:
				continue
			var at := Vector3(corpse[1], corpse[2] + 0.27, corpse[3])
			var distance := origin.distance_to(at)
			var alignment := direction.dot((at - sight).normalized())
			var score := alignment - distance * 0.082
			if distance <= MAX_DISTANCE and alignment >= 0.84 and score >= best and _clear_view(origin, at):
				best = score
				focus = BODY_TARGET_BASE + int(key)
	if focus >= BODY_TARGET_BASE:
		var name := str(roster.get(focus - BODY_TARGET_BASE, "Товарищ"))
		return "%s   •   E Нести   •   %s" % [name, "X Оживить" if _medkit_count(local_id) > 0 else "Для спасения нужна аптечка"]
	if focus >= 100 and focus < 100 + mountain.room_doors.size() and mountain.door_boarded(state, focus - 100):
		if int(state.crowbar[0]) != local_id:
			return "Заколочено • Нужен лом"
		if carrying != 0:
			return "G   Положить товарища, чтобы взяться за лом"
		if int(player[1]) >= 0:
			return "G   Положить груз, чтобы взяться за лом"
		return "Удерживайте E   Сорвать доски ломом"
	if focus >= 0:
		return "E   " + str(mountain.targets[focus][1])
	return "G   Положить товарища на землю" if carrying != 0 else ""


func _clear_view(from: Vector3, to: Vector3) -> bool:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	return hit.is_empty() or hit.position.distance_to(to) < 0.23


func _input(event: InputEvent) -> void:
	if not started or not console.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_B:
		_close_console()
	elif event.physical_keycode == KEY_K and console.feed_panel.visible:
		console.gate_requested.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not started or state.stage >= 7:
		return
	if event.is_action_pressed("ui_cancel"):
		if console.visible:
			_close_console()
		elif ui.equipment.visible:
			_set_equipment(false)
		elif ui.chat_wrap.visible:
			ui.close_radio()
		elif ui.route_sheet.visible:
			ui.route_sheet.hide()
		elif ui.journal.visible:
			ui.journal.hide()
		else:
			ui.pause(not ui.pause_panel.visible)
		get_viewport().set_input_as_handled()
		return
	var key := 0
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode
	if int(_player(local_id)[6]) == 0:
		if key in [KEY_LEFT, KEY_RIGHT] and not ui.pause_panel.visible:
			var living := _observable_players()
			if not living.is_empty():
				var direction := -1 if key == KEY_LEFT else 1
				spectator_target = living[posmod(living.find(spectator_target) + direction, living.size())]
			get_viewport().set_input_as_handled()
		return
	if key == KEY_Q and (ui.equipment.visible or (_input_active() and not state.flight_attack)):
		_set_equipment(not ui.equipment.visible)
		get_viewport().set_input_as_handled()
		return
	if ui.equipment.visible and key in [KEY_M, KEY_T]:
		_set_equipment(false)
	if not _input_active() and not (ui.equipment.visible and key in [KEY_F, KEY_G]):
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if Time.get_ticks_msec() >= ignore_mouse_until and _player(local_id)[3] < 0:
			yaw = wrapf(yaw - event.screen_relative.x * 0.00235, -PI, PI)
			pitch = clampf(pitch - event.screen_relative.y * 0.00235, -1.28, 1.28)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and state.flight_attack:
		_submit_use(SHOT)
	elif event is InputEventMouseButton and event.pressed and third_person and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var direction := -1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
		var turns := clampf(event.factor, 0.1, 4.0) if event.factor > 0 else 1.0
		orbit_zoom_target = clampf(orbit_zoom_target * pow(1.18, direction * turns), 0.53, 2.15)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_E:
				var player := _player(local_id)
				if player[2] >= 0 and state.truck_motion.active:
					return
				if state.stage < 6 and (player[2] >= 0 or player[3] >= 0 or player[4]):
					_submit_use(LEAVE)
				elif focus >= 0:
					_submit_use(focus)
			KEY_F:
				use_light = not use_light
				if ui.equipment.visible:
					_update_equipment(_player(local_id))
			KEY_C:
				if not state.flight_attack:
					third_person = not third_person
			KEY_H:
				if _player(local_id)[2] == 0:
					_submit_use(HEADLIGHTS)
			KEY_J:
				if state.stage < 6:
					ui.journal.visible = not ui.journal.visible
			KEY_B:
				if state.stage >= 2 and state.stage <= 5:
					var eye: Vector3 = actors[local_id][0].position + Vector3.UP * 1.56
					if eye.distance_to(Mountain.TERMINAL_POINT) <= MAX_DISTANCE + 0.45:
						_submit_use(TERMINAL)
					else:
						ui.notify("Камеры доступны у компьютера на втором этаже.")
			KEY_K:
				if state.stage >= 4 and state.stage <= 5:
					if _player(local_id)[2] == 0:
						_submit_use(52)
					elif focus in [50, 51]:
						_submit_use(focus)
			KEY_M:
				if int(state.map_reader) == local_id:
					ui.route_sheet.visible = not ui.route_sheet.visible
				elif _player(local_id)[2] == 0 and _player(int(state.map_reader))[2] > 0:
					ui.notify("Маршрут читает пассажир. Слушайте штурмана по рации.")
				else:
					ui.notify("Найдите карту в доме или спросите, у кого она.")
			KEY_1, KEY_2, KEY_3, KEY_4:
				if ui.route_sheet.visible and int(state.map_reader) == local_id and _player(local_id)[2] > 0:
					_send_radio(ROUTE_CALLS[event.physical_keycode - KEY_1])
			KEY_G:
				if _carried_body(local_id) != 0:
					_submit_use(DROP_BODY)
				elif _player(local_id)[1] >= 0:
					_submit_use(DROP)
				elif int(state.crowbar[0]) == local_id:
					_submit_use(DROP_CROWBAR)
			KEY_X:
				if focus >= BODY_TARGET_BASE:
					_submit_use(REVIVE_TARGET_BASE + focus - BODY_TARGET_BASE)
			KEY_R:
				if state.stage >= 2 and state.stage <= 5 and not state.peaceful:
					_submit_use(RADIO_DECOY)
			KEY_T:
				ui.edit_radio()


func _set_equipment(active: bool) -> void:
	if active:
		ui.route_sheet.hide()
		ui.journal.hide()
		_update_equipment(_player(local_id))
		ui.equipment.open()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		ui.equipment.close()
		ui._capture_mouse()


func _update_equipment(player: Array) -> void:
	var map_state := "Предстоит найти в доме"
	if int(state.map_reader) == local_id:
		map_state = "У вас"
	elif int(state.map_owner) == local_id:
		map_state = "В сумке"
	elif int(state.map_owner) != 0:
		map_state = "У штурмана" if player[2] == 0 and _player(int(state.map_reader))[2] > 0 else "У другого игрока"
	var load := str(Mountain.PART_NAMES[int(player[1])]) if player[1] >= 0 else "Свободно"
	if int(state.crowbar[0]) == local_id:
		load = "Лом" if player[1] < 0 else load + "\nЛом в сумке"
	if _carried_body(local_id) != 0:
		load = "Товарищ на спине"
	var kits := _medkit_count(local_id)
	if kits > 0:
		load += "\nАптечки %d" % kits
	ui.equipment.update_slots(use_light, player[2] > 0 and int(state.map_reader) == local_id, map_state, load)


func _submit_use(target: int) -> void:
	if hosting:
		_use(local_id, target, Vector2(yaw, pitch))
	else:
		_request_use.rpc_id(1, target, Vector2(yaw, pitch))


@rpc("any_peer", "call_remote", "reliable")
func _request_use(target: int, view: Vector2) -> void:
	if hosting:
		_use(multiplayer.get_remote_sender_id(), target, view)


func _use(id: int, target: int, view: Vector2) -> void:
	var stamp := Time.get_ticks_msec()
	if not started or not actors.has(id) or int(_player(id)[6]) == 0 or not view.is_finite() or stamp - int(last_use.get(id, -1000)) < 130:
		return
	last_use[id] = stamp
	var body: CharacterBody3D = actors[id][0]
	var player := _player(id)
	var previous_seat: int = player[2]
	var action := target
	var detail_id := 0
	var aim := view
	if target == RADIO_DECOY:
		action = 42
		detail_id = roundi(body.position.y * 1000.0)
	elif target == DROP:
		detail_id = roundi(body.position.y * 1000.0)
	elif target == DROP_BODY:
		action = 48
	elif target >= BODY_TARGET_BASE:
		var reviving := target >= REVIVE_TARGET_BASE
		detail_id = target - (REVIVE_TARGET_BASE if reviving else BODY_TARGET_BASE)
		var data: Array = state.rescue.bodies.get(str(detail_id), [])
		if data.is_empty() or int(data[0]) != 0:
			return
		var at := Vector3(data[1], data[2] + 0.27, data[3])
		var eye := body.position + Vector3.UP * 1.56
		if eye.distance_to(at) > MAX_DISTANCE + 0.30 or not _clear_view(eye, at):
			return
		action = 49 if reviving else 47
	elif target == DROP_CROWBAR:
		var floor_hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			body.position + Vector3.UP * 0.40, body.position - Vector3.UP * 2.0, 1))
		if floor_hit.is_empty() or floor_hit.normal.y < 0.60:
			return
		action = 45
		detail_id = roundi((floor_hit.position.y + 0.048) * 1000.0)
	elif target == 52 and player[2] == 0:
		action = 40
		detail_id = 2
	elif target == 54:
		var eye := body.position + Vector3.UP * 1.56
		if eye.distance_to(Mountain.TERMINAL_POINT) > MAX_DISTANCE + 0.45 or not _clear_view(eye, Mountain.TERMINAL_POINT):
			return
		action = 40
		detail_id = 3
	elif target not in [SHOT, LEAVE, DROP, HEADLIGHTS]:
		if not mountain.targets.has(target) or not mountain.available(target, state):
			return
		var spec: Array = mountain.targets[target]
		var eye := body.position + Vector3.UP * 1.56
		if eye.distance_to(spec[0]) > MAX_DISTANCE + 0.45 or not _clear_view(eye, spec[0]):
			return
		action = int(spec[2])
		detail_id = int(spec[3])
		if action == 34:
			if mountain._door_bit(state, detail_id) and _doorway_occupied(id, spec[0]):
				return
			var jamb: Node3D = mountain.room_doors[detail_id].get_parent()
			aim.x = jamb.to_local(eye).z
	var code := int(native_rules.exchange("use %s %s %s %.5f %.5f" % [id, action, detail_id, aim.x, aim.y]))
	var stage_before := int(state.stage)
	_refresh_rules()
	if previous_seat >= 0 and _player(id)[2] < 0:
		var side := 1.0 if previous_seat % 2 == 0 else -1.0
		var offset := Vector3(side * 1.43, 0.07, -0.22).rotated(Vector3.UP, float(state.car[2])) * float(mountain.vehicle_scale)
		var step_out: Vector3 = mountain.car_at(state) + offset
		step_out.y = mountain.terrain.height_at(Vector2(step_out.x, step_out.z)) + 0.085
		body.position = step_out
		body.velocity = Vector3.ZERO
	if id == local_id:
		_receive_feedback(code)
	else:
		_receive_feedback.rpc_id(id, code)
	if stage_before < 7 and int(state.stage) >= 7:
		_advance_world(0.0)


@rpc("authority", "call_remote", "reliable")
func _receive_feedback(code: int) -> void:
	if code == 38:
		return
	if code == 39 or code == 40:
		if not state.powered:
			return
		ui.route_sheet.hide()
		ui.journal.hide()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		console.open(code == 40, int(state.note))
		return
	if code == 41 and console.visible:
		console.wrong_pin()
		return
	if console.visible and code >= 44 and code <= 49:
		console.update_gate(ui.gate_summary(state))
	ui.feedback(code)


func _doorway_occupied(id: int, center: Vector3) -> bool:
	for teammate in actors:
		if int(_player(teammate)[6]) == 0:
			continue
		var eye: Vector3 = actors[teammate][0].position + Vector3.UP * 1.14
		if eye.distance_to(center) < 0.58:
			if id == local_id:
				ui.notify("Отойдите от проёма, чтобы закрыть дверь.")
			return true
	return false


func _close_console() -> void:
	console.close()
	if started and not ui.ending_panel.visible:
		ui._capture_mouse()


func _submit_pin(pin: String) -> void:
	if pin.length() != 4 or not pin.is_valid_int():
		console.wrong_pin()
		return
	if hosting:
		_verify_pin(local_id, pin.to_int())
	else:
		_request_pin.rpc_id(1, pin.to_int())


@rpc("any_peer", "call_remote", "reliable")
func _request_pin(pin: int) -> void:
	if hosting:
		_verify_pin(multiplayer.get_remote_sender_id(), pin)


func _verify_pin(id: int, pin: int) -> void:
	if not started or not actors.has(id) or int(_player(id)[6]) == 0 or not mountain.available(TERMINAL, state):
		return
	var stamp := Time.get_ticks_msec()
	if stamp - int(last_use.get(id, -1000)) < 250:
		return
	last_use[id] = stamp
	var eye: Vector3 = actors[id][0].position + Vector3.UP * 1.56
	if eye.distance_to(Mountain.TERMINAL_POINT) > MAX_DISTANCE + 0.30 or not _clear_view(eye, Mountain.TERMINAL_POINT):
		return
	var feedback := int(native_rules.exchange("use %s %s %s 0 0" % [id, TERMINAL_PIN, pin]))
	_refresh_rules()
	if id == local_id:
		_receive_feedback(feedback)
	else:
		_receive_feedback.rpc_id(id, feedback)


func _send_radio(message: String) -> void:
	if hosting:
		_publish_radio(local_id, message)
	else:
		_request_radio.rpc_id(1, message)


@rpc("any_peer", "call_remote", "reliable")
func _request_radio(message: String) -> void:
	if hosting:
		_publish_radio(multiplayer.get_remote_sender_id(), message)


func _publish_radio(id: int, message: String) -> void:
	var stamp := Time.get_ticks_msec()
	if not started or state.stage >= 7 or not roster.has(id) or int(_player(id)[6]) == 0 or stamp - int(last_radio.get(id, -2000)) < 750:
		return
	var clean := message.replace("\r", " ").replace("\n", " ").left(110).strip_edges()
	if clean.is_empty():
		return
	last_radio[id] = stamp
	_receive_radio(roster[id], clean)
	_receive_radio.rpc(roster[id], clean)


@rpc("authority", "call_remote", "reliable")
func _receive_radio(sender: String, message: String) -> void:
	_play_cue()
	ui.receive_radio(sender, message)


func _driver_id() -> int:
	for peer_id in roster:
		if _player(peer_id)[2] == 0:
			return peer_id
	return 0


func _submit_voice(packet: PackedByteArray) -> void:
	if hosting:
		_forward_voice(local_id, packet)
	else:
		_request_voice.rpc_id(1, packet)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _request_voice(packet: PackedByteArray) -> void:
	if hosting:
		_forward_voice(multiplayer.get_remote_sender_id(), packet)


func _forward_voice(sender: int, packet: PackedByteArray) -> void:
	if not started or packet.size() != CrewVoice.PACKET_SIZE or int(state.map_reader) != sender or _player(sender)[2] <= 0:
		return
	var driver := _driver_id()
	if driver == local_id:
		_receive_voice(packet)
	elif driver != 0:
		_receive_voice.rpc_id(driver, packet)


@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_voice(packet: PackedByteArray) -> void:
	if started and state.stage < 6 and _player(local_id)[2] == 0:
		crew_voice.receive(packet)
