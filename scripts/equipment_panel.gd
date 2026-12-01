extends Control

signal dismissed

const PAPER := Color("#edf2f5")
const MUTED := Color("#9eb3c4")
const AMBER := Color("#ffbc79")

var preview: SubViewport
var model_stage: Node3D
var miniature: Node3D
var identity: Label
var flashlight_status: Label
var radio_status: Label
var map_status: Label
var cargo_status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#080e17b0")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := _card(center, Color("#111c27"), Color("#4c6173"), 18)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 13)
	panel.add_child(content)

	var header := HBoxContainer.new()
	content.add_child(header)
	var title := _label(header, "Снаряжение", 25, PAPER)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	var close_button := Button.new()
	close_button.text = "Q   Закрыть"
	close_button.focus_mode = FOCUS_NONE
	close_button.pressed.connect(func(): dismissed.emit())
	header.add_child(close_button)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 13)
	content.add_child(body)
	var portrait := _card(body, Color("#192a3a"), Color("#3a5063"), 9)
	var caption := VBoxContainer.new()
	caption.add_theme_constant_override("separation", 8)
	portrait.add_child(caption)
	var portrait_nodes := build_portrait(caption, Vector2i(212, 230))
	preview = portrait_nodes[0]
	model_stage = portrait_nodes[1]
	identity = _label(caption, "", 14, PAPER)
	identity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	identity.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	var slots := GridContainer.new()
	slots.columns = 2
	slots.add_theme_constant_override("h_separation", 9)
	slots.add_theme_constant_override("v_separation", 9)
	body.add_child(slots)
	flashlight_status = _slot(slots, "Фонарь", "F")
	radio_status = _slot(slots, "Рация", "T")
	map_status = _slot(slots, "Карта", "M")
	cargo_status = _slot(slots, "Груз", "G")
	hide()


static func build_portrait(parent: Control, resolution: Vector2i) -> Array:
	var preview := SubViewport.new()
	preview.own_world_3d = true
	preview.size = resolution
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	parent.add_child(preview)
	var model_stage := Node3D.new()
	preview.add_child(model_stage)

	var scenery := WorldEnvironment.new()
	var lighting := Environment.new()
	lighting.background_mode = Environment.BG_COLOR
	lighting.background_color = Color("#172637")
	lighting.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	lighting.ambient_light_color = Color("#abbdd8")
	lighting.ambient_light_energy = 0.64
	scenery.environment = lighting
	preview.add_child(scenery)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-33, 150, 0)
	key.light_color = Color("#e2edff")
	key.light_energy = 0.85
	preview.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-19, -30, 0)
	rim.light_color = Color("#ffc98d")
	rim.light_energy = 0.39
	preview.add_child(rim)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.13
	preview.add_child(camera)
	camera.position = Vector3(0, 1.57, 3.2)
	camera.look_at(Vector3(0, 0.86, 0))
	camera.make_current()

	var portrait := TextureRect.new()
	portrait.texture = preview.get_texture()
	portrait.custom_minimum_size = Vector2(preview.size)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(portrait)
	return [preview, model_stage]


func _card(parent: Control, color: Color, edge: Color, padding: int) -> PanelContainer:
	var card := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	return card


func _label(parent: Control, value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _slot(parent: Control, caption: String, shortcut: String) -> Label:
	var card := _card(parent, Color("#1b2a38"), Color("#34495c"), 11)
	card.custom_minimum_size = Vector2(151, 123)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	card.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	var title := _label(header, caption, 15, PAPER)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	_label(header, shortcut, 13, AMBER)
	var status := _label(content, "", 14, MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return status


func set_player(model: Node3D, player_name: String, role: String) -> void:
	if is_instance_valid(miniature):
		miniature.queue_free()
	miniature = model
	identity.text = "%s  /  %s" % [player_name, role]


func update_slots(light_on: bool, navigator: bool, map_state: String, load: String) -> void:
	flashlight_status.text = "Включён" if light_on else "Выключен"
	radio_status.text = "Текст и голос штурмана" if navigator else "Групповой канал"
	map_status.text = map_state
	cargo_status.text = load


func open() -> void:
	if is_instance_valid(miniature):
		miniature.rotation.y = 0.56
	show()
	preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func close() -> void:
	hide()
	preview.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if is_visible_in_tree() and is_instance_valid(miniature):
		miniature.rotate_y(delta * 0.60)
