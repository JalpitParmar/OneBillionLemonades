@tool
extends StaticBody3D

# Radius and height of each ring along the fruit's long axis.
const PROFILE := [
	Vector2(0, -0.364), Vector2(0.061, -0.307), Vector2(0.16, -0.237),
	Vector2(0.229, -0.117), Vector2(0.241, 0.029), Vector2(0.204, 0.171),
	Vector2(0.126, 0.265), Vector2(0.052, 0.302), Vector2(0, 0.366)
]
const SIDES := 9
const FRUIT_SCALE := 0.44
const SURFACE_FRUIT := 1030
const Geometry := preload("res://scripts/environment/scenery_mesh.gd")

@export_range(1,1000000000) var starting_supply := 1000000000
@onready var remaining := starting_supply
var fruit_mesh: ArrayMesh
var leaf_mesh: ArrayMesh

@onready var collection_target: Area3D = $CollectionTarget
@onready var base_radius: float = ($PileCollision.shape as CylinderShape3D).radius


func take(requested: int) -> int:
	var amount := clampi(requested,0,remaining)
	remaining -= amount
	return amount


# Share the same irregular profile between the fruit and the cheap shadow mesh.
func _slope(fraction: float, angle: float) -> Vector3:
	var ridge := sin(angle * 3.0 + fraction * 4.0) * 0.105 + cos(angle * 5.0 - fraction * 3.0) * 0.065
	var height := 3.72 * (1.0 - pow(fraction, 1.34))
	var radius := fraction * (2.77 + ridge)
	var drift := Vector3(-0.27, 0, 0.11) * (1.0 - fraction)
	return drift + Vector3(cos(angle) * radius, height, sin(angle) * radius)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1845
	var fruit: Array[Transform3D] = []
	var shades: Array[Color] = []
	var leaves: Array[Transform3D] = []

	# Scatter over the visible slope only. A jittered golden-angle spiral
	# gives even coverage without horizontal courses or a grid of fruit.
	for i in SURFACE_FRUIT:
		var fraction: float = pow(float(i) / SURFACE_FRUIT, 0.45)
		var angle := i * 2.39996323
		var outward := Vector3(cos(angle), 0, sin(angle))
		var center := _slope(fraction, angle)
		center += outward * rng.randf_range(0.006, 0.096)
		center += outward.cross(Vector3.UP) * rng.randf_range(-0.058, 0.058)
		center.y += rng.randf_range(0.014, 0.126)
		var tilt := rng.randf_range(-1.23, 1.23)
		var axes := Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis(Vector3.RIGHT, PI / 2 + tilt)
		center.y = maxf(center.y, 0.106 + 0.054 * absf(sin(tilt)))
		var pose := Transform3D(axes.scaled(Vector3.ONE * FRUIT_SCALE), center)
		fruit.append(pose)
		shades.append(Color(1, rng.randf_range(0.68, 0.89), rng.randf_range(0.045, 0.105)))
		if rng.randf() < 0.065:
			leaves.append(pose.rotated_local(Vector3.UP, rng.randf_range(0, TAU)))

	fruit_mesh = _lemon_mesh()
	leaf_mesh = _leaf_mesh()
	_instance_mesh(fruit_mesh, fruit, shades)
	_instance_mesh(leaf_mesh, leaves, [])
	# An ochre core fills small gaps and casts one shadow for the entire pile.
	var proxy := MeshInstance3D.new()
	var shell := Geometry.new()
	for row in 10:
		var inner := row / 10.0
		var outer := (row + 1) / 10.0
		for i in 32:
			var a := TAU * i / 32
			var b := TAU * (i + 1) / 32
			if row == 0:
				shell.triangle(_slope(0, a), _slope(outer, b), _slope(outer, a), Color.WHITE)
			else:
				shell.quad(_slope(inner, a), _slope(inner, b), _slope(outer, b), _slope(outer, a), Color.WHITE)
	proxy.mesh = shell.make_mesh()
	var core := StandardMaterial3D.new()
	core.albedo_color = Color("#a67310")
	proxy.material_override = core
	add_child(proxy, false, Node.INTERNAL_MODE_BACK)


func _instance_mesh(geometry: Mesh, poses: Array[Transform3D], colors: Array[Color]) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = not colors.is_empty()
	batch.mesh = geometry
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
		if batch.use_colors:
			batch.set_instance_color(i, colors[i])
	var model := MultiMeshInstance3D.new()
	model.multimesh = batch
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model, false, Node.INTERNAL_MODE_BACK)


func _lemon_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in PROFILE.size() - 1:
		for j in SIDES:
			var a := _point(i, j)
			var b := _point(i, j + 1)
			var c := _point(i + 1, j + 1)
			var d := _point(i + 1, j)
			# Blend rounded normals with the face normal to retain subtle facets.
			var normal := (d - a).cross((b - a) + (c - d)).normalized()
			if i > 0:
				_add_vertex(surface, a, normal)
				_add_vertex(surface, b, normal)
				_add_vertex(surface, c, normal)
			if i < PROFILE.size() - 2:
				_add_vertex(surface, a, normal)
				_add_vertex(surface, c, normal)
				_add_vertex(surface, d, normal)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.56
	material.albedo_texture = preload("res://assets/surfaces/rind.png")
	surface.set_material(material)
	surface.index()
	return surface.commit()


func _point(ring: int, side: int) -> Vector3:
	var section: Vector2 = PROFILE[ring]
	var angle := TAU * (side % SIDES) / SIDES
	return Vector3(section.x * cos(angle), section.y, section.x * sin(angle))


func _add_vertex(surface: SurfaceTool, vertex: Vector3, normal: Vector3) -> void:
	var rounded := (vertex * Vector3(1, 0.5, 1)).normalized()
	surface.set_normal(rounded.lerp(normal, 0.09).normalized())
	surface.set_uv(Vector2(vertex.x + vertex.z * 0.42, vertex.y + vertex.z * 0.29))
	surface.add_vertex(vertex)


func _leaf_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stem := Vector3(0, 0.33, 0)
	var tip := Vector3(0.33, 0.405, 0)
	var ridge := Vector3(0.16, 0.43, 0)
	for side in [-1, 1]:
		var edge := Vector3(0.15, 0.356, 0.082 * side)
		surface.set_normal(Vector3(0, 1, side * 0.7).normalized())
		for point in [stem, edge, ridge, ridge, edge, tip]:
			surface.add_vertex(point)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#538037")
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(material)
	return surface.commit()
