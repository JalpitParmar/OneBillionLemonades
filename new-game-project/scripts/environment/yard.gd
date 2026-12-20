@tool
extends StaticBody3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const SHADOW := preload("res://scenes/environment/contact_shadow.tscn")
const PAVING := Color("#e1cfad")
const ASPHALT := Color("#627181")
const BARK := Color("#89503a")

var _rng := RandomNumberGenerator.new()
var _shadows: Array[Transform3D] = []


func _ready() -> void:
	_rng.seed = 573
	var paving := Geometry.new()
	_street(paving)
	_walkway(paving)
	paving.build(self, "Paving")
	var garden := Geometry.new()
	_trees(garden)
	_borders(garden)
	_wildflowers(garden)
	garden.build(self, "Garden")
	_grass()
	_backdrop()
	# Reuse the existing soft shadow texture in a single batch.
	var patch := SHADOW.instantiate() as MeshInstance3D
	_batch(patch.mesh, _shadows, "GroundShade")
	patch.free()


func _street(g: Geometry) -> void:
	# Corner lot. All paving is flush with the original walkable plane.
	g.box(Vector3(-11, -0.045, 0), Vector3(5.2, 0.1, 116), ASPHALT)
	g.box(Vector3(25.8, -0.045, 5.3), Vector3(68.4, 0.1, 5.2), ASPHALT)
	for i in range(-10, 11):
		g.box(Vector3(-11, 0.011, i * 5), Vector3(0.115, 0.01, 2.3), PAVING)
	for i in range(1, 13):
		g.box(Vector3(i * 5 - 10, 0.011, 5.3), Vector3(2.3, 0.01, 0.115), PAVING)
	for i in range(-13, 1):
		g.box(Vector3(-7.63, -0.03, i * 2 + 0.17), Vector3(1.52, 0.1, 1.976), PAVING)
	for i in range(-4, 12):
		g.box(Vector3(i * 2 + 0.6, -0.03, 1.93), Vector3(1.976, 0.1, 1.52), PAVING)
	# The drive turns into the garage behind the stand.
	g.box(Vector3(-4.025, -0.046, -11.38), Vector3(5.7, 0.12, 4.06), Color("#b5af9f"))
	for i in 3:
		g.box(Vector3(-4.025, 0.017, -12.34 + i), Vector3(5.7, 0.006, 0.022), Color("#908e83"))
	g.box(Vector3(-4.55, -0.044, -6.3), Vector3(4.6, 0.1, 4.14), PAVING)


func _walkway(g: Geometry) -> void:
	for i in 12:
		var z := -11.87 + i * 1.13
		var x := 0.45 - 0.042 * z + 0.31 * sin(z * 0.65)
		var y_turn := _rng.randf_range(-0.1, 0.1)
		var stone := PAVING.lerp(Color("#f6db94"), _rng.randf_range(0, 0.42))
		g.box(Vector3(x, -0.02, z), Vector3(_rng.randf_range(1.54, 1.76), 0.09, 0.94), stone, Vector3(0, y_turn, 0))
	for i in 3:
		g.box(Vector3(-0.78 - i * 0.6, -0.024, -5.59 + i * 0.11), Vector3(0.51, 0.09, 0.88), PAVING, Vector3(0, 0.15, 0))


func _trees(g: Geometry) -> void:
	for p: Vector3 in [
		Vector3(-8.28, 1.22, -23.6), Vector3(-6.1, 0.92, -0.86),
		Vector3(9.68, 1.08, -12.2), Vector3(7.5, 0.97, -4.35),
		Vector3(11.78, 0.72, -7.64), Vector3(4.86, 0.85, 0.42),
		Vector3(-16.1, 1.34, -10.1), Vector3(-16.4, 0.92, -2.3),
		Vector3(-15.75, 1.01, 9.6), Vector3(-6.3, 0.98, 10.7),
		Vector3(3.97, 1.2, 11.25), Vector3(12.5, 0.88, 11.6),
		Vector3(-3.2, 1.32, -23.9), Vector3(5.1, 1.24, -24.2)
	]:
		_tree(g, Vector3(p.x, 0, p.z), p.y)


func _tree(g: Geometry, at: Vector3, s: float) -> void:
	var leaf := Color("#71af29").lerp(Color("#28955c"), _rng.randf())
	g.box(at + Vector3.UP * 1.78 * s, Vector3(0.51, 3.6, 0.54) * s, BARK, Vector3(0, 0.52, 0.046))
	for side: float in [-1.0, 1.0]:
		g.box(at + Vector3(side * 0.6, 2.5, 0) * s, Vector3(0.27, 2.18, 0.3) * s, BARK, Vector3(0, 0, -side * 0.72))
		var top := at + Vector3(side * 1.39, _rng.randf_range(3.35, 4.26), 0.25) * s
		g.blob(top, Vector3(1.82, 1.55, 1.76) * s, leaf, 7, 4)
	g.blob(at + Vector3(0, 4.1, -0.61) * s, Vector3(2.46, 1.97, 2.21) * s, leaf.darkened(0.19))
	g.blob(at + Vector3(-0.32, 5.5, 0) * s, Vector3(2.13, 2.02, 1.87) * s, leaf.lerp(Color("#b6d937"), 0.42))
	_shade(at + Vector3(0.74, 0, -0.56), 6.3 * s, 4.5 * s)
	var trunk := CylinderShape3D.new()
	trunk.radius = 0.29 * s
	trunk.height = 3 * s
	_solid(trunk, at + Vector3.UP * trunk.height * 0.5)


func _borders(g: Geometry) -> void:
	# A low fence and flowering hedges frame the lot, away from walking routes.
	for i in 10:
		var z := -19.0 + i * 2.0
		g.box(Vector3(10.85, 0.62, z), Vector3(0.22, 1.24, 0.22), Color("#fff0ce"))
		if i < 9:
			for y in [0.38, 0.89]:
				g.box(Vector3(10.85, y, z + 1), Vector3(0.13, 0.18, 2), Color("#e3c595"))
	var fence := BoxShape3D.new()
	fence.size = Vector3(0.24, 1.2, 18.24)
	_solid(fence, Vector3(10.85, 0.6, -10))
	for i in 7:
		_bush(g, Vector3(2.94 + i * 0.55, 0, -12.82), 0.6)
	for center: Vector3 in [Vector3(8.8, 0, -12), Vector3(7.8, 0, -4.7), Vector3(-5.66, 0, -0.84), Vector3(5.1, 0, 0.54), Vector3(-15.77, 0, -10.3)]:
		for i in 4:
			var offset := Vector3(_rng.randf_range(-0.77, 0.77), 0, _rng.randf_range(-0.65, 0.65))
			_bush(g, center + offset, _rng.randf_range(0.45, 0.92))


func _bush(g: Geometry, at: Vector3, radius: float) -> void:
	var tint := Color("#338946").lerp(Color("#a0c733"), _rng.randf())
	g.blob(at + Vector3.UP * radius * 0.25, Vector3(radius, radius * 0.86, radius), tint, 7, 3)
	_shade(at, radius * 2.65, radius * 2.1)
	for i in 3:
		var p := Vector3(_rng.randf_range(-0.51, 0.51), 0.98, _rng.randf_range(-0.46, 0.46))
		g.blob(at + p * radius, Vector3.ONE * 0.087, Color("#ff8051") if i == 0 else Color("#fff6cc"), 5, 2)


func _wildflowers(g: Geometry) -> void:
	# Small white and coral flowers punctuate the grass beside the footpath.
	for patch: Vector3 in [
		Vector3(2.13, 0, -2.64), Vector3(-1.93, 0, -3.55), Vector3(-0.8, 0, -7.48),
		Vector3(4.46, 0, -4.65), Vector3(1.92, 0, -7.0), Vector3(8.21, 0, -5.6)
	]:
		for i in 5:
			var base := patch + Vector3(_rng.randf_range(-0.35, 0.35), 0, _rng.randf_range(-0.32, 0.32))
			var h := _rng.randf_range(0.22, 0.42)
			g.box(base + Vector3.UP * h * 0.5, Vector3(0.017, h, 0.017), Color("#46851e"))
			var head := base + Vector3.UP * h
			var tint := Color("#fff8de") if i % 3 else Color("#ff7351")
			for petal in 5:
				var a := TAU * petal / 5.0
				var offset := Vector3(cos(a), sin(a) * 0.68, -sin(a) * 0.73)
				g.blob(head + offset * 0.054, Vector3(0.047, 0.032, 0.044), tint, 4, 2)
			g.blob(head + Vector3(0, 0.022, 0.02), Vector3.ONE * 0.044, Color("#ffb41d"), 5, 2)


func _shade(at: Vector3, width: float, depth: float) -> void:
	_shadows.append(Transform3D(Basis.from_scale(Vector3(width, 1, depth)), at + Vector3.UP * 0.032))


func _solid(shape: Shape3D, at: Vector3) -> void:
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = at
	add_child(collider, false, Node.INTERNAL_MODE_BACK)


func _grass() -> void:
	_rng.seed = 517
	# One small two-sided tuft, instanced in the yard. No per-blade nodes or physics.
	var tuft := Geometry.new()
	for i in 13:
		var angle := _rng.randf_range(0, TAU)
		var out := Vector3(cos(angle), 0, sin(angle))
		var base := out * _rng.randf_range(0.01, 0.31)
		var half := out.cross(Vector3.UP) * _rng.randf_range(0.022, 0.044)
		var tip := base + Vector3.UP * _rng.randf_range(0.12, 0.29) + out * 0.095
		var color := Color("#61a721").lerp(Color("#c3ea34"), _rng.randf())
		tuft.triangle(base + half, base - half, tip, color)
	var poses: Array[Transform3D] = []
	for i in 1550:
		var x := _rng.randf_range(-6.82, 10.74)
		var z := _rng.randf_range(-13.12, 1.06)
		if x < -0.96 and z < -9.1:
			continue
		if x < -2.05 and z < -4.04 and z > -8.6:
			continue
		if absf(x - (0.45 - 0.042 * z + 0.31 * sin(z * 0.65))) < 1.08:
			continue
		if x < 0 and absf(z + 5.5) < 0.7:
			continue
		var distance := Vector2(x - 5.05, z + 8.95).length()
		if distance < 3.13:
			continue
		var s := _rng.randf_range(0.52, 1.44)
		if distance < 3.85 or absf(x) < 2.65:
			s *= 0.67
		var basis_3d := Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * s)
		poses.append(Transform3D(basis_3d, Vector3(x, 0, z)))
	_batch(tuft.make_mesh(true), poses, "Meadow")


func _batch(mesh: Mesh, poses: Array[Transform3D], label: String) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i in poses.size():
		batch.set_instance_transform(i, poses[i])
	var model := MultiMeshInstance3D.new()
	model.name = label
	model.multimesh = batch
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model, false, Node.INTERNAL_MODE_BACK)


func _backdrop() -> void:
	# Cool distant silhouettes keep the warm house and fruit in focus.
	var g := Geometry.new()
	for i in 18:
		var angle := i * TAU / 18.0
		var axis := Vector3(cos(angle), 0, sin(angle))
		var tint := Color("#76b378").lerp(Color("#86c78b"), _rng.randf())
		var hill := axis * _rng.randf_range(40, 49)
		g.blob(hill - Vector3.UP * 2, Vector3(16, _rng.randf_range(8, 15), 14), tint, 9, 5)
		for j in 3:
			var bush := axis * _rng.randf_range(26, 34) + axis.cross(Vector3.UP) * (j - 1) * 4
			g.blob(bush, Vector3(4.43, _rng.randf_range(2.6, 6.5), 4.1), tint.darkened(0.14), 7, 3)
		if i % 2 == 0:
			var cloud := axis * 45 + Vector3.UP * _rng.randf_range(16, 24)
			for j in 3:
				var p := cloud + axis.cross(Vector3.UP) * (j - 1) * 4.4
				g.blob(p, Vector3(5.5, 3.54 if j == 1 else 1.86, 4.48), Color("#fff9e6"), 7, 4)
	g.build(self, "HillsAndClouds")
