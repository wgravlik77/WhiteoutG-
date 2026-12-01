extends Control

const LANDMARKS := {
	0: "Гараж", 4: "Подножие", 8: "Нижний серпантин",
	12: "Скальный поворот", 14: "Перевал", 19: "Аэродром",
}
const MAP_EXTENT := Rect2(-118, -7, 205, 334)

var layout := {}
var navigating := false
var player_at := Vector2.ZERO
var relative_altitude := 0
var direction := Vector2(0, 1)


func track(position: Vector3, facing: Vector3) -> void:
	player_at = Vector2(position.x, position.z)
	relative_altitude = roundi(position.y)
	direction = Vector2(facing.x, facing.z).normalized()
	if visible:
		queue_redraw()


func set_navigating(active: bool) -> void:
	if navigating != active:
		navigating = active
		queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var bounds := Rect2(Vector2(15, 77), Vector2(size.x - 30, size.y - 164))
	var points: Array = layout.get("points", [])
	var count := int(layout.get("route_size", 0))
	draw_style_box(get_theme_stylebox("panel", "PanelContainer"), Rect2(Vector2.ZERO, size))
	draw_rect(bounds, Color("#e7dcc3"))
	draw_rect(bounds, Color("#9a8059"), false, 1.0)
	draw_string(font, Vector2(21, 39), "Карта горных дорог", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("#f6e6c1"))
	draw_string(font, Vector2(21, 62), "Пунктир — маршрут до аэродрома", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f0bc7a"))
	for step in range(1, 8):
		var across := bounds.position.x + bounds.size.x * step / 8.0
		var down := bounds.position.y + bounds.size.y * step / 8.0
		draw_line(Vector2(across, bounds.position.y), Vector2(across, bounds.end.y), Color("#bca7846d"))
		draw_line(Vector2(bounds.position.x, down), Vector2(bounds.end.x, down), Color("#bca7846d"))
	if count > 1:
		for edge in layout.get("branches", []):
			draw_line(_plot(points[edge[0]], bounds), _plot(points[edge[1]], bounds), Color("#685f51"), 2.0, true)
		for index in range(1, count):
			var from := _plot(points[index - 1], bounds)
			var to := _plot(points[index], bounds)
			draw_line(from, to, Color("#615242"), 2.6, true)
			draw_dashed_line(from, to, Color("#b44c27"), 3.0, 4.0)
		for index in LANDMARKS:
			var at := _plot(points[index], bounds)
			var text: String = LANDMARKS[index]
			if index in [14, 19] and points[index].size() > 2:
				text += "  +%d м" % int(points[index][2])
			var offset := Vector2(6, -6)
			var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			if at.x + 8 + text_width > bounds.end.x:
				offset.x = -text_width - 6
			if index in [4, 14]:
				offset.y = -10
			if index in [12, 19]:
				offset.y = 15
			draw_circle(at, 4, Color("#604128"))
			draw_circle(at, 2.4, Color("#ffbf75"))
			draw_string(font, at + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#322b24"))
		for service in layout.get("service_bays", []):
			var at := _plot(service, bounds) + Vector2(-9, -3)
			draw_circle(at, 5.0, Color("#33535a"))
			draw_line(at - Vector2(2.7, 0), at + Vector2(2.7, 0), Color("#fff4dc"), 1.7, true)
			draw_line(at - Vector2(0, 2.7), at + Vector2(0, 2.7), Color("#fff4dc"), 1.7, true)
	draw_string(font, bounds.position + Vector2(10, bounds.size.y - 9), "+  Ремонт фар", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#33535a"))
	draw_string(font, bounds.position + Vector2(10, 22), "↑ С", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#423828"))
	var marker := _plot([player_at.x, player_at.y], bounds).clamp(bounds.position + Vector2(12, 12), bounds.end - Vector2(12, 12))
	draw_circle(marker, 7.4, Color("#fff4d7"))
	draw_circle(marker, 4.4, Color("#238273"))
	draw_line(marker, marker + direction * 10.0, Color("#238273"), 3.0, true)
	draw_string(font, Vector2(21, size.y - 68), "Высота от гаража  %+d м" % relative_altitude, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#eddec0"))
	var controls := "V  Голос    •    1 ←    2 →    3 ↑    4 Стоп" if navigating else "За рулём   WASD   •   Пробел — тормоз"
	draw_string(font, Vector2(21, size.y - 45), controls, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f6e6c1"))
	draw_string(font, Vector2(21, size.y - 22), "M   Свернуть карту", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#c1ad93"))


func _plot(point: Array, area: Rect2) -> Vector2:
	var inner := area.grow(-23)
	return inner.position + (Vector2(point[0], point[1]) - MAP_EXTENT.position) / MAP_EXTENT.size * inner.size
