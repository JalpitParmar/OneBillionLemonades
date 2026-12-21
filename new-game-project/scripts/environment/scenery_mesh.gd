@tool
extends RefCounted
## Batch static scenery into one indexed, vertex-colored surface per region.

const OAK := preload("res://assets/surfaces/oak.png")
const STONE := preload("res://assets/surfaces/aggregate.png")
const BARK := preload("res://assets/surfaces/bark.png")
const LEAVES := preload("res://assets/surfaces/canopy.png")
const SIDING := preload("res://assets/surfaces/siding.png")
const SLATE := preload("res://assets/surfaces/slate.png")

var _texture: Texture2D
var _tile: float
var _roughness: float
var _metallic: float
var _uv := PackedVector2Array()
var _positions := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _init(texture: Texture2D = null, tile := 1.0, roughness := 0.74, metallic := 0.0) -> void:
	_texture = texture
	_tile = tile
	_roughness = roughness
	_metallic = metallic


func _map(point: Vector3, normal: Vector3) -> void:
	if not _texture:
		return
	var uv := Vector2(point.x, -point.y)
	match normal.abs().max_axis_index():
		Vector3.AXIS_X:
			uv.x = point.z
		Vector3.AXIS_Y:
			uv.y = point.z
	_uv.append(uv / _tile)


func triangle(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var start := _positions.size()
	var normal := (b - a).cross(c - a).normalized()
	for point in [a, b, c]:
		_map(point, normal)
		_positions.append(point)
		_normals.append(normal)
		_colors.append(tint)
	_indices.append_array(PackedInt32Array([start, start + 2, start + 1]))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var start := _positions.size()
	triangle(a, b, c, tint)
	_map(d, _normals[start])
	_positions.append(d)
	_normals.append(_normals[start])
	_colors.append(tint)
	_indices.append_array(PackedInt32Array([start, start + 3, start + 2]))


func box(center: Vector3, dimensions: Vector3, tint: Color, angles := Vector3.ZERO) -> void:
	var axes := Basis.from_euler(angles)
	var x := axes.x * (dimensions.x * 0.5)
	var y := axes.y * (dimensions.y * 0.5)
	var z := axes.z * (dimensions.z * 0.5)
	_face(center + z, x, y, tint)
	_face(center - z, -x, y, tint)
	_face(center + x, -z, y, tint)
	_face(center - x, z, y, tint)
	_face(center + y, x, -z, tint)
	_face(center - y, x, z, tint)


func _face(p: Vector3, u: Vector3, v: Vector3, tint: Color) -> void:
	quad(p - u - v, p + u - v, p + u + v, p - u + v, tint)


func blob(center: Vector3, radii: Vector3, tint: Color, sides := 7, rings := 4) -> void:
	var first := _positions.size()
	var lower := PackedVector3Array()
	for row in rings + 1:
		var latitude := PI * (float(row) / rings - 0.5)
		var upper := PackedVector3Array()
		for i in sides:
			var angle := TAU * (i + 0.5 * row) / sides
			var point := Vector3(cos(angle) * cos(latitude), sin(latitude), sin(angle) * cos(latitude))
			upper.append(center + radii * point)
		if row > 0:
			for i in sides:
				var j := (i + 1) % sides
				if row > 1:
					triangle(lower[i], upper[i], lower[j], tint)
				if row < rings:
					triangle(lower[j], upper[i], upper[j], tint)
		lower = upper
	# Smooth ellipsoids without subdividing their silhouettes.
	for i in range(first, _positions.size()):
		_normals[i] = ((_positions[i] - center) / (radii * radii)).normalized()


func make_mesh(two_sided := false) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _positions
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	if _texture:
		arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _indices
	var geometry := ArrayMesh.new()
	geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.albedo_texture = _texture
	material.roughness = _roughness
	material.metallic = _metallic
	if two_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	geometry.surface_set_material(0, material)
	return geometry


func build(parent: Node3D, label: String) -> void:
	var model := MeshInstance3D.new()
	model.name = label
	model.mesh = make_mesh()
	if label in ["HillsAndClouds", "Paving", "Pail"]:
		model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(model, false, Node.INTERNAL_MODE_BACK)
