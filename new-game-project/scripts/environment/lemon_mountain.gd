@tool
extends StaticBody3D

# Radius and height of each ring along the fruit's long axis.
const PROFILE := [
	Vector2(0, -0.364), Vector2(0.061, -0.307), Vector2(0.16, -0.237),
	Vector2(0.229, -0.117), Vector2(0.241, 0.029), Vector2(0.204, 0.171),
	Vector2(0.126, 0.265), Vector2(0.052, 0.302), Vector2(0, 0.366)
]
const SIDES := 9
const LAYERS := 11

var fruit_mesh: ArrayMesh
var leaf_mesh: ArrayMesh

@onready var collection_target: Area3D = $CollectionTarget
@onready var base_radius: float = ($PileCollision.shape as CylinderShape3D).radius


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1845
	var fruit: Array[Transform3D] = []
	var shades: Array[Color] = []
	var leaves: Array[Transform3D] = []

	# Stagger rows and offset the upper layers to break up the grid.
	for level in LAYERS:
		var radius := 2.78 - level * 0.277
		var offset := Vector2(0.15 * sin(level), 0.16 * cos(level * 1.5))
		for row in range(-7, 8):
			for column in range(-6, 7):
				var point := Vector2(column * 0.515 + (row & 1) * 0.2575, row * 0.45) + offset
				var distance := point.length()
				if distance > radius + rng.randf_range(-0.16, 0.16) and (row != 0 or column != 0):
					continue
				# Skip the buried core, retaining two rows beneath the visible shell.
				if distance < radius - 1.1:
					continue
				var scale_factor := rng.randf_range(0.91, 1.1)
				var height := 0.218 if level == 0 else 0.22 + level * 0.364 + rng.randf_range(-0.065, 0.065)
				var position_3d := Vector3(point.x + rng.randf_range(-0.062, 0.062), height, point.y + rng.randf_range(-0.062, 0.062))
				var tilt := 0.23 if level == 0 else 0.78
				var angles := Vector3(PI / 2 + rng.randf_range(-tilt, tilt), rng.randf_range(0, TAU), 0)
				var orientation := Basis.from_euler(angles).scaled(Vector3.ONE * scale_factor)
				var pose := Transform3D(orientation, position_3d)
				fruit.append(pose)
				var shade := Color(1, rng.randf_range(0.73, 0.91), rng.randf_range(0.01, 0.065))
				if distance < radius - 0.43:
					shade = shade.darkened(0.27)
				shades.append(shade)
				if rng.randf() < 0.29 and distance >= radius - 0.42:
					leaves.append(pose.rotated_local(Vector3.UP, rng.randf_range(0, TAU)))

	fruit_mesh = _lemon_mesh()
	leaf_mesh = _leaf_mesh()
	_instance_mesh(fruit_mesh, fruit, shades)
	_instance_mesh(leaf_mesh, leaves, [])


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
	material.roughness = 0.83
	surface.set_material(material)
	surface.index()
	return surface.commit()


func _point(ring: int, side: int) -> Vector3:
	var section: Vector2 = PROFILE[ring]
	var angle := TAU * (side % SIDES) / SIDES
	return Vector3(section.x * cos(angle), section.y, section.x * sin(angle))


func _add_vertex(surface: SurfaceTool, vertex: Vector3, normal: Vector3) -> void:
	var rounded := (vertex * Vector3(1, 0.5, 1)).normalized()
	surface.set_normal(rounded.lerp(normal, 0.32).normalized())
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
	material.albedo_color = Color("#65ad26")
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(material)
	return surface.commit()
