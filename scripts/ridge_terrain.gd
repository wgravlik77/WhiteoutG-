extends Node3D

const TERRAIN_MATERIAL := preload("res://scripts/ridge_terrain.gdshader")
const TILE_CELLS := 24
const HORIZON_PEAKS := [
	[Vector2(-322, -45), Vector2(105, 167), 159.0],
	[Vector2(-151, -185), Vector2(150, 93), 121.0],
	[Vector2(73, -239), Vector2(108, 111), 172.0],
	[Vector2(245, -114), Vector2(102, 139), 135.0],
	[Vector2(348, 87), Vector2(112, 155), 179.0],
	[Vector2(315, 359), Vector2(97, 167), 147.0],
	[Vector2(237, 550), Vector2(119, 117), 169.0],
	[Vector2(34, 656), Vector2(142, 91), 147.0],
	[Vector2(-202, 576), Vector2(94, 136), 180.0],
	[Vector2(-303, 319), Vector2(105, 139), 155.0],
]

var origin := Vector2.ZERO
var spacing := 2.0
var dimensions := Vector2i.ZERO
var samples := PackedFloat32Array()


func build(layout: Dictionary) -> void:
	var corner: Array = layout.terrain_origin
	var count: Array = layout.terrain_size
	origin = Vector2(corner[0], corner[1])
	spacing = layout.terrain_step
	dimensions = Vector2i(count[0], count[1])
	samples = PackedFloat32Array(layout.terrain)
	var material := ShaderMaterial.new()
	material.shader = TERRAIN_MATERIAL
	for row in range(0, dimensions.y - 1, TILE_CELLS):
		for column in range(0, dimensions.x - 1, TILE_CELLS):
			var cells := Vector2i(mini(TILE_CELLS, dimensions.x - 1 - column), mini(TILE_CELLS, dimensions.y - 1 - row))
			_tile(Vector2i(column, row), cells, material)
	_horizon(material)


func height_at(at: Vector2) -> float:
	if samples.is_empty():
		return -0.065
	var grid := ((at - origin) / spacing).clamp(Vector2.ZERO, Vector2(dimensions - Vector2i.ONE))
	var cell := Vector2i(grid).min(dimensions - Vector2i(2, 2))
	var offset := grid - Vector2(cell)
	var a := _height(cell.x, cell.y)
	var b := _height(cell.x + 1, cell.y)
	var c := _height(cell.x, cell.y + 1)
	var d := _height(cell.x + 1, cell.y + 1)
	if offset.x + offset.y <= 1.0:
		return a + (b - a) * offset.x + (c - a) * offset.y
	return d + (c - d) * (1.0 - offset.x) + (b - d) * (1.0 - offset.y)


func _height(column: int, row: int) -> float:
	return samples[(row * dimensions.x + column) * 2]


func _tile(start: Vector2i, cells: Vector2i, material: ShaderMaterial) -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var distances := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in range(start.y, start.y + cells.y + 1):
		for column in range(start.x, start.x + cells.x + 1):
			vertices.append(Vector3(origin.x + column * spacing, _height(column, row), origin.y + row * spacing))
			var dx := _height(mini(column + 1, dimensions.x - 1), row) - _height(maxi(column - 1, 0), row)
			var dz := _height(column, mini(row + 1, dimensions.y - 1)) - _height(column, maxi(row - 1, 0))
			normals.append(Vector3(-dx, 2.0 * spacing, -dz).normalized())
			distances.append(Vector2(samples[(row * dimensions.x + column) * 2 + 1], 0))
	var stride := cells.x + 1
	for row in cells.y:
		for column in cells.x:
			var a := row * stride + column
			var b := a + 1
			var c := a + stride
			indices.append_array([a, b, c, b, c + 1, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = distances
	arrays[Mesh.ARRAY_INDEX] = indices
	var geometry := ArrayMesh.new()
	geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var patch := MeshInstance3D.new()
	patch.mesh = geometry
	patch.material_override = material
	add_child(patch)
	patch.create_trimesh_collision()


func _horizon(material: ShaderMaterial) -> void:
	const STEP := 10
	const MIN_X := -590
	const MAX_X := 590
	const MIN_Z := -450
	const MAX_Z := 860
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	var ground_end := origin + Vector2(dimensions - Vector2i.ONE) * spacing
	var inner := Rect2(origin + Vector2.ONE * STEP, ground_end - origin - Vector2.ONE * (STEP * 2))
	var stride := (MAX_X - MIN_X) / STEP + 1
	for z in range(MIN_Z, MAX_Z + 1, STEP):
		for x in range(MIN_X, MAX_X + 1, STEP):
			var point := Vector2(x, z)
			var edge := point.clamp(origin, ground_end)
			var distance := edge.distance_to(point)
			var valley := lerpf(height_at(edge) - 2.85, -37.0, smoothstep(0.0, 105.0, distance))
			var peaks := 0.0
			if distance > 36.0:
				for peak in HORIZON_PEAKS:
					var offset: Vector2 = (point - peak[0]) / peak[1]
					peaks = maxf(peaks, float(peak[2]) * exp(-offset.length_squared() * 1.15))
				var jagged := 11.0 * sin(point.x * 0.078 + point.y * 0.043) + 8.0 * sin(point.x * 0.039 - point.y * 0.107)
				peaks = (peaks + jagged) * smoothstep(36.0, 128.0, distance)
			vertices.append(Vector3(x, valley + peaks, z))
			if x == MAX_X or z == MAX_Z or inner.has_point(point):
				continue
			var a := vertices.size() - 1
			indices.append_array([a, a + 1, a + stride, a + 1, a + stride + 1, a + stride])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_uv(Vector2(12, 0))
	for vertex in vertices:
		surface.add_vertex(vertex)
	for index in indices:
		surface.add_index(index)
	surface.generate_normals()
	var scenery := MeshInstance3D.new()
	scenery.mesh = surface.commit()
	scenery.material_override = material
	scenery.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(scenery)
