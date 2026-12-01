extends Control

signal pin_entered(pin: String)
signal closed
signal gate_requested

var feeds: Array
var view: SubViewport
var camera: Camera3D
var lock_panel: VBoxContainer
var feed_panel: VBoxContainer
var input: LineEdit
var error: Label
var channels: OptionButton
var gate_status: Label


func setup(shared_world: World3D, cameras: Array) -> void:
	feeds = cameras
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color("#0a1724d9")
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#122230")
	style.border_color = Color("#557688")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, 19)
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var contents := VBoxContainer.new()
	contents.add_theme_constant_override("separation", 11)
	panel.add_child(contents)
	var title := Label.new()
	title.text = "ПОСТ ВИДЕОНАБЛЮДЕНИЯ"
	title.add_theme_font_size_override("font_size", 23)
	contents.add_child(title)
	lock_panel = VBoxContainer.new()
	lock_panel.add_theme_constant_override("separation", 8)
	contents.add_child(lock_panel)
	var instructions := Label.new()
	instructions.text = "Введите четырёхзначный пароль с записки."
	lock_panel.add_child(instructions)
	input = LineEdit.new()
	input.placeholder_text = "Пароль"
	input.max_length = 4
	input.secret = true
	lock_panel.add_child(input)
	input.text_submitted.connect(func(value: String): pin_entered.emit(value))
	_button(lock_panel, "Войти", func(): pin_entered.emit(input.text))
	error = Label.new()
	error.add_theme_color_override("font_color", Color("#ffb08a"))
	lock_panel.add_child(error)

	feed_panel = VBoxContainer.new()
	feed_panel.add_theme_constant_override("separation", 8)
	contents.add_child(feed_panel)
	channels = OptionButton.new()
	feed_panel.add_child(channels)
	for index in feeds.size():
		channels.add_item("%02d   %s" % [index + 1, feeds[index][0]])
	channels.item_selected.connect(_show_camera)
	gate_status = Label.new()
	feed_panel.add_child(gate_status)
	view = SubViewport.new()
	view.size = Vector2i(660, 365)
	view.world_3d = shared_world
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(view)
	camera = Camera3D.new()
	camera.fov = 69
	camera.far = 135
	view.add_child(camera)
	camera.make_current()
	var video := TextureRect.new()
	video.texture = view.get_texture()
	video.custom_minimum_size = Vector2(660, 365)
	video.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	feed_panel.add_child(video)
	_button(feed_panel, "K   Управлять воротами", func(): gate_requested.emit())
	_button(contents, "B / Esc   Закрыть", func(): closed.emit())
	hide()


func _button(parent: Control, caption: String, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	parent.add_child(button)
	button.pressed.connect(action)


func _show_camera(index: int) -> void:
	var mount: Vector3 = feeds[index][1]
	var target: Vector3 = feeds[index][2]
	camera.position = mount.move_toward(target, 0.28)
	camera.look_at(target)


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not feed_panel.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	var index: int = event.physical_keycode - KEY_1
	if index >= 0 and index < feeds.size():
		channels.select(index)
		_show_camera(index)
		get_viewport().set_input_as_handled()


func update_gate(display: String) -> void:
	gate_status.text = display + "    •    1–9  Камеры"


func open(unlocked: bool, known_pin: int) -> void:
	show()
	lock_panel.visible = not unlocked
	feed_panel.visible = unlocked
	error.text = "Записка экипажа: %04d" % known_pin if known_pin > 0 else "Записка лежит в одном из шкафчиков."
	if unlocked:
		input.release_focus()
		var selected := maxi(channels.selected, 0)
		channels.select(selected)
		_show_camera(selected)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		input.clear()
		input.grab_focus()


func close() -> void:
	input.release_focus()
	hide()
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED


func wrong_pin() -> void:
	error.text = "Неверный пароль. Сверьтесь с запиской."
	input.grab_focus()
	input.select_all()
