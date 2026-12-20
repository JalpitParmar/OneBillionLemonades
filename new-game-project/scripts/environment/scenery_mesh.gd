@tool
extends RefCounted
## Batch static scenery into one indexed, vertex-colored surface per region.

var _positions := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func triangle(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	var start := _positions.size()
	var normal := (b - a).cross(c - a).normalized()
	for point in [a, b, c]:
		_positions.append(point)
		_normals.append(normal)
		_colors.append(tint)
	_indices.append_array(PackedInt32Array([start, start + 2, start + 1]))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	var start := _positions.size()
	triangle(a, b, c, tint)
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
	# Offset adjacent rings for a faceted silhouette without a texture.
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


func make_mesh(two_sided := false) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _positions
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var geometry := ArrayMesh.new()
	geometry.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	if two_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	geometry.surface_set_material(0, material)
	return geometry


func build(parent: Node3D, label: String) -> void:
	var model := MeshInstance3D.new()
	model.name = label
	model.mesh = make_mesh()
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(model, false, Node.INTERNAL_MODE_BACK)
