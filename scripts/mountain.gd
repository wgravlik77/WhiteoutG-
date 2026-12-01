extends Node3D

const RAPTOR_SCENE := preload("res://assets/vehicles/ranger_raptor.glb")
const LAND_CRUISER_SCENE := preload("res://assets/vehicles/land_cruiser_200.glb")
const VEHICLE_NAMES := ["Ford Ranger Raptor", "Toyota Land Cruiser 200"]
const RAPTOR_WHEEL_RADIUS := 0.340
const AIRCRAFT_SCENE := preload("res://assets/vehicles/twin_prop_aircraft.glb")
const LOG_HOUSE_SCENE := preload("res://assets/buildings/siberian_log_house.glb")
const RidgeTerrain := preload("res://scripts/ridge_terrain.gd")
const BigfootRig := preload("res://scripts/bigfoot_rig.gd")
const BIGFOOT_SKIN := preload("res://assets/creatures/vinish_yeti.glb")
const SurvivorRig := preload("res://scripts/survivor_rig.gd")
const BIGFOOT_SCALE := 1.44

const SUPPLY_POINTS := [
	Vector3(-8.7, 0.69, 5.9), Vector3(8.8, 0.57, 6.1),
	Vector3(-9, 0.57, -34), Vector3(3, 0.57, -34),
	Vector3(-27, 0.57, -14.7), Vector3(-3, 0.55, -24),
]
const PART_POINTS := [
	Vector3(-6.1, 0.57, -4.3), Vector3(-9.9, 0.57, -14.3),
	Vector3(-26.1, 0.57, -24.9), Vector3(-20.2, 0.57, -15.4),
	Vector3(-27.5, 0.57, -4.2), Vector3(10.3, 0.57, -14.4),
	Vector3(3.9, 0.57, -23.8), Vector3(-4.0, 3.88, -33.7),
	Vector3(14.5, 0.57, -4.9), Vector3(17.8, 0.57, -5.0),
	Vector3(20.5, 0.57, -5.0), Vector3(1.65, 0.57, -7.2),
]
const MAP_POINT := Vector3(-21, 0.69, -24.55)
const NOTE_POINT := Vector3(-7.4, 4.0, -16.65)
const TERMINAL_POINT := Vector3(6.15, 4.66, -35.12)
const BREAKER_POINT := Vector3(8.88, 1.38, 12.68)
const SECURITY_FEEDS := [
	["Гараж", Vector3(23.1, 2.68, -4.6), Vector3(16.7, 0.95, 5.6)],
	["Главные сени", Vector3(10.1, 2.65, -1.0), Vector3(-7.3, 1.14, 0)],
	["Северное крыло", Vector3(-5.2, 2.67, -22.7), Vector3(-9.1, 1.05, -27)],
	["Лестница", Vector3(10.7, 5.8, -19.1), Vector3(7.8, 2.5, -13.5)],
	["Горный серпантин", Vector3(-61.5, 4.4, 152.0), Vector3(-43.0, 1.0, 163.0)],
	["Аэродром", Vector3(31.4, 4.5, 310.1), Vector3(45.0, 1.8, 325.1)],
	["Передний двор и ворота", Vector3(25.45, 3.20, 16.75), Vector3(17.4, 1.30, 11.75)],
	["Окна и наружный щиток", Vector3(-11.5, 3.25, 14.4), Vector3(2.2, 1.80, 11.6)],
	["Задний двор", Vector3(13.0, 4.2, -40.0), Vector3(-8.0, 1.35, -44.0)],
]
const ROUTE_SIGNS := {
	4: "ПОДНОЖИЕ ХРЕБТА", 8: "НИЖНИЙ СЕРПАНТИН", 12: "СКАЛЬНЫЙ ПОВОРОТ",
	14: "ВЕТРЕНЫЙ ПЕРЕВАЛ", 19: "АЭРОДРОМ",
	21: "ЛЕСНОЙ ОБЪЕЗД", 27: "ДОРОГА ЛЕСНИКОВ", 32: "СЛУЖЕБНЫЙ ПОДЪЁМ",
}
const CLOSET_POINTS := [
	Vector3(-10.9, 0, -4.4), Vector3(-10.9, 0, 4.7),
	Vector3(-2.9, 0, 4.6), Vector3(5.2, 0, 4.7),
	Vector3(-2.9, 0, -4.4), Vector3(5.2, 0, -4.4),
	Vector3(23.75, 0, 0), Vector3(23.75, 0, 5.7),
]
const PART_NAMES := [
	"Двигатель", "Левое крыло", "Правое крыло", "Турбина",
	"Винт", "Руль высоты", "Хвостовая балка", "Топливный насос",
	"Аккумулятор", "Шасси", "Генератор", "Панель управления",
]
const AIRFIELD_Z := 319.0
const NIGHTFALL_SECONDS := 720.0
const PLANE_POINT := Vector3(41.7, 1.15, AIRFIELD_Z - 2.7)
const SPAWN := Vector3(-8, 0.06, -4.75)
const SAFE_SPAWN := Vector3(6, 0.06, 0)
const CROWBAR_TARGET := 57
const FIRST_MEDKIT_TARGET := 60
const LOBBY_EYE := Vector3(-110, 1.9, 7)
const PILOT_EYE := Vector3(0, 1.77, -3.58)
const SKIN_NAMES := ["Медь", "Лёд", "Хвоя", "Корица", "Сумерки", "Песок", "Графит"]
const SKIN_COLORS := [
	Color("#c47a41"), Color("#5c9fbc"), Color("#a5af72"), Color("#bf746f"),
	Color("#8086c2"), Color("#c7ad70"), Color("#586778"),
]

var palette := {}
var targets := {}
var doors := []
var room_doors: Array[Node3D] = []
var boarded_doors := {}
var camera_door := -1
var crowbar: Node3D
var board_fragments: Node3D
var medkits: Array[Node3D] = []
var assault_serial := 0
var assault_rattle := 0.0
var rattled_entrance := -1
var pounce_visual_time := -1.0
var pounce_visual_victim := 0
var storage_doors: Array[Node3D] = []
var storm_windows: Array[Node3D] = []
var fixtures: Array[MeshInstance3D] = []
var house_lights: Array[OmniLight3D] = []
var prop_bounds := {}
var prop_materials := {}
var note_model: Node3D
var levers := []
var supplies := []
var parts := []
var plane_pieces := []
var wheels: Array[Node3D] = []
var headlights: Array[SpotLight3D] = []
var headlight_lenses: Array[MeshInstance3D] = []
var rear_lamps: Array[SpotLight3D] = []
var rear_lens: StandardMaterial3D
var vehicle_scale := 1.0
var decoy: Node3D
var decoy_lens: MeshInstance3D
var route_layout := {}
var route_points := PackedVector2Array()
var road_links: Array[Vector2i] = []
var terrain: RidgeTerrain
var airfield_altitude := 0.0
var warming_hut := Rect2()
var map_model: Node3D
var pickup_model: Node3D
var truck_doors: Array[MeshInstance3D] = []
var thrown_doors: Array[MeshInstance3D] = []
var cabin_doors: Array[Node3D] = []
var door_elapsed: Array[float] = [-1.0, -1.0]
var vehicle_model := -1
var interior: Node3D
var chassis: Node3D
var chassis_base: Node3D
var wheel_set: Node3D
var wheel_hubs: Array[Node3D] = []
var tire_mesh: ArrayMesh
var travel_bag_mesh: ArrayMesh
var winter_jacket_mesh: ArrayMesh
var bigfoot_face_mesh: ArrayMesh
var rim_lip: TorusMesh
var steering_wheel: Node3D
var driving_gloves: Node3D
var speed_display: Label3D
var garage_lights := []
var outer_gate: MeshInstance3D
var gate_debris: Array[Node3D] = []
var breaker_lens: MeshInstance3D
var gate_lenses: Array[MeshInstance3D] = []
var car: Node3D
var plane: Node3D
var airframe_body: MeshInstance3D
var creature: BigfootRig
var flight_creature: Node3D
var flight_fire: Node3D
var damaged_wing: MeshInstance3D
var cockpit: Node3D
var weather: GPUParticles3D
var world_environment: Environment
var twilight: DirectionalLight3D
var time := 0.0


func _ready() -> void:
	_materials()
	_atmosphere()
	_cabin()
	_maze()
	_landscape()
	_upper_floor()
	_garage()
	_build_warming_hut()
	_build_crowbar()
	_build_medkits()
	_build_breaker()
	_build_decoy()
	_build_car()
	_build_plane()
	_build_flight()
	_build_items()
	_build_storage()
	_build_lobby()
	creature = _bigfoot(self)
	creature.scale = Vector3.ONE * BIGFOOT_SCALE


func _materials() -> void:
	var surface := preload("res://scripts/surface.gdshader")
	var colors := {
		"pine": "#564337", "wood": "#775744", "wood_light": "#9b7356", "beam": "#3a2d28",
		"black": "#181d25", "metal": "#505d65", "rust": "#774232", "floor": "#4b403b",
		"snow": "#b6c8d5", "slate": "#505e70", "ice": "#7d96ac", "road": "#3b4759",
		"glass": "#283e50", "cream": "#c1b89b", "red": "#923d36",
		"dash": "#242932", "seat": "#383a41", "trim": "#665851",
		"wing": "#8798a8", "suit": "#252932", "brass": "#d3b671", "paper": "#a99b7d",
		"spruce": "#354d53", "spruce_dark": "#293e46", "stain": "#412824",
		"guardrail": "#78828b", "line_paint": "#d4c9a9",
		"wheel_barrel": "#303741", "wheel_face": "#737983", "wheel_hub": "#414754",
		"yeti_skin": "#49474b", "yeti_bone": "#a99a7d",
		"pack_body": "#222328", "pack_edge": "#2b2d32", "pack_webbing": "#17181d",
		"pack_metal": "#6b7077", "lamp_off": "#444752",
		"fleece": "#35343e", "canvas": "#515962", "boot": "#26282b",
		"skin_face": "#a38372", "seam": "#352f30", "yeti_mouth": "#332829",
	}
	for key in colors:
		if key in ["pine", "wood", "wood_light", "beam", "floor", "snow", "road", "ice"]:
			var textured := ShaderMaterial.new()
			textured.shader = surface
			textured.set_shader_parameter("tint", Color(colors[key]))
			textured.set_shader_parameter("finish", 2 if key == "road" else (0 if key in ["snow", "ice"] else 1))
			palette[key] = textured
			continue
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(colors[key])
		material.roughness = 0.9 if key in ["wood", "pine", "snow", "floor", "spruce"] else 0.64
		palette[key] = material
	for lamp in [["amber", "#e49b54"], ["cold", "#b2dceb"], ["signal", "#f05e44"], ["green", "#86d7a7"], ["road_lamp", "#ffd5a5"]]:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(lamp[1])
		material.emission_enabled = true
		material.emission = Color(lamp[1])
		material.emission_energy_multiplier = 1.7
		palette[lamp[0]] = material
	var weave := FastNoiseLite.new()
	weave.frequency = 0.24
	var fabric_normal := NoiseTexture2D.new()
	fabric_normal.width = 128
	fabric_normal.height = 128
	fabric_normal.seamless = true
	fabric_normal.as_normal_map = true
	fabric_normal.bump_strength = 0.80
	fabric_normal.noise = weave
	for key in ["suit", "fleece", "canvas"]:
		var fabric: StandardMaterial3D = palette[key]
		fabric.normal_enabled = true
		fabric.normal_texture = fabric_normal
		fabric.normal_scale = 0.24
		fabric.roughness = 0.94
	for index in SKIN_COLORS.size():
		var material := StandardMaterial3D.new()
		material.albedo_color = SKIN_COLORS[index]
		material.normal_enabled = true
		material.normal_texture = fabric_normal
		material.normal_scale = 0.28
		material.roughness = 0.88
		palette["skin_%s" % index] = material
	var rubber := ShaderMaterial.new()
	rubber.shader = preload("res://scripts/raptor_tire.gdshader")
	palette["wheel_rubber"] = rubber
	var fur_colors := {"fur": "#7b8588", "fur_shadow": "#464e55", "fur_frost": "#a1a4a0"}
	for finish in fur_colors:
		var fur := ShaderMaterial.new()
		fur.shader = preload("res://scripts/bigfoot_fur.gdshader")
		fur.set_shader_parameter("tint", Color(fur_colors[finish]))
		palette[finish] = fur
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color("#9d885b")
	eye.emission_enabled = true
	eye.emission = Color("#9d885b")
	eye.emission_energy_multiplier = 0.20
	palette["yeti_eye"] = eye


func _mesh(parent: Node3D, shape: PrimitiveMesh, at: Vector3, material: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = palette[material]
	parent.add_child(node)
	node.position = at
	return node


func _box(parent: Node3D, at: Vector3, size: Vector3, material: String, collision := false) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var node := _mesh(parent, shape, at, material)
	if collision:
		var body := StaticBody3D.new()
		var solid := CollisionShape3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = size
		solid.shape = bounds
		node.add_child(body)
		body.add_child(solid)
	return node


func _cylinder(parent: Node3D, at: Vector3, top: float, base: float, height: float, material: String, sides := 10) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = base
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 0
	return _mesh(parent, shape, at, material)


func _group(parent: Node3D, at: Vector3) -> Node3D:
	var group := Node3D.new()
	parent.add_child(group)
	group.position = at
	return group


func _sign(parent: Node3D, at: Vector3, caption: String, angle := 0.0, size := 0.010, color := Color("#f4d8a9")) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 48
	label.outline_size = 5
	label.pixel_size = size
	label.modulate = color
	label.outline_modulate = Color("#211d20")
	parent.add_child(label)
	label.position = at
	label.rotation.y = angle
	return label


func _light(parent: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	parent.add_child(light)
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.omni_attenuation = 1.2
	return light


func _atmosphere() -> void:
	var scenery := WorldEnvironment.new()
	world_environment = Environment.new()
	world_environment.background_mode = Environment.BG_SKY
	var evening := ProceduralSkyMaterial.new()
	evening.sky_top_color = Color("#090e20")
	evening.sky_horizon_color = Color("#31354d")
	evening.sky_curve = 0.31
	evening.ground_horizon_color = Color("#303449")
	evening.ground_bottom_color = Color("#111725")
	evening.sun_angle_max = 1.2
	var sky := Sky.new()
	sky.sky_material = evening
	world_environment.sky = sky
	world_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world_environment.fog_enabled = true
	scenery.environment = world_environment
	add_child(scenery)
	twilight = DirectionalLight3D.new()
	twilight.rotation_degrees = Vector3(-26, -71, 0)
	twilight.light_color = Color("#adc0e4")
	twilight.shadow_enabled = true
	twilight.shadow_bias = 0.14
	twilight.shadow_normal_bias = 1.12
	twilight.shadow_blur = 1.3
	twilight.directional_shadow_blend_splits = true
	twilight.directional_shadow_max_distance = 90.0
	add_child(twilight)
	reset_nightfall()
	weather = GPUParticles3D.new()
	weather.amount = 3250
	weather.lifetime = 1.9
	weather.preprocess = 2.0
	weather.visibility_aabb = AABB(Vector3(-50, -20, -50), Vector3(100, 50, 100))
	var gust := ParticleProcessMaterial.new()
	gust.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	gust.emission_box_extents = Vector3(25, 9, 24)
	gust.direction = Vector3(0.95, -0.25, 0.15)
	gust.spread = 16.0
	gust.initial_velocity_min = 17.0
	gust.initial_velocity_max = 33.0
	gust.gravity = Vector3(0, -1.7, 0)
	gust.scale_min = 0.45
	gust.scale_max = 1.35
	weather.process_material = gust
	var flake := BoxMesh.new()
	flake.size = Vector3(0.22, 0.021, 0.024)
	var snow := ShaderMaterial.new()
	snow.shader = preload("res://scripts/outdoor_snow.gdshader")
	flake.material = snow
	weather.draw_pass_1 = flake
	weather.local_coords = false
	weather.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(weather)


static func night_progress(elapsed: float) -> float:
	var fraction := clampf(elapsed / NIGHTFALL_SECONDS, 0.0, 1.0)
	return fraction * (2.0 - fraction)


static func apply_night_lighting(target: Environment, night: float, indoors: bool, powered: bool, blend := 1.0, cabin := false) -> void:
	var ambient := lerpf(0.075, 0.031, night) if indoors and not powered else lerpf(0.19, 0.067, night)
	if cabin:
		ambient = lerpf(0.10, 0.043, night) if powered else lerpf(0.043, 0.020, night)
	target.ambient_light_energy = lerpf(target.ambient_light_energy, ambient, blend)
	target.ambient_light_color = Color("#a2b6df").lerp(Color("#778bac"), night)
	target.background_energy_multiplier = lerpf(1.0, 0.43, night)
	target.fog_light_color = Color("#2c3649").lerp(Color("#171f31"), night)


func reset_nightfall() -> void:
	apply_night_lighting(world_environment, 0.0, false, true)
	world_environment.fog_density = 0.0038
	world_environment.fog_sky_affect = 0.55
	twilight.light_energy = 0.15


func _wall_x(z: float, from: float, to: float, base := 0.0) -> void:
	var size := to - from
	var middle := (from + to) * 0.5
	_box(self, Vector3(middle, base + 1.55, z), Vector3(size, 3.1, 0.19), "pine", true)
	for row in [0.12, 0.59, 1.10, 1.61, 2.12, 2.63, 3.05]:
		var joint := _box(self, Vector3(middle, base + row, z), Vector3(size, 0.045, 0.225), "beam")
		joint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _wall_z(x: float, from: float, to: float, base := 0.0) -> void:
	var size := to - from
	var middle := (from + to) * 0.5
	_box(self, Vector3(x, base + 1.55, middle), Vector3(0.19, 3.1, size), "pine", true)
	for row in [0.12, 0.59, 1.10, 1.61, 2.12, 2.63, 3.05]:
		var joint := _box(self, Vector3(x, base + row, middle), Vector3(0.225, 0.045, size), "beam")
		joint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _room_door(at: Vector3, angle: float, width := 1.92, boardable := false) -> void:
	var jamb := _group(self, at)
	jamb.rotation.y = angle
	var hinge := _group(jamb, Vector3(-width * 0.5, 0, 0))
	var leaf := _box(hinge, Vector3(width * 0.5, 1.12, 0), Vector3(width - 0.045, 2.23, 0.12), "wood_light", true)
	for x in [0.20, width - 0.20]:
		_box(hinge, Vector3(x, 1.13, 0), Vector3(0.06, 2.07, 0.145), "beam")
	for side in [-1, 1]:
		_box(hinge, Vector3(width - 0.26, 1.04, side * 0.083), Vector3(0.125, 0.048, 0.115), "brass")
	_box(jamb, Vector3(0, 2.27, 0), Vector3(width + 0.12, 0.09, 0.24), "beam")
	_box(jamb, Vector3(0, 2.71, 0), Vector3(width, 0.80, 0.19), "pine", true)
	hinge.set_meta("blocker", leaf.get_child(0).get_child(0))
	hinge.set_meta("opened", false)
	var index := room_doors.size()
	room_doors.append(hinge)
	targets[100 + index] = [at + Vector3.UP * 1.14, "Открыть дверь", 34, index]
	if boardable:
		var boards := _group(jamb, Vector3.ZERO)
		boards.hide()
		for side in [-1.0, 1.0]:
			for row in 2:
				var plank := _group(boards, Vector3(0, 0.89 + 0.56 * row, side * 0.116))
				plank.rotation.z = -0.09 if row == 0 else 0.105
				_box(plank, Vector3.ZERO, Vector3(width * 1.025, 0.22, 0.084), "wood_light" if row == 0 else "wood")
				for end in [-1.0, 1.0]:
					var nail := _cylinder(plank, Vector3(end * width * 0.44, 0.045, side * 0.046), 0.018, 0.018, 0.019, "metal", 6)
					nail.rotation.x = PI / 2
		boarded_doors[index] = boards


func barricade_setup() -> String:
	var candidates := 0
	for index in boarded_doors:
		candidates |= 1 << int(index)
	return "%d %d %d" % [candidates, camera_door, room_doors.size() - 1]


func door_boarded(state: Dictionary, index: int) -> bool:
	var mask: Array = state.get("barricades", [0, 0])
	return bool(int(mask[index >> 5]) & (1 << (index & 31)))


static func pry_pull(progress: float) -> float:
	var phase := fposmod(progress * 3.0, 1.0)
	return smoothstep(0.11, 0.89, phase) * (0.72 + progress * 0.28)


func _break_boards(index: int, side: int) -> void:
	var boards: Node3D = boarded_doors[index]
	var rng := RandomNumberGenerator.new()
	rng.seed = 351 + index
	var normal := boards.global_basis.z * side
	for plank in boards.get_children():
		if signf(plank.position.z) != side:
			continue
		var original: MeshInstance3D = plank.get_child(0)
		var length: float = original.mesh.size.x
		for piece in 5:
			var large := piece < 2
			var size := Vector3(length * (0.45 if large else rng.randf_range(0.034, 0.10)),
				0.215 if large else rng.randf_range(0.025, 0.065), 0.074 if large else 0.029)
			var fragment := RigidBody3D.new()
			fragment.collision_layer = 0
			fragment.collision_mask = 1
			fragment.mass = 1.25 if large else 0.12
			fragment.physics_material_override = PhysicsMaterial.new()
			fragment.physics_material_override.bounce = 0.18
			var shape := BoxShape3D.new()
			shape.size = size
			var collision := CollisionShape3D.new()
			collision.shape = shape
			fragment.add_child(collision)
			_box(fragment, Vector3.ZERO, size, "wood_light" if large else "wood")
			board_fragments.add_child(fragment)
			var offset := (-0.24 if piece == 0 else 0.24) * length if large else rng.randf_range(-0.28, 0.28)
			fragment.global_transform = Transform3D(plank.global_basis.orthonormalized(), plank.to_global(Vector3(offset, 0, 0)) + normal * 0.18)
			fragment.linear_velocity = normal * rng.randf_range(1.1, 2.5) + Vector3.UP * rng.randf_range(0.35, 1.7)
			fragment.angular_velocity = Vector3(rng.randf_range(-5, 5), rng.randf_range(-3, 3), rng.randf_range(-5, 5))
			get_tree().create_timer(9.0).timeout.connect(fragment.queue_free)


func crowbar_model(parent: Node3D) -> Node3D:
	var model := _group(parent, Vector3.ZERO)
	var bends := [
		Vector2(-0.36, -0.025), Vector2(-0.32, 0), Vector2(0.24, 0), Vector2(0.318, 0.026),
		Vector2(0.363, 0.080), Vector2(0.361, 0.133), Vector2(0.329, 0.161), Vector2(0.269, 0.166),
	]
	for index in bends.size() - 1:
		var start: Vector2 = bends[index]
		var end: Vector2 = bends[index + 1]
		var tapered := index == 0 or index == bends.size() - 2
		var size := Vector3(start.distance_to(end) + 0.018, 0.025 if tapered else 0.034, 0.045)
		var bar := _box(model, Vector3((start.x + end.x) * 0.5, (start.y + end.y) * 0.5, 0), size, "metal" if tapered else "red")
		bar.rotation.z = (end - start).angle()
	_box(model, Vector3(-0.06, 0, 0), Vector3(0.22, 0.037, 0.050), "black")
	return model


func _build_crowbar() -> void:
	board_fragments = _group(self, Vector3.ZERO)
	crowbar = crowbar_model(self)
	crowbar.rotation = Vector3(PI / 2, 0.0, -0.37)
	crowbar.hide()
	targets[CROWBAR_TARGET] = [Vector3.ZERO, "Взять лом", 44, 0]


func _build_medkits() -> void:
	for point in route_layout.get("medkits", []):
		var index := medkits.size()
		var at := Vector3(point[0], point[1], point[2])
		var kit := _group(self, at)
		_box(kit, Vector3.ZERO, Vector3(0.37, 0.15, 0.28), "red")
		_box(kit, Vector3(0, 0.025, 0), Vector3(0.38, 0.052, 0.29), "black")
		_box(kit, Vector3(0, 0.067, 0), Vector3(0.37, 0.042, 0.28), "red")
		_box(kit, Vector3(0, 0.091, 0), Vector3(0.15, 0.01, 0.04), "cream")
		_box(kit, Vector3(0, 0.093, 0), Vector3(0.04, 0.01, 0.15), "cream")
		_box(kit, Vector3(0, 0.008, 0.151), Vector3(0.16, 0.026, 0.04), "black")
		medkits.append(kit)
		kit.hide()
		targets[FIRST_MEDKIT_TARGET + index] = [at + Vector3.UP * 0.07, "Взять аптечку", 46, index]


func _window_wall(at: Vector3, angle: float, span: float, description: String) -> void:
	var window := _group(self, at)
	window.rotation.y = angle
	var width := 2.42
	var panel := (span - width) * 0.5
	for side in [-1, 1]:
		_box(window, Vector3(side * (width + panel) * 0.5, 1.55, 0), Vector3(panel, 3.1, 0.20), "pine", true)
	_box(window, Vector3(0, 0.55, 0), Vector3(width, 1.10, 0.20), "pine", true)
	_box(window, Vector3(0, 2.74, 0), Vector3(width, 0.72, 0.20), "pine", true)
	var glass := _box(window, Vector3(0, 1.74, 0), Vector3(width, 1.28, 0.067), "glass", true)
	var clear_glass := StandardMaterial3D.new()
	clear_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear_glass.albedo_color = Color(0.56, 0.72, 0.84, 0.25)
	clear_glass.roughness = 0.20
	glass.material_override = clear_glass
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-width * 0.5, 0.0, width * 0.5]:
		_box(window, Vector3(x, 1.74, 0), Vector3(0.105, 1.34, 0.24), "wood_light")
	for y in [1.11, 1.74, 2.37]:
		_box(window, Vector3(0, y, 0), Vector3(width + 0.14, 0.09, 0.27), "wood_light")
	window.set_meta("glass", glass)
	var panels: Array[Node3D] = []
	for side in [-1, 1]:
		var hinge := _group(window, Vector3(side * 1.23, 1.74, -0.16))
		hinge.rotation.y = side * 2.67
		_box(hinge, Vector3(-side * 0.59, 0, 0), Vector3(1.15, 1.25, 0.12), "wood_light")
		for row in [-0.42, 0.42]:
			_box(hinge, Vector3(-side * 0.59, row, -0.083), Vector3(1.14, 0.095, 0.075), "beam")
		_box(hinge, Vector3(-side * 0.99, -0.02, -0.09), Vector3(0.17, 0.09, 0.085), "brass")
		panels.append(hinge)
	window.set_meta("panels", panels)
	var index := storm_windows.size()
	storm_windows.append(window)
	targets[200 + index] = [window.to_global(Vector3(0, 1.64, -0.26)), "Закрыть ставни", 39, index, description]


func _gate(at: Vector3, size: Vector3) -> MeshInstance3D:
	var gate := _box(self, at, size, "wood_light", true)
	var board := Vector3(size.x + 0.025, 0.11, size.z + 0.025)
	_box(gate, Vector3(0, -size.y * 0.28, 0), board, "beam")
	_box(gate, Vector3(0, size.y * 0.27, 0), board, "beam")
	return gate


func _cabin_roof() -> void:
	var model := LOG_HOUSE_SCENE.instantiate()
	add_child(model)
	var roof := model.find_child("SiberianLogHouse", true, false) as MeshInstance3D
	if roof == null and model is MeshInstance3D:
		roof = model
	if roof == null:
		return
	var imported := roof.mesh
	var trimmed := ArrayMesh.new()
	for surface in imported.get_surface_count():
		var arrays := imported.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, indices.size(), 3):
			var a := indices[i]
			var b := indices[i + 1]
			var c := indices[i + 2]
			if minf(points[a].y, minf(points[b].y, points[c].y)) >= 3.11:
				kept.append_array([a, b, c])
		if not kept.is_empty():
			arrays[Mesh.ARRAY_INDEX] = kept
			trimmed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			trimmed.surface_set_material(trimmed.get_surface_count() - 1, imported.surface_get_material(surface))
	roof.mesh = trimmed


func _cabin() -> void:
	_box(self, Vector3(0, -0.13, 0), Vector3(24, 0.26, 18), "wood", true)
	for index in range(-15, 16):
		var seam := _box(self, Vector3(index * 0.76, 0.002, 0), Vector3(0.026, 0.012, 17.8), "beam")
		seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_box(self, Vector3(0, 3.2, 0), Vector3(24.3, 0.22, 18.3), "beam", true)
	for index in range(-3, 4):
		_box(self, Vector3(index * 3.5, 2.94, 0), Vector3(0.17, 0.34, 18), "beam")
	_cabin_roof()
	_wall_x(-9, -12, 2)
	_wall_x(-9, 4, 12)
	_window_wall(Vector3(-7.5, 0, 9), 0.0, 9.0, "мастерская")
	_window_wall(Vector3(0, 0, 9), 0.0, 6.0, "гостиная")
	_window_wall(Vector3(6.75, 0, 9), 0.0, 7.5, "антресоль")
	_room_door(Vector3(11.25, 0, 9), 0.0, 1.50)
	_sign(self, Vector3(11.2, 2.59, 8.86), "ВЫХОД К ЩИТКУ", PI, 0.0044)
	_wall_z(-12, -9, 3.65)
	_wall_z(-12, 5.85, 9)
	_room_door(Vector3(-12, 0, 4.75), PI / 2, 2.20)
	_room_door(Vector3(3, 0, -9), 0.0, 2.00)
	_wall_z(12, -9, -1.18)
	_wall_z(12, 1.18, 9)
	for z in [-1.8, 1.8]:
		var start := -12.0
		for center in [-8.0, 0.0, 8.0]:
			_wall_x(z, start, center - 0.98)
			if center != -8.0 or z != -1.8:
				_room_door(Vector3(center, 0, z), 0.0, 1.96, z < 0.0)
			start = center + 0.98
		_wall_x(z, start, 12)
	for x in [-4, 4]:
		_wall_z(x, -9, -1.8)
		_wall_z(x, 1.8, 9)
	doors.append(_gate(Vector3(-8, 1.48, -1.8), Vector3(1.96, 2.96, 0.18)))
	_room_door(Vector3(-8, 0, -1.8), 0.0, 1.96)
	room_doors.back().set_meta("bedroom", true)
	doors.append(_gate(Vector3(12, 1.48, 0), Vector3(0.21, 2.96, 2.36)))
	_sign(self, Vector3(11.97, 2.68, 0), "ГАРАЖ", -PI / 2, 0.007)
	for room in [
		[-8.0, -1.68, "СПАЛЬНЯ"], [0.0, -1.68, "КЛАДОВАЯ"], [8.0, -1.68, "КУХНЯ"],
		[-8.0, 1.68, "МАСТЕРСКАЯ"], [0.0, 1.68, "ГОСТИНАЯ"], [8.0, 1.68, "АНТРЕСОЛЬ"],
	]:
		var turn := 0.0 if room[1] < 0 else PI
		_sign(self, Vector3(room[0], 2.78, room[1]), room[2], turn, 0.0058)
	for x in [-8.0, 0.0, 8.0]:
		_lantern(Vector3(x, 2.63, -5.25))
		_lantern(Vector3(x, 2.63, 5.25))
		_lantern(Vector3(x, 2.65, 0), 1.05)
	_main_interior()
	for index in 6:
		_closet(index)
	_box(self, Vector3(-11.82, 1.68, -6.6), Vector3(0.08, 1.10, 1.76), "red")
	for i in 6:
		_box(self, Vector3(-11.77, 1.2 + i * 0.19, -6.6), Vector3(0.035, 0.045, 1.77), "cream" if i % 3 == 0 else "stain")
	_box(self, Vector3(-6.06, 1.22, -7.1), Vector3(0.76, 0.1, 1.4), "wood_light")
	for i in 4:
		_box(self, Vector3(-6.01, 1.33, -7.56 + 0.17 * i), Vector3(0.28, 0.17, 0.09), "red" if i % 2 == 0 else "cream")
	_box(self, Vector3(-7.8, 1.38, -8.83), Vector3(3.0, 1.06, 0.18), "metal", true)
	_sign(self, Vector3(-7.8, 2.05, -8.72), "ЩИТОК • ЗАМОК", 0, 0.006)
	for index in 4:
		var at := Vector3(-8.76 + index * 0.51, 1.34, -8.67)
		var lever := _group(self, at)
		_box(lever, Vector3(0, 0.15, 0), Vector3(0.09, 0.34, 0.10), "black")
		_cylinder(lever, Vector3(0, 0.31, 0), 0.10, 0.10, 0.14, "brass").rotation.z = PI / 2
		levers.append(lever)
		_sign(self, at + Vector3(0, -0.27, 0.02), str(index + 1), 0, 0.0037)
		targets[index] = [at + Vector3(0, 0.1, 0.06), "Рычаг %s" % (index + 1), index, 0]
	_box(self, Vector3(-6.54, 1.32, -8.64), Vector3(0.44, 0.41, 0.14), "black")
	targets[4] = [Vector3(-6.54, 1.32, -8.50), "Взять ключ от спальни", 4, 0]
	targets[11] = [Vector3(11.84, 1.45, 0), "Открыть дверь в гараж", 11, 0]


func _furnish(asset: String, at: Vector3, size: Vector3, angle := 0.0, solid := true) -> void:
	var source: PackedScene = load("res://assets/interiors/%s.glb" % asset)
	if source == null:
		return
	var prop := _group(self, at)
	var model := source.instantiate() as Node3D
	prop.add_child(model)
	if not prop_bounds.has(asset):
		var combined := AABB()
		var first := true
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var bounds := prop.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			combined = bounds if first else combined.merge(bounds)
			first = false
		prop_bounds[asset] = combined
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface in mesh.mesh.get_surface_count():
			var original := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if original != null:
				mesh.set_surface_override_material(surface, _furniture_material(asset, original))
	var bounds: AABB = prop_bounds[asset]
	if bounds.size.length_squared() == 0:
		return
	model.scale = size / bounds.size.max(Vector3.ONE * 0.001)
	model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * model.scale
	prop.rotation.y = angle
	if solid:
		var collider := StaticBody3D.new()
		prop.add_child(collider)
		var slot := CollisionShape3D.new()
		var volume := BoxShape3D.new()
		volume.size = size
		slot.shape = volume
		slot.position.y = size.y * 0.5
		collider.add_child(slot)


func _furniture_material(asset: String, original: StandardMaterial3D) -> Material:
	var name := original.resource_name
	if name in ["wood", "woodDarker"]:
		return palette["wood_light" if name == "wood" else "wood"]
	var key := asset + "/" + name
	if not prop_materials.has(key):
		var material := original.duplicate() as StandardMaterial3D
		match name:
			"carpet":
				material.albedo_color = Color("#6c5043" if asset.begins_with("rug") else ("#806f5c" if asset.begins_with("bed") else "#575d49"))
			"carpetDarker":
				material.albedo_color = Color("#493b34")
			"metalLight":
				material.albedo_color = Color("#a5a79c")
			_:
				material.albedo_color = material.albedo_color.lerp(Color("#656765"), 0.20)
		prop_materials[key] = material
	return prop_materials[key]


func _main_interior() -> void:
	_furnish("bedSingle", Vector3(-10.03, 0, -7.05), Vector3(1.30, 0.93, 2.22), PI)
	_furnish("cabinetBed", Vector3(-9.9, 0, -5.37), Vector3(0.51, 0.58, 0.46))
	_furnish("rugRectangle", Vector3(-8.58, 0.009, -4.8), Vector3(2.08, 0.017, 1.52), 0, false)
	_furnish("bench", Vector3(-1.58, 0, -8.18), Vector3(1.64, 0.52, 0.55))
	_furnish("cardboardBoxClosed", Vector3(-2.76, 0, -7.21), Vector3(0.63, 0.52, 0.53))
	_furnish("kitchenFridge", Vector3(10.89, 0, -7.94), Vector3(0.89, 1.65, 0.79), 0)
	_furnish("kitchenStove", Vector3(9.82, 0, -8.35), Vector3(0.84, 1.0, 0.83))
	_furnish("kitchenSink", Vector3(8.77, 0, -8.35), Vector3(0.94, 0.94, 0.83))
	_furnish("kitchenCabinetDrawer", Vector3(7.77, 0, -8.35), Vector3(0.88, 0.94, 0.83))
	_furnish("table", Vector3(5.73, 0, -5.57), Vector3(1.03, 0.80, 1.52))
	_furnish("chairCushion", Vector3(6.25, 0, -4.45), Vector3(0.55, 0.94, 0.57), PI)
	_furnish("desk", Vector3(-11.16, 0, 6.46), Vector3(0.83, 0.82, 1.64), PI / 2)
	_furnish("radio", Vector3(-11.03, 0.82, 6.38), Vector3(0.37, 0.25, 0.24), PI / 2, false)
	_furnish("loungeSofa", Vector3(-3.24, 0, 6.80), Vector3(2.42, 0.96, 0.92), PI / 2)
	_furnish("tableCoffee", Vector3(-1.54, 0, 6.16), Vector3(1.16, 0.48, 0.66), PI / 2)
	_furnish("loungeChair", Vector3(2.43, 0, 5.35), Vector3(0.94, 0.96, 0.85), -PI / 2)
	_furnish("lampRoundFloor", Vector3(-2.48, 0, 7.98), Vector3(0.40, 1.56, 0.40))
	_furnish("rugRectangle", Vector3(-0.40, 0.012, 4.95), Vector3(2.65, 0.015, 3.47), 0, false)
	_furnish("coatRackStanding", Vector3(9.94, 0, 7.85), Vector3(0.56, 1.91, 0.58))


func _maze() -> void:
	_maze_wing(Vector2(-12, -39), Vector2i(4, 3), Vector2(6, 10), [
		Vector4i(2,2,3,2), Vector4i(3,2,3,1), Vector4i(2,2,2,1), Vector4i(2,1,1,1),
		Vector4i(1,1,1,2), Vector4i(1,2,0,2), Vector4i(0,2,0,1), Vector4i(0,1,0,0),
		Vector4i(0,0,1,0), Vector4i(1,0,2,0), Vector4i(2,0,3,0), Vector4i(3,0,3,1),
	], ["Контора", "Архив", "Радиорубка", "Кабинет", "Галерея", "Сушилка", "Кладовая", "Чертёжная",
		"Дровник", "Раздевалка", "Сени", "Ремонтная"])
	_window_wall(Vector3(-6, 0, -39), PI, 12.0, "северное крыло")
	_window_wall(Vector3(6, 0, -39), PI, 12.0, "северное крыло")
	_wall_z(12, -39, -9)
	_wall_z(-12, -39, -25.10)
	_wall_z(-12, -22.90, -9)
	_room_door(Vector3(-12, 0, -24), PI / 2, 2.20)
	_maze_wing(Vector2(-30, -29), Vector2i(3, 4), Vector2(6, 9.5), [
		Vector4i(2,3,1,3), Vector4i(1,3,0,3), Vector4i(0,3,0,2), Vector4i(0,2,1,2),
		Vector4i(1,2,1,1), Vector4i(1,1,0,1), Vector4i(0,1,0,0), Vector4i(0,0,1,0),
		Vector4i(1,0,2,0), Vector4i(1,1,2,1), Vector4i(2,1,2,2), Vector4i(2,2,2,3),
	], ["Запасник", "Дальний склад", "Переход", "Малая мастерская", "Склад тары", "Боковая галерея",
		"Кухонный склад", "Буфет", "Малая столовая", "Комната отдыха", "Склад провизии", "Западные сени"])
	_wall_x(-29, -30, -12)
	_wall_x(9, -30, -12)
	_wall_z(-30, -29, 9)
	map_model = _group(self, Vector3.ZERO)
	_box(map_model, Vector3.ZERO, Vector3(0.51, 0.037, 0.39), "paper")
	_box(map_model, Vector3(0.06, 0.027, 0), Vector3(0.235, 0.014, 0.038), "red").rotation.y = 0.44
	_box(map_model, Vector3(-0.095, 0.027, 0.048), Vector3(0.12, 0.014, 0.035), "red").rotation.y = -0.39
	_light(map_model, Vector3(0, 0.28, 0), Color("#ffcd82"), 0.36, 1.4)


func _maze_wing(origin: Vector2, size: Vector2i, cell: Vector2, openings: Array, room_names: Array) -> void:
	var extent := Vector2(size) * cell
	var middle := origin + extent * 0.5
	_box(self, Vector3(middle.x, -0.14, middle.y), Vector3(extent.x, 0.28, extent.y), "wood", true)
	if origin.x < -13:
		_box(self, Vector3(middle.x, 3.20, middle.y), Vector3(extent.x + 0.24, 0.22, extent.y + 0.24), "beam", true)
		for side in [-1.0, 1.0]:
			_box(self, Vector3(middle.x + 0.25 * extent.x * side, 4.38, middle.y),
				Vector3(extent.x * 0.53 + 0.4, 0.28, extent.y + 0.75), "snow").rotation.z = -0.19 * side
	for row in size.y:
		for column in size.x:
			var from := origin + Vector2(column * cell.x, row * cell.y)
			var center := from + cell * 0.5
			var room_index := row * size.x + column
			var offset := (float(room_index % 3) - 1.0) * 0.77
			if column < size.x - 1:
				var edge := Vector4i(column, row, column + 1, row)
				var wall_x := from.x + cell.x
				if edge in openings or Vector4i(edge.z, edge.w, edge.x, edge.y) in openings:
					var door_z := center.y + offset
					_wall_z(wall_x, from.y, door_z - 0.96)
					_wall_z(wall_x, door_z + 0.96, from.y + cell.y)
					_room_door(Vector3(wall_x, 0, door_z), PI / 2, 1.92, true)
				else:
					_wall_z(wall_x, from.y, from.y + cell.y)
			if row < size.y - 1:
				var edge := Vector4i(column, row, column, row + 1)
				var wall_z := from.y + cell.y
				if edge in openings or Vector4i(edge.z, edge.w, edge.x, edge.y) in openings:
					var door_x := center.x + offset
					_wall_x(wall_z, from.x, door_x - 0.96)
					_wall_x(wall_z, door_x + 0.96, from.x + cell.x)
					_room_door(Vector3(door_x, 0, wall_z), 0.0, 1.92, true)
				else:
					_wall_x(wall_z, from.x, from.x + cell.x)
			_lantern(Vector3(center.x, 2.66, center.y), 1.05)
			_sign(self, Vector3(center.x, 2.42, from.y + 0.42), room_names[room_index], 0, 0.0044)
			_box(self, Vector3(center.x, 0.012, center.y + 1.15), Vector3(2.8, 0.019, 3.1), "stain")
			_crate(Vector3(from.x + 0.67, 0, from.y + 0.81), 0.62)
			var at := Vector3(from.x + 4.94, 0.0, from.y + 1.76)
			if room_index % 3 == 0:
				_furnish("bookcaseOpen", at, Vector3(1.30, 1.79, 0.53))
				_furnish("books", at + Vector3(0.34, 1.80, 0.06), Vector3(0.38, 0.22, 0.30), 0, false)
			elif room_index % 3 == 1:
				_furnish("bench", at, Vector3(1.43, 0.52, 0.56))
			else:
				_furnish("desk", at, Vector3(1.42, 0.82, 0.57))


func _upper_floor() -> void:
	const LEVEL := 3.31
	for slab in [
		[Vector2(-2.88, -24), Vector2(18.24, 30.0)],
		[Vector2(10.90, -24), Vector2(2.20, 30.0)],
		[Vector2(8.02, -28.73), Vector2(3.56, 20.54)],
		[Vector2(8.02, -9.41), Vector2(3.56, 0.82)],
	]:
		_box(self, Vector3(slab[0].x, LEVEL - 0.11, slab[0].y), Vector3(slab[1].x, 0.22, slab[1].y), "wood", true)
	var incline := atan2(LEVEL, 8.0)
	_box(self, Vector3(8.02, 1.565, -14.19), Vector3(2.24, 0.17, Vector2(8, LEVEL).length()), "beam", true).rotation.x = incline
	for index in 16:
		var progress := (index + 0.5) / 16.0
		_box(self, Vector3(8.02, 0.024 + LEVEL * progress, -10.19 - 8.0 * progress), Vector3(2.27, 0.075, 0.50), "wood_light")
	for side in [-1, 1]:
		var x: float = 8.02 + side * 1.29
		_box(self, Vector3(x, 2.57, -14.19), Vector3(0.15, 0.14, Vector2(8, LEVEL).length()), "wood_light").rotation.x = incline
		for index in range(0, 8, 2):
			_box(self, Vector3(x, 0.54 + index * LEVEL / 8.0, -10.25 - index), Vector3(0.13, 1.10, 0.13), "beam")
		_box(self, Vector3(8.02 + side * 1.73, LEVEL + 0.57, -14.2), Vector3(0.11, 1.15, 8.2), "beam", true)
	_box(self, Vector3(8.02, LEVEL + 0.55, -9.85), Vector3(3.52, 1.10, 0.13), "beam", true)

	for x in [-6.0, 6.0]:
		_window_wall(Vector3(x, LEVEL, -39), PI, 12.0, "второй этаж")
		_window_wall(Vector3(x, LEVEL, -9), 0.0, 12.0, "второй этаж")
	_wall_z(-12, -39, -9, LEVEL)
	_wall_z(12, -39, -9, LEVEL)
	_wall_z(0, -39, -24, LEVEL)
	_wall_z(0, -20, -9, LEVEL)
	for z in [-24.0, -20.0]:
		var from := -12.0
		for x in [-6.0, 7.1]:
			_wall_x(z, from, x - 0.97, LEVEL)
			if x > 0.0 and z == -24.0:
				camera_door = room_doors.size()
			_room_door(Vector3(x, LEVEL, z), 0.0, 1.94, true)
			from = x + 0.97
		_wall_x(z, from, 12, LEVEL)
	_box(self, Vector3(0, LEVEL + 3.19, -24), Vector3(24.3, 0.20, 30.4), "beam", true)
	for side in [-1, 1]:
		_box(self, Vector3(side * 6.15, LEVEL + 4.24, -24), Vector3(13.03, 0.29, 30.65), "snow").rotation.z = -0.175 * side
	for x in [-6.0, 6.0]:
		for z in [-33.1, -22.0, -14.70]:
			_lantern(Vector3(x, LEVEL + 2.62, z), 1.5)
	_sign(self, Vector3(-6, LEVEL + 2.52, -20.13), "СПАЛЬНЯ ДЕЖУРНОГО", PI, 0.005)
	_sign(self, Vector3(7.1, LEVEL + 2.52, -20.13), "ЛЕСТНИЦА", PI, 0.005)
	_sign(self, Vector3(-6, LEVEL + 2.52, -23.87), "ВЕРХНИЙ СКЛАД", 0, 0.005)
	_sign(self, Vector3(7.1, LEVEL + 2.52, -23.87), "ПОСТ НАБЛЮДЕНИЯ", 0, 0.005)
	_furnish("bedBunk", Vector3(-9.50, LEVEL, -12.70), Vector3(2.55, 1.91, 1.30), PI / 2)
	_furnish("cabinetBed", Vector3(-7.50, LEVEL, -12.68), Vector3(0.62, 0.70, 0.63))
	_furnish("rugRectangle", Vector3(6.2, LEVEL + 0.013, -32.84), Vector3(3.15, 0.016, 2.95), 0, false)
	_furnish("desk", Vector3(6.2, LEVEL, -35.48), Vector3(3.27, 0.85, 1.04))
	_furnish("computerScreen", Vector3(6.15, LEVEL + 0.86, -35.57), Vector3(1.25, 0.79, 0.38), 0, false)
	_furnish("computerKeyboard", Vector3(6.15, LEVEL + 0.86, -35.08), Vector3(0.83, 0.062, 0.25), 0, false)
	_furnish("computerMouse", Vector3(6.73, LEVEL + 0.86, -35.09), Vector3(0.14, 0.059, 0.20), 0, false)
	_furnish("radio", Vector3(7.31, LEVEL + 0.86, -35.64), Vector3(0.43, 0.32, 0.24), 0, false)
	_furnish("chairDesk", Vector3(7.10, LEVEL, -33.90), Vector3(0.66, 1.07, 0.71), PI)
	house_lights.append(_light(self, Vector3(6.2, LEVEL + 1.48, -35.11), Color("#75abbf"), 0.33, 2.6))
	targets[37] = [TERMINAL_POINT, "Использовать компьютер", 37, 0]
	for feed in security_feeds():
		var anchor: Vector3 = feed[1]
		var housing := _group(self, anchor)
		housing.look_at(feed[2])
		_box(housing, Vector3(0, 0, 0), Vector3(0.25, 0.15, 0.27), "metal")
		_box(housing, Vector3(0, 0, -0.147), Vector3(0.116, 0.10, 0.026), "black")
		_box(housing, Vector3(0.079, 0.04, -0.148), Vector3(0.029, 0.025, 0.028), "signal")


func security_feeds() -> Array:
	var feeds := SECURITY_FEEDS.duplicate(true)
	for index in [4, 5]:
		for point in [1, 2]:
			var at: Vector3 = feeds[index][point]
			at.y += terrain.height_at(Vector2(at.x, at.z)) if index == 4 else airfield_altitude
			feeds[index][point] = at
	return feeds


func _build_storage() -> void:
	var positions := SUPPLY_POINTS + PART_POINTS + [MAP_POINT, NOTE_POINT]
	for index in positions.size():
		var at: Vector3 = positions[index]
		var chest := _group(self, at)
		var width := 1.42 if index in [7, 8, 11, 12] else 1.06
		var depth := 0.76
		_box(chest, Vector3(0, -0.23, 0), Vector3(width, 0.32, depth), "beam", true)
		_box(chest, Vector3(0, 0.39, 0), Vector3(width + 0.04, 0.08, depth + 0.035), "wood_light")
		_box(chest, Vector3(0, 0.11, -0.355), Vector3(width, 0.56, 0.07), "wood", true)
		for side in [-1, 1]:
			_box(chest, Vector3(side * (width * 0.5 - 0.04), 0.11, 0), Vector3(0.08, 0.56, depth), "wood_light", true)
		var hinge := _group(chest, Vector3(-width * 0.5, 0.10, 0.385))
		_box(hinge, Vector3(width * 0.5, 0, 0), Vector3(width - 0.027, 0.60, 0.075), "wood_light")
		_box(hinge, Vector3(width - 0.145, 0.04, 0.049), Vector3(0.074, 0.098, 0.065), "brass")
		storage_doors.append(hinge)
		targets[180 + index] = [at + Vector3(width * 0.5 - 0.08, 0.13, 0.42), "Открыть шкафчик", 35, index]
	note_model = _group(self, NOTE_POINT)
	_box(note_model, Vector3.ZERO, Vector3(0.31, 0.017, 0.23), "paper")
	for row in 3:
		_box(note_model, Vector3(0, 0.013, -0.05 + row * 0.043), Vector3(0.19, 0.006, 0.014), "stain")
	targets[36] = [NOTE_POINT, "Прочитать записку с паролем", 36, 0]


func _lantern(at: Vector3, energy := 1.65) -> void:
	_box(self, at + Vector3.UP * 0.13, Vector3(0.52, 0.14, 0.26), "black")
	fixtures.append(_box(self, at, Vector3(0.4, 0.1, 0.19), "amber"))
	house_lights.append(_light(self, at + Vector3.DOWN * 0.14, Color("#ffc68a"), energy * 0.43, 5.9))


func _crate(at: Vector3, size: float) -> void:
	_box(self, at + Vector3.UP * size * 0.5, Vector3(size, size, size), "wood", true)
	for offset in [-0.42, 0.42]:
		_box(self, at + Vector3(size * offset, size * 0.5, 0), Vector3(0.065, size + 0.025, size + 0.018), "beam")


func _closet(index: int) -> void:
	var at: Vector3 = CLOSET_POINTS[index]
	var closet := _group(self, at)
	closet.rotation.y = -PI / 2 if index >= 6 else PI / 2
	var blocker := _box(closet, Vector3(0, 1.04, 0), Vector3(1.11, 2.08, 0.67), "beam", true)
	blocker.hide()
	_box(closet, Vector3(0, 1.04, -0.31), Vector3(1.11, 2.08, 0.078), "beam")
	for y in [0.04, 2.04]:
		_box(closet, Vector3(0, y, 0.013), Vector3(1.12, 0.08, 0.75), "beam")
	for offset in [-0.26, 0.26]:
		_box(closet, Vector3(signf(offset) * 0.52, 1.04, 0.01), Vector3(0.073, 2.08, 0.69), "beam")
		_box(closet, Vector3(offset * 1.15, 1.04, 0.35), Vector3(0.49, 1.94, 0.075), "wood_light")
		_box(closet, Vector3(offset * 0.46, 1.0, 0.42), Vector3(0.055, 0.2, 0.055), "brass")
	var side := -1 if index >= 6 else 1
	targets[40 + index] = [at + Vector3(0.42 * side, 1.15, 0), "Спрятаться в шкафу", 16, index]


func closet_view(index: int) -> Transform3D:
	var side := -1.0 if index >= 6 else 1.0
	var eye: Vector3 = CLOSET_POINTS[index] + Vector3(0.045 * side, 1.52, 0.0)
	return Transform3D(Basis(Vector3.UP, -side * PI * 0.5), eye)


func _garage() -> void:
	_box(self, Vector3(18.5, -0.13, 2.0), Vector3(13.1, 0.26, 16.1), "floor", true)
	_box(self, Vector3(18.5, 3.27, 1.9), Vector3(13.2, 0.35, 16.4), "beam", true)
	_box(self, Vector3(18.5, 3.54, 1.9), Vector3(13.7, 0.24, 17.1), "snow")
	_wall_z(25, -6, 10)
	_wall_z(12, 8.94, 10)
	_wall_x(-6, 12, 25)
	_wall_x(10, 12, 15.9)
	_wall_x(10, 20.9, 25)
	_box(self, Vector3(18.4, 3.045, 10), Vector3(5.1, 0.17, 0.24), "beam", true)
	var porch := Vector3(18.4, 3.15, 10.47)
	_box(self, porch, Vector3(0.66, 0.12, 0.46), "metal")
	var porch_lens := _box(self, porch + Vector3.DOWN * 0.065, Vector3(0.48, 0.018, 0.31), "amber")
	fixtures.append(porch_lens)
	house_lights.append(_light(self, porch + Vector3(0, -0.18, 0.48), Color("#ffbe83"), 1.75, 11.5))
	outer_gate = _gate(Vector3(18.4, 1.5, 10), Vector3(5, 2.99, 0.21))
	for index in 8:
		var piece := _group(self, Vector3.ZERO)
		_box(piece, Vector3.ZERO, Vector3(1.20, 0.72, 0.15), "wood_light")
		_box(piece, Vector3(0, 0.12, 0.097), Vector3(1.21, 0.077, 0.064), "beam")
		piece.hide()
		gate_debris.append(piece)
	for index in 2:
		var side := -1.0 if index == 0 else 1.0
		var at := Vector3(16.04, 1.34, 10.0 + side * 0.28)
		_box(self, at, Vector3(0.26, 0.37, 0.15), "metal")
		gate_lenses.append(_box(self, at + Vector3(0, 0.064, side * 0.092), Vector3(0.12, 0.076, 0.04), "signal"))
		_box(self, at + Vector3(0, -0.04, side * 0.11), Vector3(0.115, 0.026, 0.11), "brass")
		targets[50 + index] = [at + Vector3(0, 0, side * 0.16), "Управлять воротами", 40, index]
	_sign(self, Vector3(18.4, 2.73, 9.85), "АЭРОДРОМ  •  ЮГ", PI, 0.008)
	_sign(self, Vector3(18.4, 2.52, -5.84), "РЕМОНТНЫЙ БОКС", 0, 0.010, Color("#c5dbea"))
	for z in [-3.4, 1.7, 6.5]:
		for x in [15.4, 21.7]:
			var tube := _box(self, Vector3(x, 2.94, z), Vector3(1.24, 0.12, 0.22), "cold")
			tube.set_meta("cold", true)
			fixtures.append(tube)
			garage_lights.append(_light(self, Vector3(x, 2.76, z), Color("#b8d9f2"), 1.8, 8.8))
	for index in [6, 7]:
		_closet(index)
	for x in [14.1, 22.6]:
		_crate(Vector3(x, 0, 7.8), 0.8)
	_box(self, Vector3(22.3, 0.76, -3.65), Vector3(2.0, 0.2, 0.75), "metal", true)
	for x in [21.4, 23.2]:
		_box(self, Vector3(x, 0.36, -3.65), Vector3(0.13, 0.72, 0.68), "rust")
	for x in [16.6, 20.2]:
		_box(self, Vector3(x, 0.012, 3.6), Vector3(0.09, 0.014, 8.3), "brass")


func _build_breaker() -> void:
	var breaker := _group(self, Vector3(BREAKER_POINT.x, 0, BREAKER_POINT.z - 0.19))
	_box(breaker, Vector3(0, 0.73, 0), Vector3(0.18, 1.46, 0.22), "metal", true)
	_box(breaker, Vector3(0, 1.41, 0), Vector3(0.70, 0.86, 0.36), "guardrail", true)
	_box(breaker, Vector3(0, 1.86, 0), Vector3(0.76, 0.10, 0.44), "snow")
	_box(breaker, Vector3(0, 1.37, 0.19), Vector3(0.12, 0.29, 0.063), "brass")
	breaker_lens = _box(breaker, Vector3(-0.21, 1.66, 0.19), Vector3(0.095, 0.089, 0.052), "green")
	_sign(breaker, Vector3(0, 2.10, 0.19), "ЭЛЕКТРОЩИТ", 0.0, 0.0048)
	targets[53] = [BREAKER_POINT, "Починить наружный щиток", 41, 0]


func _build_decoy() -> void:
	decoy = _group(self, Vector3.ZERO)
	_box(decoy, Vector3(0, 0.082, 0), Vector3(0.16, 0.15, 0.23), "black")
	_box(decoy, Vector3(-0.053, 0.145, -0.16), Vector3(0.019, 0.026, 0.20), "metal")
	_box(decoy, Vector3(0.017, 0.163, -0.026), Vector3(0.071, 0.016, 0.042), "dash")
	decoy_lens = _box(decoy, Vector3(0.052, 0.17, -0.078), Vector3(0.021, 0.013, 0.018), "signal")
	decoy.hide()


func _landscape() -> void:
	terrain = RidgeTerrain.new()
	add_child(terrain)
	if not route_layout.has("terrain"):
		_box(self, Vector3(8, -0.84, 145), Vector3(322, 1.55, 404), "snow", true)
		return
	terrain.build(route_layout)
	airfield_altitude = float(route_layout.airfield_elevation)
	for coordinates in route_layout.points:
		route_points.append(Vector2(coordinates[0], coordinates[1]))
	var route_size := int(route_layout.route_size)
	for index in range(1, route_size):
		road_links.append(Vector2i(index - 1, index))
	for pair in route_layout.branches:
		road_links.append(Vector2i(pair[0], pair[1]))
	var distance_to_pole := 13.0
	var lamp_index := 0
	for edge in road_links:
		var start := route_points[edge.x]
		var finish := route_points[edge.y]
		var length := start.distance_to(finish)
		var along := (finish - start).normalized()
		var shoulder := along.orthogonal()
		var marked := edge.y < route_size and edge.x + 1 == edge.y
		var road_start := maxf(11.0 - start.y, 0.0) if edge.x == 0 else 0.0
		if marked:
			for offset in range(ceili(road_start) + 3, floori(length - 2), 7):
				var middle := start + along * float(offset)
				_road_piece(middle - along * 0.92, middle + along * 0.92, 0.073, 0.10, "line_paint")
			distance_to_pole = maxf(distance_to_pole, road_start)
			while distance_to_pole < length:
				var side := shoulder if lamp_index % 2 == 0 else -shoulder
				_road_lamp(start + along * distance_to_pole + side * 5.15, -side)
				distance_to_pole += 22.0
				lamp_index += 1
			distance_to_pole -= length
			if edge.x >= 6 and edge.y <= 18:
				_guardrail(start, finish, shoulder)
		else:
			_road_lamp(start.lerp(finish, 0.50) + shoulder * 5.15, -shoulder, 2.35)
	for index in ROUTE_SIGNS:
		var point := route_points[index]
		var approach := route_points[index - 1]
		var toward_player := (approach - point).normalized()
		var at := point + toward_player * 2.0 + toward_player.orthogonal() * 5.7
		var marker := _group(self, _ground_position(at))
		marker.rotation.y = atan2(toward_player.x, toward_player.y)
		_box(marker, Vector3(0, 0.89, 0), Vector3(0.16, 1.78, 0.16), "beam")
		_box(marker, Vector3(0, 1.73, 0), Vector3(3.0, 0.50, 0.14), "wood_light")
		_sign(marker, Vector3(0, 1.73, 0.084), ROUTE_SIGNS[index], 0, 0.0041)
	for coordinates in route_layout.get("service_bays", []):
		var point := Vector2(coordinates[0], coordinates[1])
		var index := route_points.find(point)
		if index <= 0:
			continue
		var toward_driver := (route_points[index - 1] - point).normalized()
		var shoulder := -toward_driver.orthogonal()
		var at := point + shoulder * 5.8
		_road_lamp(at, -shoulder, 4.0)
		var bay := point + shoulder * 3.3
		for offset in [-1.36, 1.36]:
			_road_piece(bay + shoulder * offset - toward_driver * 2.9,
				bay + shoulder * offset + toward_driver * 2.9, 0.09, 0.10, "line_paint")
		var marker := _group(self, _ground_position(at + toward_driver * 1.9))
		marker.rotation.y = atan2(toward_driver.x, toward_driver.y)
		_box(marker, Vector3(0, 1.05, 0), Vector3(0.11, 2.1, 0.11), "metal")
		for side in [-1, 1]:
			_box(marker, Vector3(0, 2.1, side * 0.047), Vector3(1.4, 0.41, 0.085), "metal")
			_sign(marker, Vector3(0, 2.1, side * 0.098), "РЕМОНТ ФАР", 0.0 if side > 0 else PI, 0.0039)
	_runway()
	_mountain_forest()


func _ground_position(point: Vector2, above := 0.0) -> Vector3:
	return Vector3(point.x, terrain.height_at(point) + above, point.y)


func _road_piece(from: Vector2, to: Vector2, width: float, above: float, finish: String, solid := false) -> void:
	var low := _ground_position(from, above)
	var high := _ground_position(to, above)
	var direction := high - low
	var strip := _box(self, (low + high) * 0.5, Vector3(width, 0.085 if solid else 0.010, direction.length()), finish, solid)
	strip.basis = Basis.looking_at(-direction)


func _guardrail(start: Vector2, finish: Vector2, side: Vector2) -> void:
	var middle := start.lerp(finish, 0.5)
	if terrain.height_at(middle + side * 11.0) > terrain.height_at(middle - side * 11.0):
		side = -side
	var direction := (finish - start).normalized()
	var length := start.distance_to(finish)
	var origin := start + side * 7.0
	for offset in range(4, floori(length) - 4, 4):
		var at := origin + direction * offset
		_box(self, _ground_position(at, 0.44), Vector3(0.12, 0.88, 0.15), "guardrail")
		_road_piece(at, at + direction * 4.0, 0.13, 0.74, "guardrail", true)
		if offset % 8 == 4:
			_box(self, _ground_position(at, 0.79), Vector3(0.17, 0.12, 0.17), "amber")


func _road_lamp(point: Vector2, inward: Vector2, height := 3.5) -> void:
	if road_links.any(func(edge): return point.distance_to(Geometry2D.get_closest_point_to_segment(point, route_points[edge.x], route_points[edge.y])) < 4.35):
		return
	var at := _ground_position(point)
	var arm := Vector3(inward.x, 0, inward.y)
	_cylinder(self, at + Vector3.UP * (height * 0.5), 0.057, 0.12, height, "guardrail", 7)
	_box(self, at + Vector3.UP * (height - 0.02) + arm * 0.29, Vector3(0.09, 0.092, 0.64), "guardrail").rotation.y = atan2(inward.x, inward.y)
	var head := at + Vector3.UP * (height - 0.04) + arm * 0.63
	var housing := _box(self, head, Vector3(0.36, 0.13, 0.46), "black")
	housing.rotation.y = atan2(inward.x, inward.y)
	var emitter := _box(housing, Vector3(0, -0.08, 0.02), Vector3(0.29, 0.04, 0.37), "road_lamp")
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := SpotLight3D.new()
	glow.position = head + Vector3.DOWN * 0.14
	glow.light_color = Color("#ffbf83")
	glow.light_energy = 5.5 if height > 3.0 else 3.0
	glow.spot_range = 17.0
	glow.spot_angle = 51.0
	glow.spot_angle_attenuation = 1.35
	add_child(glow)
	glow.look_at(_ground_position(point + inward * 3.1))


func _runway() -> void:
	var level := airfield_altitude
	_box(self, Vector3(43, level - 0.052, AIRFIELD_Z + 49.5), Vector3(14, 0.08, 135), "road")
	for stripe in range(-12, 115, 8):
		_box(self, Vector3(43, level - 0.002, AIRFIELD_Z + stripe), Vector3(0.16, 0.023, 2.15), "line_paint")
		for side in [-1, 1]:
			_box(self, Vector3(43 + side * 7.0, level + 0.10, AIRFIELD_Z + stripe), Vector3(0.19, 0.18, 0.25), "cold")
	_box(self, Vector3(32, level - 0.053, AIRFIELD_Z - 13), Vector3(13, 0.08, 10), "road")
	_box(self, Vector3(37.5, level - 0.054, AIRFIELD_Z - 8.8), Vector3(7.4, 0.08, 4.7), "road")
	var parking_sign := _group(self, Vector3(30.0, level, AIRFIELD_Z - 9.0))
	_box(parking_sign, Vector3(0, 0.71, 0), Vector3(0.13, 1.42, 0.14), "guardrail")
	_box(parking_sign, Vector3(0, 1.40, 0), Vector3(1.94, 0.38, 0.12), "dash")
	_sign(parking_sign, Vector3(0, 1.4, -0.074), "СТОЯНКА", PI, 0.0048)
	_light(self, Vector3(31, level + 3.9, AIRFIELD_Z - 9), Color("#efbb83"), 4.2, 21)
	_light(self, Vector3(41, level + 4.3, AIRFIELD_Z - 3.1), Color("#c5e3ff"), 2.2, 16)
	_light(self, Vector3(48, level + 3.4, AIRFIELD_Z + 1.2), Color("#b1d4fe"), 1.7, 14)
	for x in [24.0, 57.0]:
		_road_lamp(Vector2(x, AIRFIELD_Z + 15.0), Vector2(1 if x < 43 else -1, 0))


func _build_warming_hut() -> void:
	var bounds: Array = route_layout.get("warming_hut", [])
	if bounds.size() != 4:
		return
	var start := Vector2(bounds[0], bounds[1])
	var end := Vector2(bounds[2], bounds[3])
	warming_hut = Rect2(start, end - start)
	var center := warming_hut.get_center()
	var level := airfield_altitude + 0.045
	var size := warming_hut.size
	_box(self, Vector3(center.x, level - 0.075, center.y), Vector3(size.x + 0.19, 0.15, size.y + 0.19), "floor", true)
	_wall_z(start.x, start.y, end.y, level)
	_wall_z(end.x, start.y, end.y, level)
	_wall_x(end.y, start.x, end.x, level)
	_wall_x(start.y, start.x, center.x - 0.86, level)
	_wall_x(start.y, center.x + 0.86, end.x, level)
	_room_door(Vector3(center.x, level, start.y), 0, 1.72)
	_box(self, Vector3(center.x, level + 3.15, center.y), Vector3(size.x + 0.42, 0.33, size.y + 0.48), "beam", true)
	_box(self, Vector3(center.x, level + 3.38, center.y), Vector3(size.x + 0.51, 0.17, size.y + 0.56), "snow")
	_sign(self, Vector3(center.x, level + 2.72, start.y - 0.14), "ОБОГРЕВ", PI, 0.008)
	_light(self, Vector3(center.x, level + 2.56, start.y - 0.42), Color("#ffc387"), 1.55, 6.0)
	var stove := Vector3(end.x - 1.05, level, end.y - 1.0)
	_box(self, stove + Vector3.UP * 0.41, Vector3(0.8, 0.82, 0.58), "metal", true)
	_box(self, stove + Vector3(0.0, 0.43, -0.304), Vector3(0.48, 0.30, 0.026), "amber")
	_cylinder(self, stove + Vector3.UP * 1.96, 0.098, 0.11, 2.31, "black")
	_light(self, stove + Vector3(-0.36, 1.04, -0.38), Color("#ffad61"), 2.3, 8.0)
	_furnish("bench", Vector3(start.x + 0.55, level, center.y), Vector3(1.62, 0.54, 0.46), PI / 2.0)


func _mountain_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 71965
	var trees: Array[Vector4] = []
	for index in 530:
		var point := Vector2(rng.randf_range(-158, 158), rng.randf_range(-46, 439))
		var near_house := point.x > -36 and point.x < 29 and point.y < 22
		var on_apron := point.y > 292 and point.x > 16 and point.x < 67
		if near_house or on_apron:
			continue
		var height := terrain.height_at(point)
		var steep := absf(terrain.height_at(point + Vector2(2, 0)) - height) + absf(terrain.height_at(point + Vector2(0, 2)) - height)
		if steep < 1.65 and (height < 53.0 or rng.randf() < 0.34):
			_add_forest_tree(trees, point, rng)
	for edge in road_links:
		var start := route_points[edge.x]
		var finish := route_points[edge.y]
		var direction := (finish - start).normalized()
		for index in range(1, int(start.distance_to(finish) / 6.5) + 1):
			for side in [-1, 1]:
				var point: Vector2 = (
					start + direction * (index * 6.5 + rng.randf_range(-2.0, 1.0))
					+ direction.orthogonal() * side * rng.randf_range(10.0, 22.0)
				)
				var height := terrain.height_at(point)
				if point.y > 24 and point.y < 301 and (height < 43.0 or (height < 62.0 and rng.randf() < 0.27)):
					_add_forest_tree(trees, point, rng)
	_tree_layer(trees, 0.27, 0.023, 0.039, 0.55, "beam")
	for index in 3:
		var height := 0.42 + index * 0.18
		var width := 0.25 - index * 0.053
		_tree_layer(trees, height, 0.0, width, 0.51, "spruce" if index == 1 else "spruce_dark")
		_tree_layer(trees, height + 0.10, 0.0, width * 0.64, 0.35, "snow")
	for index in 54:
		var point := Vector2(rng.randf_range(-150.0, 138.0), rng.randf_range(120.0, 308.0))
		if road_links.any(func(edge): return point.distance_to(Geometry2D.get_closest_point_to_segment(point, route_points[edge.x], route_points[edge.y])) < 8.5):
			continue
		var scale := rng.randf_range(0.8, 3.2)
		var stone := _cylinder(self, _ground_position(point, scale * 0.25), scale * 0.31, scale * 0.87, scale, "slate", 6)
		stone.rotation = Vector3(0.09, rng.randf() * TAU, -0.20)
		stone.scale.z = 0.64


func _add_forest_tree(trees: Array[Vector4], point: Vector2, rng: RandomNumberGenerator) -> void:
	if road_links.any(func(edge): return point.distance_to(Geometry2D.get_closest_point_to_segment(point, route_points[edge.x], route_points[edge.y])) < 8.5):
		return
	var height := rng.randf_range(3.8, 10.2)
	trees.append(Vector4(point.x, point.y, height, rng.randf_range(0.0, TAU)))
	var trunk := StaticBody3D.new()
	add_child(trunk)
	trunk.position = _ground_position(point, 0.97)
	var collider := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.height = 2.2
	cylinder.radius = 0.19
	collider.shape = cylinder
	trunk.add_child(collider)


func _tree_layer(trees: Array[Vector4], height: float, top: float, bottom: float, length: float, material: String) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = length
	shape.radial_segments = 7
	shape.rings = 0
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = trees.size()
	for index in trees.size():
		var tree := trees[index]
		var basis := Basis(Vector3.UP, tree.w).scaled(Vector3.ONE * tree.z)
		batch.set_instance_transform(index, Transform3D(basis, _ground_position(Vector2(tree.x, tree.y), height * tree.z - 0.055)))
	var group := MultiMeshInstance3D.new()
	group.multimesh = batch
	group.material_override = palette[material]
	add_child(group)


func _tree(at: Vector3, height: float) -> void:
	_cylinder(self, at + Vector3.UP * height * 0.27, 0.10, 0.18, height * 0.55, "beam", 6)
	for i in 3:
		var y := height * (0.42 + i * 0.18)
		var radius := height * (0.27 - i * 0.052)
		_cylinder(self, at + Vector3.UP * y, 0, radius, height * 0.51, "spruce" if i == 1 else "spruce_dark", 7)
		_cylinder(self, at + Vector3.UP * (y + height * 0.12), 0, radius * 0.58, height * 0.29, "snow", 7)


func _build_car() -> void:
	car = _group(self, Vector3(18.4, 0, 4.6))
	vehicle_scale = float(route_layout.get("vehicle_scale", 1.0))
	car.scale = Vector3.ONE * vehicle_scale
	chassis_base = _group(car, Vector3.ZERO)
	chassis = _group(chassis_base, Vector3.ZERO)
	wheel_set = _group(car, Vector3.ZERO)
	tire_mesh = _build_raptor_tire()
	rim_lip = TorusMesh.new()
	rim_lip.inner_radius = 0.175
	rim_lip.outer_radius = 0.206
	rim_lip.rings = 10
	rim_lip.ring_segments = 40
	for index in 4:
		var side := -1.0 if index < 2 else 1.0
		var anchor := Vector3(side * 0.744, RAPTOR_WHEEL_RADIUS, 1.47 if index % 2 == 0 else -1.256)
		var steering_pivot := _group(wheel_set, anchor)
		steering_pivot.name = ["WheelFrontRight", "WheelRearRight", "WheelFrontLeft", "WheelRearLeft"][index] + "Steering"
		wheels.append(steering_pivot)
		wheel_hubs.append(_raptor_wheel(steering_pivot, side))
	for side in [-1, 1]:
		var beam := SpotLight3D.new()
		beam.light_color = Color("#fff1d2")
		beam.light_energy = 6.2
		beam.spot_range = 48.0
		beam.spot_angle = 30.0
		beam.spot_angle_attenuation = 1.25
		beam.visible = false
		chassis.add_child(beam)
		beam.basis = Basis.looking_at(Vector3(0.025 * side, -0.092, 1.0))
		headlights.append(beam)
		var rear := SpotLight3D.new()
		rear.light_color = Color("#ff292b")
		rear.spot_range = 5.4
		rear.spot_angle = 58.0
		rear.spot_angle_attenuation = 1.5
		rear.visible = false
		chassis.add_child(rear)
		rear.basis = Basis.looking_at(Vector3(0.09 * side, -0.41, -1.0))
		rear_lamps.append(rear)
	_build_interior()
	for index in 2:
		var door := MeshInstance3D.new()
		door.hide()
		add_child(door)
		thrown_doors.append(door)
	_select_vehicle(0)


func _select_vehicle(model: int) -> void:
	if model == vehicle_model:
		return
	vehicle_model = model
	if is_instance_valid(pickup_model):
		chassis.remove_child(pickup_model)
		pickup_model.queue_free()
	var suv := model == 1
	pickup_model = (LAND_CRUISER_SCENE if suv else RAPTOR_SCENE).instantiate()
	chassis.add_child(pickup_model)
	pickup_model.visible = not interior.visible
	truck_doors.clear()
	for name in ["DoorLeft", "DoorRight"]:
		var door := pickup_model.find_child(name) as MeshInstance3D
		truck_doors.append(door)
		var thrown := thrown_doors[truck_doors.size() - 1]
		thrown.mesh = door.mesh if door != null else null
		thrown.hide()
	headlight_lenses.clear()
	if suv:
		for lens_name in ["HeadlightLeft", "HeadlightRight"]:
			headlight_lenses.append(pickup_model.find_child(lens_name) as MeshInstance3D)
		var rear_mesh := pickup_model.find_child("RearLenses") as MeshInstance3D
		rear_lens = rear_mesh.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		rear_mesh.material_override = rear_lens
	else:
		for wheel_name in ["WheelFrontRight", "WheelRearRight", "WheelFrontLeft", "WheelRearLeft"]:
			(pickup_model.find_child(wheel_name) as Node3D).hide()
		var body := pickup_model.find_child("Body") as MeshInstance3D
		for surface in body.mesh.get_surface_count():
			var material := body.mesh.surface_get_material(surface) as StandardMaterial3D
			if material == null:
				continue
			if material.resource_name == "RaptorHeadlight":
				var lenses := material.duplicate() as StandardMaterial3D
				lenses.emission_enabled = false
				body.set_surface_override_material(surface, lenses)
			elif material.resource_name == "Material.011":
				rear_lens = material.duplicate() as StandardMaterial3D
				body.set_surface_override_material(surface, rear_lens)
	rear_lens.emission = Color("#ff252d")
	for index in headlights.size():
		var side := -1.0 if index == 0 else 1.0
		headlights[index].position = Vector3(side * 0.67, 0.93, 2.42) if suv else Vector3(side * 0.67, 0.82, 2.21)
		rear_lamps[index].position = Vector3(side * 0.72, 0.99, -2.34) if suv else Vector3(side * 0.73, 0.81, -2.21)
		if not suv:
			var lens := _box(pickup_model, headlights[index].position + Vector3(0, 0, 0.018), Vector3(0.22, 0.048, 0.033), "cold")
			headlight_lenses.append(lens)


func _build_raptor_tire() -> ArrayMesh:
	const SEGMENTS := 48
	var profile := [
		Vector2(-0.104, 0.187), Vector2(-0.132, 0.216), Vector2(-0.137, 0.278),
		Vector2(-0.124, 0.315), Vector2(-0.091, 0.336), Vector2(-0.058, RAPTOR_WHEEL_RADIUS),
		Vector2(0.058, RAPTOR_WHEEL_RADIUS), Vector2(0.091, 0.336), Vector2(0.124, 0.315),
		Vector2(0.137, 0.278), Vector2(0.132, 0.216), Vector2(0.104, 0.187),
	]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for section: Vector2 in profile:
		for index in SEGMENTS + 1:
			var turn := float(index) / SEGMENTS
			var angle := turn * TAU
			surface.set_uv(Vector2(turn, (section.x + 0.137) / 0.274))
			surface.add_vertex(Vector3(section.x, cos(angle) * section.y, sin(angle) * section.y))
	for row in profile.size():
		for index in SEGMENTS:
			var a := row * (SEGMENTS + 1) + index
			var b := ((row + 1) % profile.size()) * (SEGMENTS + 1) + index
			for vertex in [a, b, a + 1, b, b + 1, a + 1]:
				surface.add_index(vertex)
	surface.generate_normals()
	return surface.commit()


func _raptor_wheel(parent: Node3D, side: float) -> Node3D:
	var hub := _group(parent, Vector3.ZERO)
	var rubber := MeshInstance3D.new()
	rubber.mesh = tire_mesh
	rubber.material_override = palette["wheel_rubber"]
	hub.add_child(rubber)
	_cylinder(hub, Vector3.ZERO, 0.191, 0.191, 0.239, "wheel_barrel", 32).rotation.z = PI / 2
	_mesh(hub, rim_lip, Vector3(side * 0.132, 0, 0), "wheel_face").rotation.z = PI / 2
	_cylinder(hub, Vector3(side * 0.133, 0, 0), 0.077, 0.077, 0.030, "wheel_hub", 24).rotation.z = PI / 2
	for index in 6:
		var angle := float(index) * TAU / 6.0
		var radial := Vector3(0, sin(angle), cos(angle))
		var face := Vector3(side * 0.139, 0, 0)
		var spoke := _box(hub, face + radial * 0.12, Vector3(0.031, 0.047, 0.14), "wheel_face")
		spoke.rotation.x = -angle
		_cylinder(hub, face + Vector3(side * 0.025, 0, 0) + radial * 0.046, 0.008, 0.009, 0.013, "wheel_face", 6).rotation.z = PI / 2
	return hub


func _build_interior() -> void:
	interior = _group(chassis, Vector3.ZERO)
	_box(interior, Vector3(0, 0.64, -0.24), Vector3(1.76, 0.16, 2.85), "dash")
	_box(interior, Vector3(0, 1.59, -0.09), Vector3(1.76, 0.10, 1.92), "seat")
	_box(interior, Vector3(0, 0.94, 1.02), Vector3(1.75, 0.31, 0.43), "dash").rotation.x = -0.10
	_box(interior, Vector3(0, 1.095, 1.19), Vector3(1.71, 0.077, 0.29), "seat")
	_box(interior, Vector3(0, 0.88, 1.82), Vector3(1.72, 0.15, 1.02), "black")
	_box(interior, Vector3(0, 1.04, 1.08), Vector3(0.31, 0.16, 0.078), "glass")
	_box(interior, Vector3(0, 1.025, 1.027), Vector3(0.25, 0.10, 0.041), "black")
	_sign(interior, Vector3(0, 1.030, 1.0), "РАЦИЯ  •  04", PI, 0.0013, Color("#79b69b"))
	_box(interior, Vector3(0, 0.85, 0.39), Vector3(0.21, 0.26, 1.15), "dash")
	_box(interior, Vector3(-0.015, 1.02, 0.56), Vector3(0.09, 0.17, 0.08), "trim").rotation.x = 0.32
	_box(interior, Vector3(0, 1.40, -1.21), Vector3(1.73, 0.08, 0.10), "dash")
	_box(interior, Vector3(0, 1.28, -1.32), Vector3(1.73, 0.32, 0.10), "seat")
	_box(interior, Vector3(0, 1.47, 1.23), Vector3(0.28, 0.083, 0.045), "glass")
	for side in [-1.0, 1.0]:
		var door := _group(interior, Vector3.ZERO)
		cabin_doors.append(door)
		_box(interior, Vector3(side * 0.88, 0.90, -0.73), Vector3(0.105, 0.40, 0.90), "dash")
		_box(door, Vector3(side * 0.88, 0.90, 0.41), Vector3(0.105, 0.40, 1.38), "dash")
		_box(door, Vector3(side * 0.825, 1.025, 0.10), Vector3(0.057, 0.075, 0.88), "trim")
		_box(door, Vector3(side * 0.785, 0.975, 0.24), Vector3(0.051, 0.068, 0.22), "metal")
		_box(door, Vector3(side * 0.89, 1.20, 0.85), Vector3(0.10, 0.12, 0.20), "suit")
		_box(door, Vector3(side * 0.96, 1.23, 0.92), Vector3(0.14, 0.095, 0.054), "glass")
		for slat in 4:
			_box(interior, Vector3(side * 0.63, 1.05 + slat * 0.018, 1.037), Vector3(0.22, 0.009, 0.025), "black")
		_box(interior, Vector3(side * 0.845, 1.34, 1.08), Vector3(0.096, 0.60, 0.095), "dash").rotation.x = 0.46
		_box(interior, Vector3(side * 0.853, 1.32, -0.31), Vector3(0.09, 0.49, 0.12), "seat")
		_box(interior, Vector3(side * 0.42, 0.78, 0.34), Vector3(0.55, 0.15, 0.53), "seat")
		_box(interior, Vector3(side * 0.42, 1.00, 0.04), Vector3(0.55, 0.58, 0.15), "seat").rotation.x = -0.15
		_box(interior, Vector3(side * 0.42, 1.31, -0.01), Vector3(0.28, 0.24, 0.14), "trim")
		_box(interior, Vector3(side * 0.42, 0.81, -0.77), Vector3(0.67, 0.16, 0.53), "seat")
		_box(interior, Vector3(side * 0.42, 1.06, -1.08), Vector3(0.66, 0.56, 0.14), "seat").rotation.x = -0.13
		_box(interior, Vector3(side * 0.39, 1.37, -1.11), Vector3(0.27, 0.19, 0.14), "trim")
		var belt := _box(interior, Vector3(side * 0.63, 1.16, -0.025), Vector3(0.041, 0.57, 0.051), "suit")
		belt.rotation.z = side * 0.17
	steering_wheel = _group(interior, Vector3(0.41, 1.065, 0.725))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.153
	ring.outer_radius = 0.186
	ring.rings = 24
	ring.ring_segments = 12
	_mesh(steering_wheel, ring, Vector3.ZERO, "black").rotation.x = PI / 2
	_box(steering_wheel, Vector3.ZERO, Vector3(0.31, 0.041, 0.034), "black")
	_box(steering_wheel, Vector3(0, -0.085, 0), Vector3(0.041, 0.15, 0.034), "black")
	_box(steering_wheel, Vector3.ZERO, Vector3(0.13, 0.085, 0.047), "seat")
	driving_gloves = _group(steering_wheel, Vector3.ZERO)
	for side in [-1, 1]:
		var wrist := _group(driving_gloves, Vector3(side * 0.159, 0.064, -0.04))
		wrist.rotation.z = side * -0.42
		_box(wrist, Vector3(side * 0.045, -0.079, -0.11), Vector3(0.090, 0.09, 0.225), "suit").rotation.x = 0.48
		_box(wrist, Vector3(0, 0, -0.018), Vector3(0.088, 0.095, 0.106), "seat")
		_box(wrist, Vector3(-side * 0.040, 0.025, 0.018), Vector3(0.042, 0.044, 0.076), "black")
	_box(interior, Vector3(0.41, 1.15, 1.020), Vector3(0.32, 0.12, 0.053), "glass")
	speed_display = _sign(interior, Vector3(0.41, 1.16, 0.989), "0  км/ч", PI, 0.00148, Color("#92d9ad"))
	_light(interior, Vector3(0.10, 1.38, 0.28), Color("#8caeed"), 0.14, 2.1)
	interior.hide()


func _wheel(parent: Node3D, at: Vector3) -> Node3D:
	var wheel := _group(parent, at)
	_cylinder(wheel, Vector3.ZERO, 0.40, 0.40, 0.29, "black", 14).rotation.z = PI / 2
	_cylinder(wheel, Vector3.ZERO, 0.22, 0.22, 0.302, "metal", 12).rotation.z = PI / 2
	_cylinder(wheel, Vector3.ZERO, 0.08, 0.08, 0.32, "brass", 8).rotation.z = PI / 2
	return wheel


func _build_plane() -> void:
	plane = _group(self, Vector3(43, airfield_altitude, AIRFIELD_Z))
	plane.rotation.y = PI
	var airframe := AIRCRAFT_SCENE.instantiate()
	plane.add_child(airframe)
	airframe_body = airframe.find_child("Body") as MeshInstance3D
	_sign(plane, Vector3(-0.65, 1.43, 0.82), "СЕВЕР-12", -PI / 2, 0.0045, Color("#fff4d1"))
	for index in 12:
		plane_pieces.append(airframe.find_child("Part%02d" % index))
	damaged_wing = plane_pieces[1] as MeshInstance3D
	targets[15] = [PLANE_POINT + Vector3.UP * airfield_altitude, "Починить самолёт", 15, 0]


func _round(parent: Node3D, at: Vector3, size: Vector3, material: String) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 14
	sphere.rings = 8
	var shape := _mesh(parent, sphere, at, material)
	shape.scale = size
	return shape


func _bigfoot(parent: Node3D) -> BigfootRig:
	var model := BigfootRig.new()
	parent.add_child(model)
	model.torso = _group(model, Vector3(0, 1.25, 0.02))
	var torso := model.torso
	_round(torso, Vector3(0, 0.20, 0.055), Vector3(0.81, 0.75, 0.64), "fur_shadow")
	_round(torso, Vector3(0, 0.55, 0.048), Vector3(1.14, 1.17, 0.85), "fur")
	_round(torso, Vector3(0, 0.52, -0.226), Vector3(0.82, 0.91, 0.39), "fur_shadow")
	_round(torso, Vector3(0, 0.87, 0.20), Vector3(0.96, 0.78, 0.56), "fur")
	_bigfoot_head(model)
	for index in 2:
		var side := -1.0 if index == 0 else 1.0
		var shoulder := _group(torso, Vector3(side * 0.474, 0.84, -0.035))
		_round(shoulder, Vector3(side * 0.058, -0.11, 0.061), Vector3(0.50, 0.72, 0.53), "fur")
		_round(shoulder, Vector3(0, -0.34, 0.023), Vector3(0.40, 0.67, 0.42), "fur")
		var elbow := _group(shoulder, Vector3.DOWN * BigfootRig.UPPER_ARM)
		_round(elbow, Vector3(0, -0.181, 0.018), Vector3(0.37, 0.71, 0.38), "fur")
		var hand := _group(elbow, Vector3.DOWN * BigfootRig.FOREARM)
		_bigfoot_hand(hand)
		model.shoulders.append(shoulder)
		model.elbows.append(elbow)
		model.hands.append(hand)

		var hip := _group(model, Vector3(side * 0.245, 1.13, 0.08))
		_round(hip, Vector3(0, -0.213, 0), Vector3(0.49, 0.69, 0.49), "fur")
		var knee := _group(hip, Vector3.DOWN * BigfootRig.THIGH)
		_round(knee, Vector3(0, -0.202, 0.027), Vector3(0.39, 0.61, 0.37), "fur")
		_round(knee, Vector3(0, 0.018, -0.012), Vector3(0.39, 0.275, 0.35), "fur")
		var foot := _group(knee, Vector3.DOWN * BigfootRig.SHIN)
		_round(foot, Vector3(0, -0.043, -0.126), Vector3(0.37, 0.16, 0.53), "yeti_skin")
		for toe in 4:
			var x := (float(toe) - 1.5) * 0.076
			_round(foot, Vector3(x, -0.059, -0.31 + absf(x) * 0.26), Vector3(0.082, 0.102, 0.159), "yeti_skin")
		model.hips.append(hip)
		model.knees.append(knee)
		model.feet.append(foot)

		for tuft in 8:
			var across := side * (0.28 + float(tuft % 4) * 0.11)
			var height := 1.03 - float(tuft % 4) * 0.105
			var depth := 0.09 + float(tuft / 4) * 0.16
			var fur := _cylinder(torso, Vector3(across, height, depth), 0, 0.113, 0.44 + (tuft % 3) * 0.035,
				"fur" if tuft % 3 == 0 else "fur_frost", 6)
			fur.rotation = Vector3(2.1 + float(tuft % 3) * 0.15, 0, -side * (0.45 + float(tuft % 4) * 0.09))
		for tuft in 3:
			var fringe := _cylinder(elbow, Vector3(side * 0.123, -0.17 - tuft * 0.1, 0.084), 0, 0.093, 0.34, "fur_shadow", 6)
			fringe.rotation = Vector3(2.60, 0.2, -side * 0.46)
	model.attach_skin(BIGFOOT_SKIN)
	model.pose(1.0, 0.0, false, 0.0, -1.0)
	return model


func _bigfoot_face() -> ArrayMesh:
	const COLS := 28
	const ROWS := 20
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in ROWS:
		for col in COLS:
			for corner in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := float(col + corner.x) / COLS
				var v := float(row + corner.y) / ROWS
				var cheek := pow(sin(PI * v), 0.58)
				var x := (u * 2.0 - 1.0) * (0.135 + 0.154 * cheek)
				var y := -0.188 + v * 0.42
				var orbit := exp(-pow((absf(x) - 0.124) / 0.055, 2.0) - pow((y - 0.073) / 0.047, 2.0))
				var brow := exp(-pow((absf(x) - 0.132) / 0.115, 2.0) - pow((y - 0.127 + x * 0.12) / 0.045, 2.0))
				var muzzle := exp(-pow(x / 0.19, 2.0) - pow((y + 0.084) / 0.074, 2.0))
				var edges := pow(absf(u * 2.0 - 1.0), 1.9) * 0.17 + pow(absf(v * 2.0 - 1.0), 3.0) * 0.084
				var z := -0.319 + edges + orbit * 0.025 - brow * 0.032 - muzzle * 0.026
				surface.set_uv(Vector2(u, v))
				surface.add_vertex(Vector3(x, y, z))
	surface.index()
	surface.generate_normals()
	return surface.commit()


func _bigfoot_head(model: BigfootRig) -> void:
	var head := _group(model.torso, Vector3(0, 1.025, -0.158))
	model.head = head
	_round(head, Vector3(0, 0.060, 0.026), Vector3(0.66, 0.63, 0.57), "fur")
	if bigfoot_face_mesh == null:
		bigfoot_face_mesh = _bigfoot_face()
	var visage := MeshInstance3D.new()
	visage.mesh = bigfoot_face_mesh
	visage.material_override = palette["yeti_skin"]
	head.add_child(visage)
	_round(head, Vector3(0, 0.015, -0.326), Vector3(0.128, 0.116, 0.116), "yeti_skin")
	_round(head, Vector3(0, -0.104, -0.321), Vector3(0.30, 0.057, 0.095), "yeti_skin")
	_round(head, Vector3(0, -0.151, -0.309), Vector3(0.263, 0.090, 0.11), "yeti_mouth")
	var jaw := _group(head, Vector3(0, -0.142, -0.195))
	model.jaw = jaw
	_round(jaw, Vector3(0, -0.052, -0.086), Vector3(0.341, 0.127, 0.255), "yeti_skin")
	_round(jaw, Vector3(0, -0.100, -0.026), Vector3(0.358, 0.172, 0.265), "fur_shadow")
	for side in [-1.0, 1.0]:
		_round(head, Vector3(side * 0.032, -0.014, -0.375), Vector3(0.032, 0.020, 0.018), "black")
		var lid := _round(head, Vector3(side * 0.126, 0.071, -0.269), Vector3(0.118, 0.050, 0.059), "fur_shadow")
		lid.rotation.z = side * 0.16
		_round(head, Vector3(side * 0.116, 0.069, -0.296), Vector3(0.039, 0.022, 0.028), "yeti_eye")
		_round(head, Vector3(side * 0.115, 0.069, -0.309), Vector3(0.014, 0.019, 0.011), "black")
		var brow := _round(head, Vector3(side * 0.133, 0.143, -0.287), Vector3(0.189, 0.046, 0.070), "fur_shadow")
		brow.rotation.z = side * (0.19 if side < 0 else 0.28)
		_round(head, Vector3(side * 0.278, -0.067, -0.051), Vector3(0.16, 0.31, 0.29), "fur")
		for tuft in 3:
			var beard := _cylinder(head, Vector3(side * (0.207 + tuft * 0.038), -0.146, -0.125 + tuft * 0.073),
				0, 0.082, 0.275 - tuft * 0.033, "fur_shadow", 6)
			beard.rotation = Vector3(PI - 0.24, 0, side * 0.19)
		var canine := _cylinder(head, Vector3(side * 0.097, -0.134, -0.350), 0.006, 0.015, 0.046, "yeti_bone", 7)
		canine.rotation = Vector3(PI + 0.13, 0, side * 0.12)
		for tooth in 3:
			var x: float = side * (0.023 + tooth * 0.024)
			_round(head, Vector3(x, -0.128, -0.360 + absf(x) * 0.19), Vector3(0.021, 0.028, 0.022), "yeti_bone")
		_cylinder(jaw, Vector3(side * 0.074, -0.020, -0.191), 0.005, 0.015, 0.038, "yeti_bone", 7)


func _bigfoot_hand(hand: Node3D) -> void:
	_round(hand, Vector3(0, -0.087, 0.015), Vector3(0.248, 0.213, 0.199), "yeti_skin")
	for finger in 4:
		var x := (float(finger) - 1.5) * 0.049
		var length := 0.163 - absf(x) * 0.55
		_round(hand, Vector3(x, -0.171, -0.031), Vector3(0.058, length, 0.063), "yeti_skin").rotation.x = 0.37
		var claw := _cylinder(hand, Vector3(x, -0.246 + absf(x) * 0.31, -0.064),
			0, 0.017, 0.049, "yeti_bone", 5)
		claw.rotation.x = PI + 0.45


func _build_flight() -> void:
	cockpit = _group(self, Vector3.ZERO)
	_box(cockpit, Vector3(0, -0.57, -1.02), Vector3(2.52, 0.44, 0.55), "black").rotation.x = -0.17
	_box(cockpit, Vector3(0, 0.58, -1.21), Vector3(2.52, 0.17, 0.15), "metal")
	for side in [-1, 1]:
		_box(cockpit, Vector3(side * 0.94, 0.06, -1.18), Vector3(0.11, 1.21, 0.17), "metal").rotation.z = side * 0.22
	for index in 5:
		_box(cockpit, Vector3(-0.35 + index * 0.16, -0.39, -1.22), Vector3(0.07, 0.058, 0.048), "signal" if index % 2 else "amber")
	flight_fire = _group(plane, Vector3(-1.92, 2.02, -2.77))
	for index in 8:
		var flame := _cylinder(flight_fire, Vector3(index * 0.18, index % 3 * 0.15, index * 0.042), 0, 0.24, 0.91, "signal" if index % 2 == 0 else "amber", 6)
		flame.rotation.z = 0.59
	_light(flight_fire, Vector3.ZERO, Color("#ff793b"), 3.5, 7.5)
	flight_creature = _bigfoot(self)
	flight_creature.rotation.y = PI
	flight_creature.scale = Vector3.ONE * 0.65


func _build_items() -> void:
	var key := _item_key(Vector3(-6.54, 1.32, -8.52))
	supplies.append(key)
	for index in 6:
		var item: Node3D
		if index == 0:
			item = _item_key(Vector3.ZERO)
		elif index < 5:
			item = _raptor_wheel(self, 1.0)
			item.scale = Vector3.ONE * 0.73
		else:
			item = _group(self, Vector3.ZERO)
			_box(item, Vector3.ZERO, Vector3(0.33, 0.46, 0.22), "red")
			_box(item, Vector3(0.07, 0.26, 0), Vector3(0.13, 0.09, 0.14), "black")
			_box(item, Vector3(0, -0.016, 0.115), Vector3(0.21, 0.08, 0.015), "cream")
		supplies.append(item)
	for index in PART_NAMES.size():
		var item := _group(self, Vector3.ZERO)
		if index in [1, 2, 5, 6]:
			_box(item, Vector3.ZERO, Vector3(1.1, 0.16, 0.41), "wing").rotation.z = 0.20
			_box(item, Vector3(0.44, 0.09, 0), Vector3(0.24, 0.17, 0.43), "red").rotation.z = 0.20
		elif index == 9:
			_wheel(item, Vector3.ZERO).scale = Vector3.ONE * 0.6
		elif index == 4:
			_box(item, Vector3.ZERO, Vector3(0.89, 0.11, 0.12), "black").rotation.y = PI / 4
			_cylinder(item, Vector3.ZERO, 0.18, 0.19, 0.16, "metal")
		else:
			_box(item, Vector3.ZERO, Vector3(0.52, 0.42, 0.44), "metal")
			_box(item, Vector3(0, -0.04, 0.23), Vector3(0.39, 0.12, 0.05), "brass")
			for x in [-0.15, 0.15]:
				_cylinder(item, Vector3(x, 0.16, 0.03), 0.10, 0.10, 0.26, "black")
		parts.append(item)


func _item_key(at: Vector3) -> Node3D:
	var key := _group(self, at)
	_box(key, Vector3(0, 0.022, 0), Vector3(0.24, 0.044, 0.036), "brass")
	_box(key, Vector3(0.1, -0.01, 0), Vector3(0.035, 0.07, 0.036), "brass")
	_cylinder(key, Vector3(-0.12, 0.02, 0), 0.062, 0.062, 0.04, "brass").rotation.x = PI / 2
	return key


func _build_lobby() -> void:
	var station := _group(self, Vector3(-111, 0, 0))
	_box(station, Vector3(0, -0.16, 0), Vector3(15, 0.32, 21), "floor")
	_box(station, Vector3(-5.1, 2.2, -5.3), Vector3(5.8, 4.4, 0.4), "pine")
	_box(station, Vector3(6.68, 2.2, -5.3), Vector3(2.64, 4.4, 0.4), "pine")
	_box(station, Vector3(1.58, 0.61, -5.3), Vector3(7.6, 1.22, 0.4), "pine")
	_box(station, Vector3(1.58, 4.03, -5.3), Vector3(7.6, 0.75, 0.4), "pine")
	for x in [-2.20, -0.32, 1.57, 3.46, 5.37]:
		_box(station, Vector3(x, 2.46, -5.15), Vector3(0.14, 2.5, 0.23), "beam")
	for y in [1.22, 2.73, 3.65]:
		_box(station, Vector3(1.58, y, -5.13), Vector3(7.68, 0.17, 0.31), "wood_light")
	_box(station, Vector3(0, 4.25, 0.2), Vector3(15.7, 0.28, 11.5), "beam")
	_box(station, Vector3(-6.4, 2.2, 0.5), Vector3(0.32, 4.4, 13), "wood")
	for height in [0.1, 0.69, 1.32, 1.95, 2.58, 3.21, 3.84]:
		_box(station, Vector3(-5.11, height, -5.05), Vector3(5.75, 0.06, 0.07), "beam")
	_box(station, Vector3(-3.65, 1.11, -4.83), Vector3(2.4, 2.22, 0.8), "slate")
	_box(station, Vector3(-3.65, 0.72, -4.37), Vector3(1.55, 0.9, 0.12), "black")
	_box(station, Vector3(-3.65, 0.48, -4.28), Vector3(1.27, 0.17, 0.13), "signal")
	_light(station, Vector3(-3.65, 0.91, -4.1), Color("#ff8e43"), 4.0, 9)
	_box(station, Vector3(-1.66, 0.01, 0.3), Vector3(4.8, 0.029, 5.7), "red")
	for x in [-3.81, -3.68, 0.31, 0.45]:
		_box(station, Vector3(x, 0.028, 0.3), Vector3(0.048, 0.018, 5.48), "cream")
	for index in 9:
		_box(station, Vector3(-5.38, 0.17 + (index / 3) * 0.20, -4.61 + (index % 3) * 0.28), Vector3(0.85, 0.16, 0.21), "wood_light")
	_box(station, Vector3(1.0, -0.32, -14.0), Vector3(43, 0.53, 18), "snow")
	for point in [Vector3(-1, 0, -13), Vector3(5, 0, -17), Vector3(10, 0, -13), Vector3(-8, 0, -19)]:
		_tree(station.position + point, 3.9)
	for summit in [Vector3(-15, -5, -33), Vector3(1, -4, -39), Vector3(19, -5, -34)]:
		_cylinder(station, summit + Vector3.UP * 3.0, 0.1, 18, 18, "slate", 6)
		_cylinder(station, summit + Vector3.UP * 9.0, 0.05, 6, 6, "snow", 6)
	_box(station, Vector3(0.4, 0.85, 0.3), Vector3(3.16, 0.18, 1.45), "wood_light")
	for x in [-0.95, 1.75]:
		_box(station, Vector3(x, 0.4, 0.3), Vector3(0.19, 0.8, 1.1), "beam")
	_box(station, Vector3(0.22, 0.99, 0.26), Vector3(1.11, 0.018, 0.69), "paper").rotation.y = 0.19
	_box(station, Vector3(-0.65, 1.09, 0.21), Vector3(0.42, 0.33, 0.37), "black")
	_box(station, Vector3(-0.61, 1.44, 0.21), Vector3(0.039, 0.51, 0.04), "metal").rotation.z = 0.12
	_box(station, Vector3(-0.64, 1.13, 0.39), Vector3(0.13, 0.064, 0.035), "green")
	_light(station, Vector3(1.2, 2.6, 1.6), Color("#9cc7ff"), 2.4, 10)


func _travel_bag_shape() -> ArrayMesh:
	var profile := [
		Vector3(0.280, -0.170, 0.100), Vector3(0.321, -0.144, 0.131),
		Vector3(0.329, -0.106, 0.143), Vector3(0.326, 0.090, 0.139),
		Vector3(0.307, 0.141, 0.114), Vector3(0.278, 0.163, 0.088),
	]
	var corners: Array[Vector2] = [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	const CORNER_VERTICES := 4
	const RING_SIZE := CORNER_VERTICES * 4
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: Vector3 in profile:
		var radius := minf(0.067, row.z * 0.58)
		for corner in corners.size():
			for index in CORNER_VERTICES:
				var angle := (corner + float(index) / (CORNER_VERTICES - 1)) * PI * 0.5
				var x := corners[corner].x * (row.x - radius) + cos(angle) * radius
				var z := corners[corner].y * (row.z - radius) + sin(angle) * radius
				surface.add_vertex(Vector3(x, row.y, z))
	var bottom := profile.size() * RING_SIZE
	var top := bottom + 1
	surface.add_vertex(Vector3(0, profile.front().y, 0))
	surface.add_vertex(Vector3(0, profile.back().y, 0))
	for index in RING_SIZE:
		var next := (index + 1) % RING_SIZE
		for row in range(1, profile.size()):
			var lower := (row - 1) * RING_SIZE
			var upper := row * RING_SIZE
			for vertex in [lower + index, lower + next, upper + index, lower + next, upper + next, upper + index]:
				surface.add_index(vertex)
		var uppermost := (profile.size() - 1) * RING_SIZE
		for vertex in [bottom, next, index, top, uppermost + index, uppermost + next]:
			surface.add_index(vertex)
	surface.generate_normals()
	return surface.commit()


func _bag_ribbon(parent: Node3D, points: PackedVector3Array, width: float, across_hint: Vector3, material: String) -> void:
	for index in range(1, points.size()):
		var from := points[index - 1]
		var to := points[index]
		var along := (to - from).normalized()
		var across := (across_hint - along * across_hint.dot(along)).normalized()
		var ribbon := _box(parent, (from + to) * 0.5, Vector3(width, from.distance_to(to) + 0.009, 0.014), material)
		ribbon.basis = Basis(across, along, across.cross(along))


func _add_travel_bag(model: Node3D) -> void:
	var bag := _group(model, Vector3(0.298, 0.795, 0.335))
	bag.name = "TravelBag"
	bag.rotation = Vector3(0.015, -0.16, -0.13)
	if travel_bag_mesh == null:
		travel_bag_mesh = _travel_bag_shape()
	var body := MeshInstance3D.new()
	body.mesh = travel_bag_mesh
	body.material_override = palette["pack_body"]
	bag.add_child(body)

	_box(bag, Vector3(0, 0.163, 0.0), Vector3(0.51, 0.011, 0.028), "pack_edge")
	_box(bag, Vector3(0.11, 0.174, 0.002), Vector3(0.041, 0.012, 0.017), "pack_metal")
	_box(bag, Vector3(0, -0.018, 0.143), Vector3(0.42, 0.15, 0.024), "pack_edge")
	_box(bag, Vector3(0, 0.058, 0.159), Vector3(0.34, 0.010, 0.016), "pack_webbing")
	_box(bag, Vector3(-0.10, 0.061, 0.169), Vector3(0.036, 0.019, 0.012), "pack_metal")
	for side in [-1.0, 1.0]:
		var handle := _group(bag, Vector3.ZERO)
		handle.name = "RearHandle" if side < 0 else "FrontHandle"
		_bag_ribbon(handle, PackedVector3Array([
			Vector3(-0.189, 0.078, side * 0.125), Vector3(-0.148, 0.196, side * 0.108),
			Vector3(-0.102, 0.248, side * 0.074), Vector3(0.102, 0.248, side * 0.074),
			Vector3(0.148, 0.196, side * 0.108), Vector3(0.189, 0.078, side * 0.125),
		]), 0.042, Vector3.UP, "pack_webbing")
		for x in [-0.185, 0.185]:
			_box(bag, Vector3(x, -0.015, side * 0.143), Vector3(0.049, 0.213, 0.018), "pack_webbing")
		_box(bag, Vector3(side * 0.310, 0.066, 0.034), Vector3(0.032, 0.040, 0.058), "pack_metal")

	var strap := _group(model, Vector3.ZERO)
	strap.name = "ShoulderStrap"
	_bag_ribbon(strap, PackedVector3Array([
		bag.transform * Vector3(-0.316, 0.066, 0.034),
		Vector3(-0.116, 1.165, 0.262), Vector3(-0.185, 1.342, 0.203),
		Vector3(-0.191, 1.390, 0.123), Vector3(-0.181, 1.393, -0.122),
		Vector3(-0.162, 1.322, -0.226), Vector3(0.089, 1.078, -0.229),
		Vector3(0.279, 0.906, -0.205), Vector3(0.421, 0.812, -0.082),
		Vector3(0.499, 0.780, 0.142), bag.transform * Vector3(0.316, 0.066, 0.034),
	]), 0.060, Vector3.RIGHT, "pack_webbing")
	_box(strap, Vector3(-0.184, 1.405, 0), Vector3(0.084, 0.028, 0.23), "pack_edge")
	var buckle := _box(strap, Vector3(0.081, 1.084, -0.246), Vector3(0.073, 0.082, 0.018), "pack_metal")
	buckle.rotation.z = PI / 4.0
	_box(buckle, Vector3(0, 0, -0.010), Vector3(0.049, 0.048, 0.008), "pack_webbing")


func _winter_jacket() -> ArrayMesh:
	const SIDES := 24
	const CUT := [
		Vector3(-0.065, 0.207, 0.167), Vector3(-0.035, 0.233, 0.192),
		Vector3(0.080, 0.252, 0.212), Vector3(0.263, 0.243, 0.218),
		Vector3(0.365, 0.260, 0.222), Vector3(0.462, 0.280, 0.201),
		Vector3(0.522, 0.233, 0.159), Vector3(0.570, 0.133, 0.116),
	]
	var profile := SurfaceTool.new()
	profile.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in CUT.size() - 1:
		for side in SIDES:
			for corner in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var ring: int = row + corner.y
				var sample: Vector3 = CUT[ring]
				var theta := float(side + corner.x) * TAU / SIDES
				var radial := Vector2(sin(theta), -cos(theta))
				var slope: Vector3 = CUT[mini(ring + 1, CUT.size() - 1)] - CUT[maxi(0, ring - 1)]
				var normal := Vector3(radial.x / sample.y, -Vector2(slope.y, slope.z).dot(Vector2(radial.x * radial.x, radial.y * radial.y)) / (slope.x * sample.y), radial.y / sample.z)
				profile.set_normal(normal.normalized())
				profile.set_uv(Vector2(float(side + corner.x) / SIDES, float(ring) / (CUT.size() - 1)))
				profile.add_vertex(Vector3(radial.x * sample.y, sample.x, radial.y * sample.z))
	profile.index()
	profile.generate_tangents()
	return profile.commit()


func avatar(parent: Node3D, skin: int, caption: String) -> Node3D:
	var model := SurvivorRig.new()
	parent.add_child(model)
	skin = clampi(skin, 0, SKIN_NAMES.size() - 1)
	model.set_meta("skin", skin)
	var color := "skin_%s" % skin
	var torso := _group(model, Vector3.UP * 0.825)
	model.torso = torso
	if winter_jacket_mesh == null:
		winter_jacket_mesh = _winter_jacket()
	var jacket := MeshInstance3D.new()
	jacket.mesh = winter_jacket_mesh
	jacket.material_override = palette[color]
	torso.add_child(jacket)
	_round(torso, Vector3(0, 0.56, 0), Vector3(0.265, 0.19, 0.29), "fleece")
	_box(torso, Vector3(0, 0.326, -0.217), Vector3(0.013, 0.34, 0.018), "seam")
	_box(torso, Vector3(0.013, 0.468, -0.229), Vector3(0.021, 0.034, 0.014), "brass")
	var hood := _group(torso, Vector3(0, 0.68, -0.014))
	_round(hood, Vector3(0, 0.072, 0.021), Vector3(0.358, 0.416, 0.353), color)
	_round(hood, Vector3(0, 0.054, -0.132), Vector3(0.267, 0.329, 0.137), "fleece")
	_round(hood, Vector3(0, 0.064, -0.178), Vector3(0.213, 0.250, 0.124), "skin_face")
	_round(hood, Vector3(0, -0.015, -0.172), Vector3(0.238, 0.143, 0.141), "fleece")
	_round(hood, Vector3(0, 0.108, -0.216), Vector3(0.235, 0.087, 0.067), "black")
	for side in [-1, 1]:
		var lens := _round(hood, Vector3(side * 0.055, 0.111, -0.238), Vector3(0.103, 0.064, 0.037), "glass")
		lens.rotation.y = side * -0.21
		var pocket := _round(torso, Vector3(side * 0.158, 0.245, -0.174), Vector3(0.178, 0.156, 0.092), color)
		pocket.rotation.y = side * -0.38
		_box(torso, Vector3(side * 0.158, 0.281, -0.224), Vector3(0.106, 0.014, 0.013), "seam").rotation.z = side * 0.10
	var bag_mount := _group(torso, Vector3.DOWN * 0.825)
	_add_travel_bag(bag_mount)
	var limbs: Array[Node3D] = []
	for side in [-1, 1]:
		var leg := _group(model, Vector3(side * 0.132, 0.825, 0.006))
		_round(leg, Vector3(0, -0.176, 0), Vector3(0.235, 0.535, 0.264), "suit")
		_round(leg, Vector3(side * 0.095, -0.19, 0.016), Vector3(0.075, 0.237, 0.151), "canvas")
		var knee := _group(leg, Vector3.DOWN * SurvivorRig.THIGH)
		_round(knee, Vector3(0, 0.005, -0.026), Vector3(0.192, 0.22, 0.207), "suit")
		_round(knee, Vector3(0, -0.171, 0.016), Vector3(0.181, 0.416, 0.194), "suit")
		var boot := _group(knee, Vector3.DOWN * SurvivorRig.SHIN)
		_round(boot, Vector3(0, 0.055, 0.018), Vector3(0.171, 0.222, 0.211), "boot")
		_round(boot, Vector3(0, -0.022, -0.077), Vector3(0.184, 0.135, 0.338), "boot")
		_round(boot, Vector3(0, -0.069, -0.073), Vector3(0.192, 0.039, 0.333), "black")
		for lace in 3:
			_box(boot, Vector3(0, 0.039 + lace * 0.017, -0.137 + lace * 0.021), Vector3(0.068, 0.011, 0.011), "canvas")
		var arm := _group(torso, Vector3(side * 0.268, 0.473, 0))
		arm.rotation.z = side * 0.13
		_round(arm, Vector3(side * 0.019, -0.091, 0.007), Vector3(0.229, 0.396, 0.245), color)
		var elbow := _group(arm, Vector3.DOWN * SurvivorRig.UPPER_ARM)
		_round(elbow, Vector3(0, -0.093, 0.011), Vector3(0.179, 0.338, 0.196), color)
		_round(elbow, Vector3(0, -0.233, 0), Vector3(0.139, 0.107, 0.137), "fleece")
		var wrist := _group(elbow, Vector3.DOWN * SurvivorRig.FOREARM)
		_round(wrist, Vector3(0, -0.064, -0.018), Vector3(0.114, 0.168, 0.127), "seat")
		_round(wrist, Vector3(-side * 0.049, -0.064, -0.050), Vector3(0.055, 0.109, 0.067), "seat")
		limbs.append(leg)
		limbs.append(arm)
		model.hips.append(leg)
		model.knees.append(knee)
		model.boots.append(boot)
		model.shoulders.append(arm)
		model.elbows.append(elbow)
		model.wrists.append(wrist)
	model.set_meta("limbs", limbs)
	model.pose(1.0, Vector3.ZERO, true, false, false, false, -1.0, 0.0)
	var nameplate := _sign(model, Vector3(0, 1.96, 0), caption, 0, 0.0048, Color("#e5edf1"))
	nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.visible = not caption.is_empty()
	return model


func car_at(state: Dictionary) -> Vector3:
	return _ground_position(Vector2(state.car[0], state.car[1]), 0.065 + float(state.truck_motion.lift))


static func seat_offset(seat: int) -> Vector3:
	return Vector3(0.42 if seat % 2 == 0 else -0.42, 0.66, 0.33 if seat < 2 else -0.75)


func show_car_interior(active: bool, driving := false) -> void:
	pickup_model.visible = not active
	wheel_set.visible = not active
	interior.visible = active
	driving_gloves.visible = active and driving


func show_pilot_view(active: bool) -> void:
	cockpit.visible = active
	airframe_body.visible = not active


func _door_bit(state: Dictionary, index: int) -> bool:
	return bool(int(state.room_doors[index >> 5]) & (1 << (index & 31)))


func _storage_bit(state: Dictionary, index: int) -> bool:
	return bool(int(state.storage) & (1 << index))


func apply_state(state: Dictionary) -> void:
	var stage: int = state.stage
	var rescue: Dictionary = state.rescue
	for index in medkits.size():
		medkits[index].visible = stage >= 1 and stage <= 5 and int(rescue.kits[index]) == 0
	var assault: Array = state.assault
	if int(assault[3]) != assault_serial:
		assault_serial = int(assault[3])
		if int(assault[4]) >= 2:
			rattled_entrance = int(assault[4]) - 2
			assault_rattle = 1.0
	if stage == 0:
		assault_rattle = 0.0
	var tool: Array = state.get("crowbar", [0, -7.24, 0.048, -5.92])
	crowbar.visible = stage >= 1 and stage <= 5 and int(tool[0]) == 0
	crowbar.position = Vector3(tool[1], tool[2], tool[3])
	targets[CROWBAR_TARGET][0] = crowbar.position
	if stage == 0:
		for fragment in board_fragments.get_children():
			fragment.queue_free()
	var last_barricade: Array = state.get("broken_barricade", [-1, 1])
	for index in boarded_doors:
		var boards: Node3D = boarded_doors[index]
		var secured := door_boarded(state, index)
		if boards.visible and not secured and stage >= 1 and stage <= 5:
			_break_boards(index, int(last_barricade[1]) if int(last_barricade[0]) == index else 1)
		boards.visible = secured
	_select_vehicle(int(state.vehicle_model))
	for index in truck_doors.size():
		var torn: Array = state.torn_doors[index]
		var attached := float(torn[0]) < 0.0
		if truck_doors[index] != null:
			truck_doors[index].visible = attached
		cabin_doors[index].visible = attached
		thrown_doors[index].visible = not attached and thrown_doors[index].mesh != null
		if attached:
			door_elapsed[index] = -1.0
	for index in room_doors.size():
		var hinge := room_doors[index]
		var enabled := stage >= 2 or not hinge.has_meta("bedroom")
		var open := _door_bit(state, index)
		hinge.get_parent().visible = enabled
		if bool(hinge.get_meta("opened")) != open or bool(hinge.get_meta("enabled", true)) != enabled:
			hinge.get_meta("blocker").set_deferred("disabled", open or not enabled)
			hinge.set_meta("opened", open)
			hinge.set_meta("enabled", enabled)
		targets[100 + index][1] = "Заколочено" if door_boarded(state, index) else ("Закрыть дверь" if open else "Открыть дверь")
	for index in storage_doors.size():
		var open := _storage_bit(state, index)
		storage_doors[index].set_meta("opened", open)
		targets[180 + index][1] = "Закрыть шкафчик" if open else "Открыть шкафчик"
	for index in doors.size():
		var open: bool = stage >= [2, 3][index]
		if doors[index].visible == open:
			doors[index].visible = not open
			doors[index].get_child(0).get_child(0).set_deferred("disabled", open)
	var open_gate := bool(state.gate_broken) or float(state.gate_time) > 0.0
	var gate_collider: CollisionShape3D = outer_gate.get_child(0).get_child(0)
	if gate_collider.disabled != open_gate:
		gate_collider.set_deferred("disabled", open_gate)
	for index in storm_windows.size():
		var pane: MeshInstance3D = storm_windows[index].get_meta("glass")
		var breached := int(state.breach) == index
		if pane.visible == breached:
			pane.visible = not breached
			pane.get_child(0).get_child(0).set_deferred("disabled", breached)
		var target: Array = targets[200 + index]
		var secured := bool(int(state.shutters) & (1 << index))
		target[1] = ("Открыть ставни" if secured else ("Запереть защитные ставни" if index < 3 and not state.peaceful else "Закрыть ставни")) + " • " + str(target[4])
	var powered := bool(state.powered)
	for lamp in house_lights:
		lamp.visible = powered
	for fixture in fixtures:
		fixture.material_override = palette[("cold" if fixture.has_meta("cold") else "amber") if powered else "lamp_off"]
	breaker_lens.material_override = palette["green" if powered else ("amber" if int(state.breaker_step) == 1 else "signal")]
	targets[53][1] = "Удерживать — заменить предохранитель" if int(state.breaker_step) == 0 else "Удерживать — вернуть питание"
	if float(state.breaker_progress) > 0.0:
		targets[53][1] += "  %d%%" % roundi(float(state.breaker_progress) * 100)
	for lens in gate_lenses:
		lens.material_override = palette["lamp_off" if state.gate_broken else ("green" if open_gate else "amber")]
	for index in levers.size():
		levers[index].rotation.z = -0.66 if int(state.levers) & (1 << index) else 0.66
	supplies[0].visible = stage == 1 and bool(state.lock_open)
	for index in 6:
		var at: Vector3 = SUPPLY_POINTS[int(state.supplies[index])]
		var item: Node3D = supplies[index + 1]
		item.position = at
		item.visible = stage == 2 and _storage_bit(state, index) and not (int(state.collected) & (1 << index))
		var title := "Ключ от гаража" if index == 0 else ("Канистра с топливом" if index == 5 else "Колесо")
		targets[5 + index] = [at, "Взять: " + title, 5 + index, 0]
	var installed := 0
	for part in state.parts:
		installed += int(part[1] == 4)
	for index in parts.size():
		var part: Array = state.parts[index]
		var at: Vector3 = PART_POINTS[int(part[0])]
		var dropped := int(part[1]) == 5
		if dropped:
			at = Vector3(part[2], float(part[3]) + 0.34, part[4])
		parts[index].position = at
		parts[index].visible = stage == 4 and (dropped or (int(part[1]) == 0 and _storage_bit(state, 6 + index)))
		if index == parts.size() - 1 and (installed < 10 or (not state.peaceful and not state.gate_broken)):
			parts[index].hide()
		if plane_pieces[index] != null:
			plane_pieces[index].visible = int(part[1]) == 4
		targets[20 + index] = [at, "Взять: " + PART_NAMES[index], 20 + index, 0]
	for index in wheels.size():
		wheels[index].visible = index < int(state.tires)
	map_model.position = MAP_POINT
	map_model.visible = stage >= 2 and stage <= 5 and state.map_owner == 0 and _storage_bit(state, 18)
	note_model.visible = stage >= 2 and stage <= 5 and state.note == 0 and _storage_bit(state, 19)
	targets[33] = [MAP_POINT, "Взять карту лесных дорог", 33, 0]
	for index in headlights.size():
		var broken := int(state.broken_light) == index
		headlights[index].visible = state.headlights and not broken
		headlight_lenses[index].material_override = palette["black" if broken else ("cold" if state.headlights else "lamp_off")]
	var braking := bool(state.brake_lights)
	var rear_lit := bool(state.headlights) or braking
	if rear_lens != null:
		rear_lens.emission_enabled = rear_lit
		rear_lens.emission_energy_multiplier = 2.65 if braking else 1.17
	for lamp in rear_lamps:
		lamp.visible = rear_lit
		lamp.light_energy = 1.12 if braking else 0.40
	var car_point := car_at(state)
	var heading := float(state.car[2])
	var vehicle_frame := Transform3D(Basis(Vector3.UP, heading).scaled(Vector3.ONE * vehicle_scale), car_point)
	var trunk_at := Vector3(0, 0.97, -2.51 if vehicle_model == 1 else -2.38)
	targets[12] = [vehicle_frame * Vector3(-1.12, 0.84, 0.46), "Установить колесо" if state.tires < 4 else "Залить топливо", 12, 0]
	targets[13] = [vehicle_frame * trunk_at, "Багажник  %s / 2" % int(state.cargo), 13, 0]
	targets[14] = [vehicle_frame * Vector3(-1.02, 1.15, 0.54), "Сесть в автомобиль", 14, 0]
	targets[49] = [vehicle_frame * Vector3(1.02, 1.15, 0.54), "Сесть в автомобиль", 14, 0]
	var light_index := 0 if int(state.broken_light) == 0 else 1
	var repair_text := "Удерживать — починить фару" if state.service_bay else "Фара разбита • нужен освещённый карман"
	if float(state.light_progress) > 0.0:
		repair_text += "  %d%%" % roundi(float(state.light_progress) * 100)
	targets[55] = [vehicle_frame * (headlights[light_index].position + Vector3(0, 0.05, 0.08)), repair_text, 43, 0]
	targets[15][1] = "Подняться в самолёт" if stage == 5 else "Установить доставленную деталь"
	var radio: Array = state.radio
	decoy.visible = float(radio[0]) > 0.0
	if decoy.visible:
		decoy.position = Vector3(radio[1], radio[3], radio[2])


func available(id: int, state: Dictionary) -> bool:
	var stage: int = state.stage
	match id:
		0, 1, 2, 3: return stage == 1 and not bool(state.lock_open)
		4: return supplies[0].visible
		5, 6, 7, 8, 9, 10: return supplies[id - 4].visible
		11: return stage == 2
		12: return stage == 3
		13, 14, 49: return stage >= 4 and stage <= 5 and not state.truck_motion.active and int(state.car_attack[0]) == 0
		15: return stage >= 4 and stage <= 5
		33: return map_model.visible
		36: return note_model.visible
		37: return stage >= 2 and stage <= 5
		50, 51: return stage >= 4 and stage <= 5 and not state.gate_broken
		53: return stage >= 1 and stage <= 5 and not state.powered
		55: return stage >= 4 and stage <= 5 and int(state.broken_light) >= 0 and not state.truck_motion.active
		CROWBAR_TARGET: return crowbar.visible
	if id >= 200 and id < 200 + storm_windows.size():
		var index := id - 200
		var secured := bool(int(state.shutters) & (1 << index))
		return stage >= 2 and stage <= 5 and int(state.breach) != index and (not secured or index >= 3 or state.peaceful)
	if id >= FIRST_MEDKIT_TARGET and id < FIRST_MEDKIT_TARGET + medkits.size():
		return medkits[id - FIRST_MEDKIT_TARGET].visible
	if id >= 100 and id < 100 + room_doors.size():
		return stage >= 1 and stage <= 5 and room_doors[id - 100].get_parent().visible
	if id >= 180 and id < 180 + storage_doors.size():
		return stage >= 2 and stage <= 5
	if id >= 20 and id < 32:
		return parts[id - 20].visible
	return id >= 40 and id < 48 and stage > 0 and stage < 6


func animate(delta: float, state: Dictionary, eye: Vector3, in_lobby: bool) -> void:
	if state.is_empty():
		return
	time += delta
	var stage: int = state.stage
	var motion: Dictionary = state.truck_motion
	car.position = car.position.lerp(car_at(state), minf(delta * 16, 1))
	var previous_heading := car.rotation.y
	car.rotation.y = lerp_angle(car.rotation.y, state.car[2], minf(delta * 16, 1))
	var heading_change := angle_difference(previous_heading, car.rotation.y)
	var center := Vector2(car.position.x, car.position.z)
	var forward := Vector2(sin(car.rotation.y), cos(car.rotation.y)) * (1.37 * vehicle_scale)
	var right := Vector2(forward.y, -forward.x) * (0.79 / 1.37)
	var pitch := atan2(terrain.height_at(center - forward) - terrain.height_at(center + forward), 2.74 * vehicle_scale)
	var roll := atan2(terrain.height_at(center + right) - terrain.height_at(center - right), 1.58 * vehicle_scale)
	chassis_base.rotation.x = lerpf(chassis_base.rotation.x, pitch, minf(delta * 10, 1))
	chassis_base.rotation.z = lerpf(chassis_base.rotation.z, roll, minf(delta * 10, 1))
	var suspension: Array = state.suspension
	var absorb := minf(delta * 13, 1)
	var rise := (float(suspension[2]) + float(suspension[3]) + float(suspension[4]) + float(suspension[5])) * 0.25
	var rear_pitch := float(motion.rear_pitch)
	chassis.rotation.x = lerpf(chassis.rotation.x, float(suspension[0]) + float(motion.pitch) + rear_pitch, absorb)
	chassis.rotation.z = lerpf(chassis.rotation.z, float(suspension[1]) + float(motion.roll), absorb)
	chassis.position.y = lerpf(chassis.position.y, rise / vehicle_scale + sin(rear_pitch) * 1.47, absorb)
	var wheel_attitude := Vector3(pitch + float(motion.pitch), 0.0, roll + float(motion.roll)) if motion.airborne else Vector3.ZERO
	wheel_set.rotation = wheel_set.rotation.lerp(wheel_attitude, absorb)
	steering_wheel.rotation.z = lerpf(steering_wheel.rotation.z, float(state.car[3]) * 1.12, minf(delta * 13, 1))
	speed_display.text = "%02d  км/ч" % roundi(absf(state.speed) * 3.6)
	var steer := -float(state.car[3]) * 0.57 / (1.0 + absf(state.speed) * 0.08)
	var travel := float(state.speed) * delta / vehicle_scale
	for index in wheels.size():
		var wheel := wheels[index]
		var contact := Vector2(wheel.global_position.x, wheel.global_position.z)
		if motion.airborne:
			wheel.position.y = move_toward(wheel.position.y, RAPTOR_WHEEL_RADIUS + 0.055, delta * 4.4)
		else:
			var contact_height := terrain.height_at(contact) + (RAPTOR_WHEEL_RADIUS * vehicle_scale) + 0.006
			if index % 2 == 1:
				contact_height += sin(rear_pitch) * 2.726 * vehicle_scale
			wheel.position.y += (contact_height - wheel.global_position.y) / wheel_set.global_basis.y.y
		if index % 2 == 0 and absf(steer) > 0.001:
			var turn_radius := 2.74 / tan(absf(steer))
			wheel.rotation.y = signf(steer) * atan2(2.74, turn_radius - wheel.position.x * signf(steer))
		else:
			wheel.rotation.y = 0.0
		var wheel_travel := travel - heading_change * wheel.position.x
		var hub := wheel_hubs[index]
		hub.rotation.x = fposmod(hub.rotation.x + wheel_travel / RAPTOR_WHEEL_RADIUS, TAU)
	for hinge in room_doors:
		hinge.rotation.y = lerpf(hinge.rotation.y, -1.51 if hinge.get_meta("opened") else 0.0, minf(delta * 10, 1))
	assault_rattle = move_toward(assault_rattle, 0.0, delta * 3.5)
	var rattle := cos(time * 43.0) * assault_rattle * assault_rattle
	room_doors[0].rotation.z = rattle * 0.027 if rattled_entrance == 0 else 0.0
	outer_gate.rotation.x = rattle * 0.021 if rattled_entrance == 1 else 0.0
	_animate_barricades(state.prying, delta)
	for hinge in storage_doors:
		hinge.rotation.y = lerpf(hinge.rotation.y, -1.66 if hinge.get_meta("opened", false) else 0.0, minf(delta * 10, 1))
	_animate_gate(delta, state)
	_animate_torn_doors(delta, state)
	for index in storm_windows.size():
		var secured := bool(int(state.shutters) & (1 << index))
		var panels: Array = storm_windows[index].get_meta("panels")
		for leaf in 2:
			var hinge: Node3D = panels[leaf]
			var angle := 0.0 if secured else (-2.67 if leaf == 0 else 2.67)
			hinge.rotation.y = lerpf(hinge.rotation.y, angle, minf(delta * 8, 1))
	var gate_progress := float(state.gate_scene)
	var flicker := gate_progress >= 2.9 and gate_progress < 5.8 and (sin(time * 46.0) + sin(time * 23.1) < 0.25)
	for lamp in garage_lights:
		lamp.light_energy = (0.28 if flicker else 1.8) if state.powered else 0.0
	_animate_bigfoot(delta, state, not in_lobby and not state.peaceful and stage >= 1 and stage < 6)
	var aircraft: Array = state.aircraft
	var course := float(state.recovery[1]) if float(state.recovery[0]) >= 0.0 else 0.0
	var air_pose := Vector3(43 - course * 2.5, airfield_altitude + float(aircraft[1]), AIRFIELD_Z + float(aircraft[0]))
	plane.position = plane.position.lerp(air_pose, minf(delta * 20, 1)) if stage >= 6 else air_pose
	plane.rotation.x = lerpf(plane.rotation.x, aircraft[2], minf(delta * 20, 1))
	plane.rotation.z = lerpf(plane.rotation.z, course * 0.22, minf(delta * 6, 1))
	cockpit.global_transform = plane.global_transform * Transform3D(Basis.IDENTITY, PILOT_EYE)
	flight_creature.visible = state.flight_attack
	flight_fire.visible = flight_creature.visible or (float(state.recovery[0]) >= 0.0 and float(state.recovery[3]) < 1.0)
	damaged_wing.rotation.z = 0.17 if flight_creature.visible or float(state.recovery[0]) >= 0.0 else 0.0
	damaged_wing.position.y = -0.23 if flight_creature.visible or float(state.recovery[0]) >= 0.0 else 0.0
	if decoy.visible:
		decoy_lens.visible = float(state.radio[0]) <= 9.0 and sin(time * 21.0) > 0.0
	if flight_creature.visible:
		var angles: Array = state.aim
		var direction := Vector3(-sin(angles[0]) * cos(angles[1]), sin(angles[1]), -cos(angles[0]) * cos(angles[1]))
		flight_creature.position = cockpit.to_global(direction * 6.0 - Vector3.UP * 1.55)
		flight_creature.rotation.y = plane.rotation.y + PI
		flight_fire.scale = Vector3.ONE * (0.83 + sin(time * 29.0) * 0.21)
	var indoors := _under_roof(eye)
	weather.emitting = not in_lobby
	weather.visible = not in_lobby
	weather.position = eye + Vector3(-15, 1.0, -5)
	var night := 0.0 if in_lobby else night_progress(float(state.get("elapsed", 0.0)))
	var gust_density := (sin(time * 0.47 + eye.z * 0.019) + 1.0) * 0.0035
	var haze := 0.066 + smoothstep(12.0, 65.0, eye.y) * 0.010 + gust_density + night * 0.012
	var density := 0.012 if in_lobby else (0.024 if indoors else (0.041 if stage >= 6 else haze))
	var fog_transition := 1.0 - exp(-delta * 4.5)
	world_environment.fog_density = lerpf(world_environment.fog_density, density, fog_transition)
	world_environment.fog_sky_affect = lerpf(world_environment.fog_sky_affect, 0.55 if in_lobby else 0.92, fog_transition)
	apply_night_lighting(world_environment, night, indoors, bool(state.powered), fog_transition, _inside_cabin(eye))
	twilight.light_energy = lerpf(0.15, 0.042, night)


func _animate_gate(delta: float, state: Dictionary) -> void:
	var destroyed := bool(state.gate_broken)
	var height := 4.48 if float(state.gate_time) > 0.0 else 1.50
	outer_gate.position.y = move_toward(outer_gate.position.y, height, delta * 4.0)
	outer_gate.visible = not destroyed and outer_gate.position.y < 4.46
	var elapsed := clampf(float(state.gate_scene) - 2.9, 0.0, 1.25) if state.gate_scene >= 0.0 else 1.25
	for index in gate_debris.size():
		var piece := gate_debris[index]
		piece.visible = destroyed
		if destroyed:
			var column := float(index % 4) - 1.5
			var row := floorf(index / 4.0)
			var height_at_break := 0.57 + row * 1.34
			var spread := 0.28 + float((index * 3) % 5) * 0.11
			piece.position = Vector3(18.4 + column * (1.20 + elapsed * 0.36),
				maxf(0.10, height_at_break + elapsed * (1.8 + row * 0.6) - elapsed * elapsed * 5.6),
				10.0 - elapsed * (1.65 + spread * 3.8))
			piece.rotation = Vector3(-minf(elapsed * (2.3 + spread * 0.3), PI * 0.5),
				column * elapsed * 0.27, column * elapsed * 0.10)


func _animate_bigfoot(delta: float, state: Dictionary, active: bool) -> void:
	creature.visible = active
	if not active:
		pounce_visual_time = -1.0
		pounce_visual_victim = 0
		return
	var ground := Vector2(state.monster[0], state.monster[1])
	var at := _ground_position(ground)
	var window := (1.0 - smoothstep(0.53, 1.85, absf(ground.y - 9.0))) if int(state.breach) >= 0 else 0.0
	var doorway := 1.0 - smoothstep(0.49, 1.55, minf(ground.distance_to(Vector2(11.25, 9.0)), ground.distance_to(Vector2(12.0, 0.0))))
	var gate := (1.0 - smoothstep(0.45, 1.55, absf(ground.y - 10.0))) if absf(ground.x - 18.4) < 2.5 else 0.0
	var indoors := 0.60 if _under_roof(at + Vector3.UP * 0.4) else 0.0
	var crouch := maxf(maxf(indoors, gate), maxf(window, doorway))
	at.y += window * 0.55
	var blend := 1.0 - exp(-delta * 12.0)
	var width := lerpf(BIGFOOT_SCALE, BIGFOOT_SCALE * 0.68, doorway)
	creature.scale.x = lerpf(creature.scale.x, width, blend)
	creature.scale.y = BIGFOOT_SCALE * (1.0 - window * 0.09)
	var movement := at - creature.position
	var throw_progress := float(state.truck_motion.attack)
	var capture_progress := float(state.car_attack[2])
	var assault: Array = state.assault
	var batter := float(assault[2])
	var pounce: Array = state.pounce
	var reported := float(pounce[1])
	if int(pounce[0]) != pounce_visual_victim or reported < 0.0:
		pounce_visual_victim = int(pounce[0])
		pounce_visual_time = reported
	else:
		pounce_visual_time = clampf(pounce_visual_time + delta, reported, reported + 0.058)
	var leap := pounce_visual_time
	if leap >= 0.0:
		var arc := clampf((leap - 0.06) / 0.41, 0.0, 1.0)
		at.y += sin(PI * arc) * 0.74
		blend = 1.0 - exp(-delta * 27.0)
	if movement.length() >= 8.0:
		creature.position = at
	else:
		var direction := Vector2(movement.x, movement.z)
		if throw_progress >= 0.0:
			direction = Vector2(state.car[0], state.car[1]) - ground
		if capture_progress >= 0.0:
			var door_direction := car.global_basis.x.normalized() * -float(state.car_attack[1])
			direction = Vector2(door_direction.x, door_direction.z)
		if batter >= 0.0:
			var entry := Vector2(18.4, 10.0) if int(assault[1]) == 1 else Vector2(11.25, 9.0)
			direction = entry - ground
		if leap >= 0.0 and ground.distance_to(Vector2(pounce[2], pounce[3])) > 0.05:
			direction = Vector2(pounce[2], pounce[3]) - ground
		if direction.length_squared() > 0.001:
			creature.rotation.y = lerp_angle(creature.rotation.y, atan2(-direction.x, -direction.y), blend)
		creature.position = creature.position.lerp(at, blend)
	creature.pose(delta, clampf(float(state.monster_speed), 0.0, 13.0), bool(state.monster_run),
		crouch, float(state.gate_scene), throw_progress, capture_progress, batter, leap)


func _animate_torn_doors(delta: float, state: Dictionary) -> void:
	for index in thrown_doors.size():
		var door := thrown_doors[index]
		if not door.visible:
			continue
		var torn: Array = state.torn_doors[index]
		var age := float(torn[0])
		var time_away := minf(maxf(age, door_elapsed[index] + delta), age + 0.075)
		door_elapsed[index] = time_away
		var side := -1.0 if index == 0 else 1.0
		var heading := float(torn[3])
		var anchor := _ground_position(Vector2(torn[1], torn[2]), 0.065)
		var hinge := door.mesh.get_aabb().get_center()
		var car_basis := Basis(Vector3.UP, heading)
		var launch := anchor + car_basis * hinge * vehicle_scale
		var velocity := car_basis * Vector3(side * 4.05, 0.0, -1.48)
		var moving := minf(time_away, 0.86)
		var skid := minf(maxf(time_away - 0.86, 0.0), 0.7)
		var at := launch + velocity * (moving + skid * 0.30)
		var ground := terrain.height_at(Vector2(at.x, at.z)) + 0.14
		var vertical := launch.y + moving * 3.1 - moving * moving * 4.905
		at.y = lerpf(maxf(ground, vertical), ground, smoothstep(0.68, 1.04, time_away))
		var spin := Basis.from_euler(Vector3(
			0.48 * sin(moving * 6.0) * (1.0 - smoothstep(0.67, 1.1, time_away)),
			heading + side * minf(time_away * 5.3, 4.65),
			side * lerpf(sin(moving * 3.4) * 1.2, PI / 2.0, smoothstep(0.64, 1.08, time_away))))
		door.global_transform = Transform3D(spin.scaled(Vector3.ONE * vehicle_scale), at - spin * hinge * vehicle_scale)


func _animate_barricades(prying: Array, delta: float) -> void:
	for index in boarded_doors:
		var boards: Node3D = boarded_doors[index]
		var pull := pry_pull(float(prying[1])) if int(prying[0]) == index else 0.0
		var creak := (0.020 + sin(time * 33.0) * 0.014) * pull
		boards.scale.z = lerpf(boards.scale.z, 1.0 + pull * 0.55, minf(delta * 24.0, 1.0))
		boards.rotation.x = lerpf(boards.rotation.x, creak, minf(delta * 24.0, 1.0))


func _inside_cabin(point: Vector3) -> bool:
	return (
		(point.x >= -12.0 and point.x <= 12.0 and point.z >= -9.0 and point.z <= 9.0 and point.y <= 3.24)
		or (point.x >= -12.0 and point.x <= 12.0 and point.z >= -39.0 and point.z <= -9.0 and point.y <= 6.51)
		or (point.x >= -30.0 and point.x <= -12.0 and point.z >= -29.0 and point.z <= 9.0 and point.y <= 3.24)
	)


func _under_roof(point: Vector3) -> bool:
	return (
		_inside_cabin(point)
		or (point.x >= 12.0 and point.x <= 25.0 and point.z >= -6.0 and point.z <= 10.0 and point.y <= 3.44)
		or (warming_hut.has_point(Vector2(point.x, point.z)) and point.y >= airfield_altitude - 0.1 and point.y <= airfield_altitude + 3.27)
	)
