extends MultiMeshInstance3D
## First-person bucket. Build the two surfaces once, on purchase.

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const RIM := Color("#fff5d3")
const TEAL := Color("#278d88")
const METAL := Color("#22465a")
const SIDES := 16
# Staggered rows, starting at the back so the first fruit is easy to see.
const SLOTS := [
	Vector3(0, -0.70, -0.46), Vector3(-0.46, -0.70, 0),
	Vector3(0.46, -0.70, 0), Vector3(0, -0.70, 0.46),
	Vector3(-0.47, -0.16, -0.27), Vector3(0.47, -0.16, -0.27),
	Vector3(0.05, -0.13, 0.50), Vector3(-0.04, 0.29, 0.02),
]


func setup(fruit_mesh: Mesh) -> void:
	var body := Geometry.new(null, 1.0, 0.38)
	_band(body, 0.82, -1.22, 0.85, -1.13, METAL)
	_band(body, 0.85, -1.13, 1.00, -0.25, TEAL)
	_band(body, 1.00, -0.25, 1.03, -0.10, Color("#ffbc22"))
	_band(body, 1.03, -0.10, 1.09, -0.09, RIM)
	_band(body, 1.09, -0.09, 1.09, 0.0, RIM)
	_band(body, 1.09, 0.0, 0.96, 0.0, RIM)
	_band(body, 0.96, 0.0, 0.78, -1.05, Color("#087975"))
	var floor_center := Vector3.DOWN * 1.05
	for i in SIDES:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / SIDES)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / SIDES)
		body.triangle(floor_center, floor_center + a * 0.78, floor_center + b * 0.78, Color("#10565b"))
	_handle(body)
	# Raised fruit emblem on the front.
	body.blob(Vector3(0, -0.66, 0.94), Vector3(0.35, 0.23, 0.09), Color("#ffdb18"), 10)
	body.blob(Vector3(0.18, -0.4, 0.99), Vector3(0.15, 0.075, 0.055), Color("#93e43c"))
	body.build(self, "Pail")

	var fruit := MultiMesh.new()
	fruit.transform_format = MultiMesh.TRANSFORM_3D
	fruit.use_colors = true
	fruit.mesh = fruit_mesh
	fruit.instance_count = SLOTS.size()
	fruit.visible_instance_count = 0
	for i in SLOTS.size():
		var spot: Vector3 = SLOTS[i]
		var yaw := atan2(spot.x, spot.z)
		var angles := Vector3(0, yaw, 1.35 + 0.33 * (i % 3))
		var pose := Basis.from_euler(angles).scaled(Vector3.ONE * 1.22)
		fruit.set_instance_transform(i, Transform3D(pose, spot))
		fruit.set_instance_color(i, Color("#ffe12b") if i % 2 else Color("#ffcc0a"))
	multimesh = fruit
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	# Keep the handle clear of the touch button on narrower tablets.
	if get_parent() is Camera3D:
		position.x = minf(0.15, 0.072 * get_viewport().get_visible_rect().size.aspect())


func set_contents(amount: int, capacity: int) -> void:
	# For larger test capacities, spread the same eight models over the fill range.
	var visible_count := amount
	if capacity > SLOTS.size() and amount > 0:
		visible_count = 1 + floori(float(amount - 1) * (SLOTS.size() - 1) / (capacity - 1))
	multimesh.visible_instance_count = visible_count


func _band(body: Geometry, r0: float, y0: float, r1: float, y1: float, tint: Color) -> void:
	for i in SIDES:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / SIDES)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / SIDES)
		body.quad(a * r0 + Vector3.UP * y0, b * r0 + Vector3.UP * y0,
				b * r1 + Vector3.UP * y1, a * r1 + Vector3.UP * y1, tint)


func _handle(body: Geometry) -> void:
	# Fold the wire handle toward the far edge, clear of the opening.
	for side in [-1, 1]:
		var pivot := Vector3(1.04 * side, -0.28, 0)
		body.blob(pivot, Vector3(0.125, 0.14, 0.14), METAL)
		body.blob(pivot + Vector3.RIGHT * side * 0.10, Vector3.ONE * 0.07, RIM)
		var start := pivot
		for point in [Vector3(1.11 * side, 0.14, -0.54), Vector3(0.86 * side, 0.42, -0.96),
				Vector3(0.34 * side, 0.54, -1.12)]:
			var line: Vector3 = point - start
			var angles := Basis.looking_at(line).get_euler()
			body.box(start + line * 0.5, Vector3(0.06, 0.06, line.length() + 0.04), METAL, angles)
			start = point
	body.box(Vector3(0, 0.54, -1.12), Vector3(0.78, 0.15, 0.16), Color("#ffb326"))
