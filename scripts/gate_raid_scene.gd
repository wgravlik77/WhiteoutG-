extends PanelContainer

var view: SubViewport
var camera: Camera3D


func setup(world: World3D, atmosphere: Environment) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	offset_left = -536
	offset_right = -24
	offset_top = 107
	offset_bottom = 420
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#101923f5")
	frame.border_color = Color("#65574f")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(5)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_content_margin(side, 8)
	add_theme_stylebox_override("panel", frame)
	var column := VBoxContainer.new()
	column.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(column)
	var title := Label.new()
	title.text = "ГАРАЖ"
	title.add_theme_color_override("font_color", Color("#ffbc79"))
	column.add_child(title)

	view = SubViewport.new()
	view.size = Vector2i(496, 279)
	view.world_3d = world
	add_child(view)
	camera = Camera3D.new()
	camera.fov = 58
	camera.far = 105
	camera.environment = atmosphere.duplicate() as Environment
	view.add_child(camera)
	camera.make_current()
	var picture := TextureRect.new()
	picture.texture = view.get_texture()
	picture.custom_minimum_size = Vector2(view.size)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(picture)
	close()


func show_raid(progress: float, monster: Vector3) -> void:
	if progress < 0.0:
		if visible:
			close()
		return
	if not visible:
		show()
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if progress < 4.12:
		var amount := 0.22 * maxf(0.0, 1.0 - absf(progress - 2.97) * 3.0)
		var closer := smoothstep(0.48, 2.48, progress)
		camera.position = Vector3(23.65, 2.37, 17.8).lerp(Vector3(22.0, 2.08, 14.9), closer)
		camera.position += Vector3(sin(progress * 68.0), cos(progress * 53.0), 0) * amount
		camera.look_at(Vector3(18.30, 1.40, 11.02).lerp(monster + Vector3.UP * 1.03, 0.66))
		camera.environment.fog_density = 0.043
	else:
		camera.position = Vector3(22.52, 2.18, -1.84)
		camera.look_at(Vector3(16.1, 1.15, 5.2).lerp(monster + Vector3.UP * 0.95, 0.75))
		camera.environment.fog_density = 0.018


func close() -> void:
	hide()
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
