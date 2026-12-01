extends CanvasLayer

const RouteSheet := preload("res://scripts/route_sheet.gd")
const EquipmentPanel := preload("res://scripts/equipment_panel.gd")
const Mountain := preload("res://scripts/mountain.gd")

signal create_group(pilot_name: String, port: int, skin: int)
signal join_group(pilot_name: String, address: String, port: int, skin: int)
signal profile_changed(player_name: String, skin: int)
signal start_match(difficulty: int)
signal leave_group
signal radio_sent(message: String)
signal resume_game
signal mouse_captured

const PAPER := Color("#e4edf3")
const MUTED := Color("#9eb3c4")
const AMBER := Color("#ffbc79")
const SURFACE := Color("#101a24e8")
const EDGE := Color("#495e70")
const HUD_TEXT := Color("#d2e0ea")
const HUD_GLASS := Color("#0d1721bc")
const HUD_EDGE := Color("#9ab5ca42")
const HEART := [
	Vector2(2, 7), Vector2(2, 5), Vector2(5, 3), Vector2(9, 3), Vector2(12, 6),
	Vector2(15, 3), Vector2(19, 3), Vector2(22, 5), Vector2(22, 9), Vector2(20, 13),
	Vector2(12, 21), Vector2(4, 13),
]
const ROLE_NAMES := ["Проводник", "Механик", "Водитель", "Штурман", "Связист", "Кладовщик", "Дозорный"]
const ROLE_TASKS := [
	"Ведите группу и следите за задачами.", "Ремонтируйте машину и самолёт.",
	"Возите детали между гаражом и аэродромом.", "Встречайте машину и разгружайте багажник.",
	"Координируйте группу по рации.", "Ищите запчасти и готовьте следующий рейс.",
	"Следите за Бигфутом по камерам и предупреждайте остальных.",
]
const OBJECTIVES := [
	"", "Найдите комбинацию четырёх рычагов", "Соберите припасы для гаража",
	"Подготовьте автомобиль к выезду", "Доставьте 12 запчастей к самолёту",
	"Соберите всю группу на борту", "Самолёт уходит с вершины", "", "",
]
const FEEDBACK := [
	"", "Сейчас это действие недоступно.", "Рычаг переключён.", "Щиток открыт. Заберите ключ.",
	"Ключ у группы.", "Колесо у группы.", "Канистра у группы.",
	"Нужны гаражный ключ, четыре колеса и канистра.", "Гараж открыт.",
	"Колесо установлено.", "Автомобиль готов. K — управление воротами.", "Руки заняты.",
	"В багажнике уже две детали.", "Освободите задние сиденья для груза.",
	"Деталь погружена.", "Деталь выгружена. Отнесите её к борту.", "Багажник пуст.",
	"Остановитесь у гаража или у аэродрома.", "Свободных мест нет.",
	"Вы за рулём. W — газ, S — задний ход.", "Вы на пассажирском месте.",
	"", "Доставьте эту деталь в багажнике.", "Деталь установлена.",
	"Самолёт готов. Соберите всю группу у борта.",
	"Вы на борту.", "", "Шкаф занят.",
	"Деталь упала с грохотом.", "", "", "",
	"Фары включены.", "Фары выключены.",
	"Карта до аэродрома найдена. M — открыть её.", "Сначала найдите карту лесных дорог в доме.",
	"", "", "Записка с паролем найдена.", "", "", "", "Сначала откройте шкафчик.",
	"Ставни заперты.", "Ворота открыты на короткое время.", "Ворота закрыты.",
	"", "Проём занят. Сначала освободите его.",
	"Нет электричества. Проверьте щиток во дворе.", "Свет и камеры снова работают.",
	"Ставни открыты.", "Ворота выломаны. Проезд открыт.",
	"", "Приманка установлена. Рация зашумит через несколько секунд.",
	"Рация ещё заряжается.", "Остановитесь у таблички «Ремонт фар».",
	"Панель управления понадобится на последнем рейсе.",
	"Лом у вас. Удерживайте E, чтобы сорвать доски. G — положить лом.",
	"Лом лежит на полу.", "Дверь заколочена. Возьмите лом или позовите игрока с ломом.",
	"Аптечка у вас. Наведитесь на павшего товарища и нажмите X.",
	"Товарищ на спине. G — положить его на землю.",
	"Товарищ на земле. Используйте аптечку клавишей X.",
	"Товарищ снова в строю. Аптечка использована.", "Для спасения нужна аптечка из дома.",
]

var root: Control
var menu: Control
var intro: VBoxContainer
var connection: VBoxContainer
var lobby: VBoxContainer
var status: Label
var names: Label
var nickname: LineEdit
var skin_choice: OptionButton
var profile_view: SubViewport
var profile_stage: Node3D
var profile_model: Node3D
var address: LineEdit
var port: SpinBox
var difficulty: OptionButton
var start_button: Button
var hud: Control
var objective: Label
var detail: Label
var badge: Label
var prompt: Label
var event: Label
var comms: RichTextLabel
var voice_label: Label
var chat_wrap: PanelContainer
var chat: LineEdit
var danger: Label
var reticle: Control
var shade: ColorRect
var closet_shade: ColorRect
var pause_panel: Control
var ending_panel: Control
var ending_title: Label
var ending_text: Label
var event_time := 0.0
var radio_log: Array[String] = []
var route_layout := {}
var route_sheet: Control
var journal: PanelContainer
var equipment: EquipmentPanel
var house_summary: Label
var journal_status: Label
var local_id := 1
var course_instrument: Control
var course_deviation := 0.0
var capture_shade: ColorRect
var camera_edges: ColorRect
var vitals_panel: PanelContainer
var health_marks: Control
var health_lives := 3
var temperature_icon: Control
var temperature_value: Label
var temperature_color := Color("#b9e5f4")
var temperature_hint: Label
var spectator_panel: PanelContainer
var spectator_name: Label
var spectator_controls: Label
var journal_shortcut: Label
var journal_controls: Label
var hud_font: SystemFont
var hud_heading_font: SystemFont


func _ready() -> void:
	theme_default()
	_build_menu()
	_build_hud()
	_build_overlays()
	show_menu()


func theme_default() -> void:
	root = Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", PAPER)
	for type in ["Button", "OptionButton", "LineEdit"]:
		theme.set_color("font_color", type, PAPER)
		theme.set_color("font_hover_color", type, Color.WHITE)
		theme.set_stylebox("normal", type, _style(Color("#192735"), EDGE, 1, 10))
		theme.set_stylebox("hover", type, _style(Color("#263c4d"), Color("#8caabe"), 1, 10))
		theme.set_stylebox("pressed", type, _style(Color("#40576a"), EDGE, 1, 10))
		theme.set_stylebox("focus", type, _style(Color.TRANSPARENT, AMBER, 1, 10))
		theme.set_stylebox("disabled", type, _style(Color("#18202a"), Color("#283746"), 1, 10))
	theme.set_color("font_color", "LineEdit", PAPER)
	theme.set_color("font_placeholder_color", "LineEdit", MUTED)
	root.theme = theme


func _style(color: Color, border: Color, width: int, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(4)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style


func _label(parent: Node, value: String, size: int, color := PAPER) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _panel(parent: Control, preset: int, at: Vector2, minimum: Vector2, padding := 20) -> PanelContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	panel.add_theme_stylebox_override("panel", _style(SURFACE, EDGE, 1, padding))
	panel.set_anchors_and_offsets_preset(preset)
	var from_right := preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT]
	var from_bottom := preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN if from_right else Control.GROW_DIRECTION_END
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if from_bottom else Control.GROW_DIRECTION_END
	panel.offset_left = at.x - (minimum.x if from_right else 0.0)
	panel.offset_right = at.x + (0.0 if from_right else minimum.x)
	panel.offset_top = at.y - (minimum.y if from_bottom else 0.0)
	panel.offset_bottom = at.y + (0.0 if from_bottom else minimum.y)
	panel.custom_minimum_size = minimum
	return panel


func _column(parent: Node, spacing := 9) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", spacing)
	parent.add_child(box)
	return box


func _button(parent: Node, value: String, method: Callable, primary := false) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 42
	if primary:
		button.add_theme_color_override("font_color", Color("#17212a"))
		button.add_theme_color_override("font_hover_color", Color("#17212a"))
		button.add_theme_color_override("font_pressed_color", Color("#17212a"))
		button.add_theme_stylebox_override("normal", _style(AMBER, AMBER, 1, 10))
		button.add_theme_stylebox_override("hover", _style(Color("#ffd3a1"), AMBER, 1, 10))
		button.add_theme_stylebox_override("pressed", _style(Color("#e6a368"), AMBER, 1, 10))
	parent.add_child(button)
	button.pressed.connect(method)
	return button


func _full(parent: Node) -> Control:
	var control := Control.new()
	parent.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return control


func _color_rect(parent: Control, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return rect


func _hud_style(padding: int) -> StyleBoxFlat:
	var style := _style(HUD_GLASS, HUD_EDGE, 1, padding)
	style.set_corner_radius_all(8)
	style.shadow_color = Color("#03070d38")
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 2)
	return style


func _hud_label(parent: Node, value: String, size: int, color := HUD_TEXT, heading := false) -> Label:
	var label := _label(parent, value, size, color)
	label.add_theme_font_override("font", hud_heading_font if heading else hud_font)
	return label


func _build_menu() -> void:
	menu = _full(root)
	_color_rect(menu, Color("#0a131d48"))
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 36)
	menu.add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 45
	layout.offset_right = -45
	var left := CenterContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(left)
	intro = _column(left, 8)
	_label(intro, "КООПЕРАТИВНЫЙ ХОРРОР  /  1–7 ИГРОКОВ", 15, AMBER)
	_label(intro, "БЕЛАЯ МГЛА", 65)
	var synopsis := _label(intro, "Метель отрезала дорогу с горы.\nЗаприте ставни, следите за Бигфутом\nи доберитесь до аэродрома.", 21, PAPER)
	synopsis.add_theme_color_override("font_shadow_color", Color("#101620"))
	synopsis.add_theme_constant_override("shadow_offset_y", 2)
	var right := CenterContainer.new()
	layout.add_child(right)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 375
	card.add_theme_stylebox_override("panel", _style(SURFACE, EDGE, 1, 23))
	right.add_child(card)
	var sections := _column(card, 12)
	var profile := HBoxContainer.new()
	profile.add_theme_constant_override("separation", 14)
	sections.add_child(profile)
	var profile_fields := _column(profile, 5)
	profile_fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(profile_fields, "Ник", 14, MUTED)
	nickname = LineEdit.new()
	nickname.placeholder_text = "Введите позывной"
	nickname.text = "Север"
	nickname.max_length = 20
	profile_fields.add_child(nickname)
	nickname.text_submitted.connect(func(_text): _change_profile())
	nickname.focus_exited.connect(_change_profile)
	_label(profile_fields, "Скин", 14, MUTED)
	skin_choice = OptionButton.new()
	for skin_name in Mountain.SKIN_NAMES:
		skin_choice.add_item(skin_name)
	skin_choice.item_selected.connect(func(_index): _change_profile())
	profile_fields.add_child(skin_choice)
	var portrait := EquipmentPanel.build_portrait(profile, Vector2i(94, 112))
	profile_view = portrait[0]
	profile_stage = portrait[1]
	sections.add_child(HSeparator.new())

	connection = _column(sections)
	_label(connection, "Группа", 28)
	_label(connection, "UDP-порт", 14, MUTED)
	port = SpinBox.new()
	port.min_value = 1024
	port.max_value = 65535
	port.value = 7707
	connection.add_child(port)
	_button(connection, "Создать группу", func(): create_group.emit(nickname.text, int(port.value), skin_choice.selected), true)
	var divider := HSeparator.new()
	connection.add_child(divider)
	_label(connection, "IP-адрес ведущего", 14, MUTED)
	address = LineEdit.new()
	address.placeholder_text = "Например, 192.168.1.12"
	address.text = "127.0.0.1"
	address.max_length = 253
	connection.add_child(address)
	_button(connection, "Подключиться", func(): join_group.emit(nickname.text, address.text, int(port.value), skin_choice.selected))

	lobby = _column(sections)
	_label(lobby, "Метеостанция", 27)
	names = _label(lobby, "", 17)
	names.custom_minimum_size.y = 63
	_label(lobby, "Сложность", 14, MUTED)
	difficulty = OptionButton.new()
	difficulty.add_item("Ознакомление", 3)
	difficulty.add_item("Спокойная", 0)
	difficulty.add_item("Метель", 1)
	difficulty.add_item("Буран", 2)
	difficulty.select(difficulty.get_item_index(1))
	lobby.add_child(difficulty)
	start_button = _button(lobby, "Начать вылазку", func():
		_change_profile()
		start_match.emit(difficulty.get_selected_id()), true)
	_button(lobby, "Покинуть группу", func(): leave_group.emit())
	status = _label(sections, "", 14, MUTED)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.x = 325


func _build_hud() -> void:
	camera_edges = _color_rect(root, Color.WHITE)
	var edge_material := ShaderMaterial.new()
	edge_material.shader = preload("res://scripts/camera_edges.gdshader")
	camera_edges.material = edge_material
	camera_edges.hide()
	hud = _full(root)
	hud_font = SystemFont.new()
	hud_font.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "DejaVu Sans"])
	hud_heading_font = hud_font.duplicate() as SystemFont
	hud_heading_font.font_weight = 600
	capture_shade = _color_rect(root, Color.TRANSPARENT)
	capture_shade.z_index = 2
	capture_shade.hide()
	shade = _color_rect(hud, Color("#070b13e8"))
	shade.visible = false
	closet_shade = _color_rect(hud, Color.WHITE)
	var vignette := Shader.new()
	vignette.code = """shader_type canvas_item;
void fragment() {
	float width = abs(UV.x - 0.5);
	float height = abs(UV.y - 0.5);
	float shadow = max(smoothstep(0.046, 0.21, width), smoothstep(0.26, 0.52, height));
	COLOR = vec4(0.026, 0.019, 0.016, shadow * 0.91);
}"""
	var closet_material := ShaderMaterial.new()
	closet_material.shader = vignette
	closet_shade.material = closet_material
	closet_shade.hide()
	var task_stack := _column(hud, 8)
	task_stack.offset_left = 22
	task_stack.offset_top = 20
	task_stack.offset_right = 366
	task_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var task_panel := PanelContainer.new()
	task_stack.add_child(task_panel)
	task_panel.add_theme_stylebox_override("panel", _hud_style(13))
	task_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var task := _column(task_panel, 5)
	var task_header := HBoxContainer.new()
	task.add_child(task_header)
	badge = _hud_label(task_header, "", 13, AMBER, true)
	badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journal_shortcut = _hud_label(task_header, "J  Журнал", 13, HUD_TEXT)
	objective = _hud_label(task, "", 21, Color.WHITE, true)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail = _hud_label(task, "", 15)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	house_summary = _hud_label(task, "", 14, AMBER)
	house_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	course_instrument = Control.new()
	course_instrument.mouse_filter = Control.MOUSE_FILTER_IGNORE
	course_instrument.custom_minimum_size.y = 21
	course_instrument.draw.connect(_draw_course)
	task.add_child(course_instrument)
	course_instrument.hide()
	spectator_panel = _panel(root, Control.PRESET_TOP_LEFT, Vector2(22, 20), Vector2(286, 0), 13)
	spectator_panel.add_theme_stylebox_override("panel", _hud_style(13))
	spectator_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var spectating := _column(spectator_panel, 5)
	_hud_label(spectating, "Наблюдение", 13, AMBER, true)
	spectator_name = _hud_label(spectating, "", 21, Color.WHITE, true)
	spectator_controls = _hud_label(spectating, "", 14)
	spectator_panel.hide()

	var signal_box := _panel(hud, Control.PRESET_TOP_RIGHT, Vector2(-22, 20), Vector2(264, 0), 10)
	signal_box.add_theme_stylebox_override("panel", _hud_style(10))
	signal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var radio := _column(signal_box, 5)
	voice_label = _hud_label(radio, "РАЦИЯ   /   T", 13, AMBER, true)
	comms = RichTextLabel.new()
	comms.fit_content = true
	comms.scroll_active = false
	comms.add_theme_font_size_override("normal_font_size", 14)
	comms.add_theme_font_override("normal_font", hud_font)
	comms.add_theme_color_override("default_color", PAPER)
	comms.custom_minimum_size = Vector2(242, 0)
	comms.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radio.add_child(comms)
	comms.hide()

	var middle := CenterContainer.new()
	hud.add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle = Control.new()
	reticle.custom_minimum_size = Vector2(18, 18)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(reticle)
	for spec in [Rect2(0, 8, 6, 2), Rect2(12, 8, 6, 2), Rect2(8, 0, 2, 6), Rect2(8, 12, 2, 6)]:
		var line := ColorRect.new()
		line.color = Color("#f1f5e9d9")
		line.position = spec.position
		line.size = spec.size
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reticle.add_child(line)

	var low := VBoxContainer.new()
	hud.add_child(low)
	low.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	low.offset_left = -355
	low.offset_right = 355
	low.offset_top = -76
	low.offset_bottom = -76
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	low.add_theme_constant_override("separation", 5)
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	danger = _hud_label(low, "", 17, Color("#ff9b7a"), true)
	prompt = _hud_label(low, "", 21, Color.WHITE, true)
	event = _hud_label(low, "", 16, AMBER)
	temperature_hint = _hud_label(low, "", 16, AMBER, true)
	for label in [danger, prompt, event, temperature_hint]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color", Color("#080f17e8"))
		label.add_theme_constant_override("outline_size", 6)
		label.hide()
	_build_vitals()

	chat_wrap = _panel(hud, Control.PRESET_BOTTOM_LEFT, Vector2(24, -26), Vector2(365, 0), 10)
	chat = LineEdit.new()
	chat.max_length = 110
	chat.placeholder_text = "Сообщение по рации • Enter"
	chat_wrap.add_child(chat)
	chat.text_submitted.connect(_submit_radio)
	chat_wrap.hide()
	route_sheet = RouteSheet.new()
	route_sheet.layout = route_layout
	route_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(route_sheet)
	route_sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	route_sheet.offset_left = -470
	route_sheet.offset_right = -24
	route_sheet.offset_top = -235
	route_sheet.offset_bottom = 218
	route_sheet.hide()
	journal = PanelContainer.new()
	task_stack.add_child(journal)
	journal.add_theme_stylebox_override("panel", _hud_style(13))
	journal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var report := _column(journal, 7)
	_hud_label(report, "Журнал группы", 17, Color.WHITE, true)
	journal_status = _hud_label(report, "", 15)
	journal_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	report.add_child(HSeparator.new())
	journal_controls = _hud_label(report, "", 13)
	journal_controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	journal.hide()
	equipment = EquipmentPanel.new()
	hud.add_child(equipment)


func _build_vitals() -> void:
	vitals_panel = PanelContainer.new()
	root.add_child(vitals_panel)
	vitals_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_panel.add_theme_stylebox_override("panel", _hud_style(9))
	vitals_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	vitals_panel.offset_left = -118
	vitals_panel.offset_right = 118
	vitals_panel.offset_top = -66
	vitals_panel.offset_bottom = -20
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vitals_panel.add_child(center)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 9)
	center.add_child(row)
	health_marks = Control.new()
	health_marks.custom_minimum_size = Vector2(97, 27)
	health_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(health_marks)
	health_marks.draw.connect(_draw_health)
	row.add_child(VSeparator.new())
	temperature_icon = Control.new()
	temperature_icon.custom_minimum_size = Vector2(12, 24)
	temperature_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(temperature_icon)
	temperature_icon.draw.connect(_draw_thermometer)
	temperature_value = _hud_label(row, "37,0 °C", 19, temperature_color, true)
	temperature_value.custom_minimum_size.x = 67
	vitals_panel.hide()


func _draw_health() -> void:
	for index in 3:
		var at := Vector2(2 + index * 32, 0)
		var shape := PackedVector2Array()
		for corner in HEART:
			shape.append(at + corner * 1.12)
		var filled := index < health_lives
		health_marks.draw_colored_polygon(shape, Color("#e34b63") if filled else Color("#263745"))
		shape.append(shape[0])
		health_marks.draw_polyline(shape, Color("#38222f") if filled else Color("#7e96aa"), 1.6, true)
		if filled:
			health_marks.draw_line(at + Vector2(6, 8), at + Vector2(8, 6), Color("#ffa4ae"), 2.5, true)


func _draw_thermometer() -> void:
	var at := Vector2(6, temperature_icon.size.y * 0.5)
	temperature_icon.draw_line(at + Vector2(-2.4, -7), at + Vector2(-2.4, 3), temperature_color, 1.3, true)
	temperature_icon.draw_line(at + Vector2(2.4, -7), at + Vector2(2.4, 3), temperature_color, 1.3, true)
	temperature_icon.draw_arc(at + Vector2(0, -7), 2.4, PI, TAU, 12, temperature_color, 1.3, true)
	temperature_icon.draw_circle(at + Vector2(0, 5), 3.4, temperature_color, true, -1.0, true)
	temperature_icon.draw_line(at + Vector2(0, -3), at + Vector2(0, 5), temperature_color, 1.5, true)


func _modal(parent: Control) -> VBoxContainer:
	_color_rect(parent, Color("#0b131ed4"))
	var center := CenterContainer.new()
	parent.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 410
	card.add_theme_stylebox_override("panel", _style(SURFACE, EDGE, 1, 28))
	center.add_child(card)
	return _column(card, 13)


func _build_overlays() -> void:
	pause_panel = _full(root)
	var pause_content := _modal(pause_panel)
	_label(pause_content, "ВЫЛАЗКА", 16, AMBER)
	_label(pause_content, "Меню игрока", 32)
	_button(pause_content, "Продолжить", func(): resume_game.emit(), true)
	_button(pause_content, "Выйти из группы", func(): leave_group.emit())
	ending_panel = _full(root)
	var ending_content := _modal(ending_panel)
	_label(ending_content, "БЕЛАЯ МГЛА", 14, AMBER)
	ending_title = _label(ending_content, "", 32)
	ending_text = _label(ending_content, "", 17, MUTED)
	ending_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ending_text.custom_minimum_size.x = 360
	_button(ending_content, "В главное меню", func(): leave_group.emit(), true)


func show_menu(message := "") -> void:
	camera_edges.hide()
	menu.show()
	capture_shade.hide()
	spectator_panel.hide()
	vitals_panel.hide()
	profile_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	connection.show()
	lobby.hide()
	hud.hide()
	equipment.close()
	ending_panel.hide()
	pause_panel.hide()
	status.text = message
	radio_log.clear()
	comms.text = ""
	comms.hide()
	event.text = ""
	event_time = 0


func _change_profile() -> void:
	profile_changed.emit(nickname.text, skin_choice.selected)


func set_profile(player_name: String, skin: int) -> void:
	nickname.text = player_name
	skin_choice.select(skin)


func show_profile_avatar(model: Node3D) -> void:
	if is_instance_valid(profile_model):
		profile_model.queue_free()
	profile_model = model
	model.rotation.y = PI + 0.33


func show_lobby(roster: Dictionary, skins: Dictionary, local_id: int, host: bool, caption: String) -> void:
	camera_edges.hide()
	menu.show()
	connection.hide()
	lobby.show()
	hud.hide()
	vitals_panel.hide()
	var rows := PackedStringArray()
	for id in roster:
		var suffix := " (вы)" if id == local_id else ""
		var marker := "Ведущий  " if id == 1 else "                "
		rows.append(marker + str(roster[id]) + suffix + "  •  " + Mountain.SKIN_NAMES[int(skins.get(id, 0))])
	names.text = "%s / 7\n%s" % [roster.size(), "\n".join(rows)]
	difficulty.visible = host
	start_button.visible = host
	status.text = caption


func play(peaceful: bool) -> void:
	camera_edges.show()
	menu.hide()
	spectator_panel.hide()
	profile_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	hud.show()
	vitals_panel.show()
	pause_panel.hide()
	ending_panel.hide()
	journal.hide()
	equipment.close()
	var decoy := "" if peaceful else "   R Приманка"
	journal_controls.text = "Q Снаряжение   M Карта   T Рация\nB Камеры   K Ворота   C Вид\nE Действие   F Фонарь   G Положить   Shift Бег\nX Аптечка   Пробел Прыжок/тормоз%s\nEsc Меню" % decoy
	_capture_mouse()


func pause(paused: bool) -> void:
	pause_panel.visible = paused
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_capture_mouse()


func edit_radio() -> void:
	chat_wrap.show()
	chat.grab_focus()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_radio() -> void:
	chat.release_focus()
	chat_wrap.hide()
	_capture_mouse()


func _capture_mouse() -> void:
	mouse_captured.emit()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _submit_radio(message: String) -> void:
	chat.clear()
	close_radio()
	if not message.strip_edges().is_empty():
		radio_sent.emit(message.strip_edges())


func receive_radio(sender: String, message: String) -> void:
	radio_log.append(sender + "  ·  " + message)
	if radio_log.size() > 4:
		radio_log.pop_front()
	comms.text = "\n".join(radio_log)
	comms.show()


func notify(message: String) -> void:
	if not message.is_empty():
		event.text = message
		event_time = 3.3


func feedback(code: int) -> void:
	if code >= 0 and code < FEEDBACK.size():
		notify(FEEDBACK[code])


func _clock(seconds: float) -> String:
	var whole := maxi(0, ceili(seconds))
	return "%02d:%02d" % [floori(whole / 60.0), whole % 60]


func gate_summary(state: Dictionary) -> String:
	if state.stage < 4:
		return "Ворота • сначала почините машину"
	if state.gate_broken:
		return "Ворота выломаны"
	if state.gate_time > 0:
		return "Ворота открыты"
	return "Ворота закрыты"


func _update_vitals(player: Array) -> void:
	var temperature := float(player[7])
	var lives := int(player[6])
	if health_lives != lives:
		health_lives = lives
		health_marks.queue_redraw()
	var color := Color("#ff9387") if temperature < 34.0 else (AMBER if temperature < 35.5 else Color("#b9e5f4"))
	if color != temperature_color:
		temperature_color = color
		temperature_value.add_theme_color_override("font_color", color)
		temperature_icon.queue_redraw()
	temperature_value.text = ("%.1f °C" % temperature).replace(".", ",")


func update_spectator(active: bool, watched_name := "", watched: Array = [], multiple := false, can_be_rescued := false) -> void:
	spectator_panel.visible = active
	if active:
		spectator_name.text = watched_name
		spectator_controls.text = "← / →  Сменить игрока" if multiple else "Esc  Меню"
		if can_be_rescued:
			spectator_controls.text += "\nТоварищи могут спасти вас аптечкой."
		_update_vitals(watched)


func update_game(state: Dictionary, player: Array, use_prompt: String, delta: float, indoors := false) -> void:
	var stage: int = state.stage
	var role: int = player[0]
	badge.text = ROLE_NAMES[role]
	objective.text = OBJECTIVES[stage]
	var temperature := float(player[7])
	_update_vitals(player)
	temperature_hint.visible = stage < 6 and temperature < 35.5
	temperature_hint.text = "Вы согреваетесь" if indoors else ("Переохлаждение • Срочно в дом" if temperature < 34.0 else "Вы мёрзнете • Вернитесь в дом")
	shade.visible = player[4] and stage == 5
	closet_shade.visible = player[3] >= 0
	reticle.visible = not shade.visible and not closet_shade.visible and player[2] < 0
	journal_shortcut.text = "J  Закрыть" if journal.visible else "J  Журнал"
	journal_shortcut.visible = stage < 6
	route_sheet.set_navigating(player[2] > 0)
	prompt.text = use_prompt
	danger.text = "БИГФУТ У ОКОН • УКРОЙТЕСЬ" if stage < 6 and state.breach >= 0 else ""
	prompt.visible = not prompt.text.is_empty()
	danger.visible = not danger.text.is_empty()
	house_summary.text = ""
	course_instrument.visible = stage == 6 and float(state.recovery[0]) >= 0.0
	if stage < 6:
		var secured: int = int(bool(int(state.shutters) & 1)) + int(bool(int(state.shutters) & 2)) + int(bool(int(state.shutters) & 4))
		var windows := "Защитные ставни  %s/3" % secured
		if secured == 3:
			windows += "  •  заперты"
		elif not state.peaceful:
			windows += ("  •  %s" % _clock(state.window_time)) if stage >= 2 else "\nСрок начнётся после выхода из спальни"
		var power := "До сбоя питания  •  %s" % _clock(state.power_time)
		if not state.powered:
			power = "Щиток во дворе  •  %s" % ("1/2 Заменить предохранитель" if int(state.breaker_step) == 0 else "2/2 Вернуть питание")
		var gate := gate_summary(state)
		if stage >= 2:
			house_summary.text = windows
		if not state.powered:
			house_summary.text += ("\n" if not house_summary.text.is_empty() else "") + power
		if player[2] == 0 and Vector2(state.car[0] - 18.4, state.car[1] - 10.0).length() <= 25.0:
			house_summary.text += ("\n" if not house_summary.text.is_empty() else "") + gate
		if player[2] >= 0 and int(state.broken_light) >= 0:
			house_summary.text += "\nФара разбита  •  %s" % ("ремонт рядом" if state.service_bay else "карманы отмечены на карте знаком +")
		if journal.visible:
			journal_status.text = "%s\nМастерская, гостиная и антресоль\n%s\n%s" % [windows, power, gate]
	else:
		journal.hide()
	if event_time > 0:
		event_time -= delta
		if event_time <= 0:
			event.text = ""
	event.visible = not event.text.is_empty()
	match stage:
		1:
			detail.text = "Заберите ключ из открытого щитка." if state.lock_open else "Меняйте положения на щитке у стены."
			if int(state.crowbar[0]) == 0 and is_equal_approx(float(state.crowbar[1]), -7.24):
				detail.text += "\nЛом лежит на полу рядом с ковром."
		2:
			var bits := int(state.collected)
			var count := 0
			for i in range(1, 5):
				count += int(bool(bits & (1 << i)))
			detail.text = "Ключ %s/1   •   Колёса %s/4   •   Топливо %s/1\nКарта %s/1" % [bits & 1, count, (bits >> 5) & 1, int(state.map_owner != 0)]
		3:
			detail.text = "%s\nУстановлено колёс %s/4. Затем залейте топливо." % [Mountain.VEHICLE_NAMES[int(state.vehicle_model)], int(state.tires)]
		4:
			var installed := 0
			for item in state.parts:
				installed += int(item[1] == 4)
			var cargo := "Самолёт %s/12   •   Багажник %s/2" % [installed, int(state.cargo)]
			if installed >= 10 and int(state.parts[11][1]) == 0:
				cargo += "\nПанель управления в шкафчике в доме, к северу от главных сеней."
				if state.gate_broken:
					cargo += "\nВход через гараж или южную дверь."
			if player[1] >= 0:
				cargo += "\nВ руках: %s   •   G бросить" % preload("res://scripts/mountain.gd").PART_NAMES[int(player[1])]
			if player[2] >= 0:
				cargo += "\nСкорость %s км/ч" % roundi(absf(state.speed) * 3.6)
				if not state.on_road:
					cargo += "   •   ОБОЧИНА"
			detail.text = cargo
		5:
			var aboard := 0
			for teammate in state.players.values():
				aboard += int(teammate[4])
			detail.text = "На борту %s/%s. Пустая машина вмещает четверых." % [aboard, state.alive]
		6:
			if state.flight_attack:
				objective.text = "Бигфут держится за крыло"
				var remaining := maxi(0, ceili(29 - int(state.difficulty) * 3 - state.flight))
				detail.text = "Один выстрел на группу. До отказа турбин: %s с" % remaining
			elif course_instrument.visible:
				var recovery: Array = state.recovery
				var course := float(recovery[1])
				var pilot := int(recovery[4]) == local_id
				course_deviation = course
				course_instrument.queue_redraw()
				objective.text = "Восстановите управление"
				var direction := "держите курс" if absf(course) < 0.22 else ("A  ←  снос вправо" if course > 0.0 else "снос влево  →  D")
				detail.text = "До потери высоты %s с\nКурс %d%%  •  Турбины %d%%" % [ceili(float(recovery[0])), roundi(float(recovery[2]) * 100), roundi(float(recovery[3]) * 100)]
				house_summary.text = direction if pilot else ("Турбины работают" if float(recovery[3]) >= 1.0 else "Удерживайте E для запуска турбин")
			else:
				detail.text = "Разбег   •   %s км/ч" % roundi(float(state.aircraft[3]) * 3.6) if state.aircraft[1] <= 0.01 else "Самолёт набирает высоту."
	house_summary.visible = not house_summary.text.is_empty()


func _draw_course() -> void:
	var width := course_instrument.size.x - 4.0
	var center := course_instrument.size.x * 0.5
	var safe_width := width * 0.22 / 1.6
	var cursor := center + clampf(course_deviation / 1.6, -1.0, 1.0) * width * 0.5
	course_instrument.draw_rect(Rect2(2.0, 7.0, width, 8.0), Color("#263a4b"))
	course_instrument.draw_rect(Rect2(center - safe_width * 0.5, 7.0, safe_width, 8.0), Color("#488b80"))
	course_instrument.draw_line(Vector2(center, 4.0), Vector2(center, 18.0), Color("#b5c8d5"), 1.0)
	var needle := Color("#a6f3d7") if absf(course_deviation) < 0.22 else AMBER
	course_instrument.draw_line(Vector2(cursor, 3.0), Vector2(cursor, 19.0), needle, 2.5)


func finish(ending: int) -> void:
	chat_wrap.hide()
	pause_panel.hide()
	hud.hide()
	vitals_panel.hide()
	capture_shade.hide()
	spectator_panel.hide()
	equipment.close()
	ending_panel.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ending_title.text = "Вы пережили метель" if ending in [3, 5] else ("Жизни закончились" if ending == 6 else "Группа пропала")
	ending_text.text = [
		"", "Выстрел прошёл мимо. Повреждённый самолёт потерял высоту.",
		"Бигфут сорвался с крыла. Экипажу не хватило времени восстановить курс и тягу.",
		"Вы сбросили Бигфута с крыла, вернули самолёт на курс и пересекли горный хребет.",
		"Турбины отказали. Единственный выстрел остался в стволе.",
		"Самолёт благополучно пересёк горный хребет. Вылазка завершена.",
		"У группы закончились жизни. Вылазка завершена.",
	][clampi(ending, 1, 6)]
	ending_panel.modulate.a = 0.25
	create_tween().tween_property(ending_panel, "modulate:a", 1.0, 0.30)
