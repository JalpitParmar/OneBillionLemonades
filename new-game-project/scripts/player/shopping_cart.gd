extends CollisionShape3D
## Shares the player's swept movement. Steering checks the arc around the player.

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const OFFSET := Vector3(0, 0.5, -0.82)
const TEAL := Color("#33928a")
const NAVY := Color("#203c54")
const GOLD := Color("#ffac22")
const CREAM := Color("#fff4cf")
const SLOTS := 24

var model: MultiMeshInstance3D
var _query := PhysicsShapeQueryParameters3D.new()
var _fruit := MultiMesh.new()


func setup(mesh: Mesh) -> void:
	var player := get_parent() as CharacterBody3D
	_query.shape = shape
	_query.exclude = [player.get_rid()]
	_query.collision_mask = player.collision_mask
	var frame := Geometry.new(null, 1.0, 0.34, 0.48)
	frame.box(Vector3(0, 0.46, 0), Vector3(0.54, 0.05, 0.64), NAVY)
	for side in [-1, 1]:
		var x: float = 0.25 * side
		frame.box(Vector3(x, 0.21, 0), Vector3(0.05, 0.05, 0.55), TEAL)
		for z in [-0.24, 0.24]:
			frame.box(Vector3(x, 0.34, z), Vector3(0.04, 0.32, 0.04), CREAM)
			frame.blob(Vector3(x, 0.105, z), Vector3(0.055, 0.105, 0.105), NAVY, 10, 6)
			frame.blob(Vector3(x * 1.17, 0.105, z), Vector3(0.022, 0.054, 0.054), GOLD)
		for i in 7:
			frame.box(Vector3(x, 0.65, -0.3 + i * 0.1), Vector3(0.034, 0.36, 0.032), TEAL)
		for i in 5:
			frame.box(Vector3(-0.2 + i * 0.1, 0.65, side * 0.3), Vector3(0.032, 0.36, 0.034), TEAL)
		for y in [0.62, 0.82]:
			var tint := GOLD if y > 0.7 else TEAL
			frame.box(Vector3(x, y, 0), Vector3(0.045, 0.045, 0.64), tint)
			frame.box(Vector3(0, y, side * 0.3), Vector3(0.54, 0.045, 0.046), tint)
		frame.box(Vector3(x, 0.87, 0.32), Vector3(0.035, 0.16, 0.035), CREAM, Vector3(0.32, 0, 0))
	frame.box(Vector3(0, 0.95, 0.345), Vector3(0.54, 0.055, 0.055), NAVY)
	frame.box(Vector3(0, 0.95, 0.345), Vector3(0.4, 0.068, 0.068), GOLD)
	model = MultiMeshInstance3D.new()
	add_child(model)
	model.position.y = -OFFSET.y
	frame.build(model, "Basket")
	_fruit.transform_format = MultiMesh.TRANSFORM_3D
	_fruit.use_colors = true
	_fruit.mesh = mesh
	_fruit.instance_count = SLOTS
	_fruit.visible_instance_count = 0
	for i in SLOTS:
		var spot := Vector3((i % 3 - 1) * 0.15, 0.56 + floorf(i / 12.0) * 0.15,
				(floorf((i % 12) / 3.0) - 1.5) * 0.135)
		var pose := Basis(Vector3.FORWARD, 0.55 * sin(i)).scaled(Vector3.ONE * 0.245)
		_fruit.set_instance_transform(i, Transform3D(pose, spot))
		_fruit.set_instance_color(i, Color("#ffe62f") if i % 2 else Color("#ffca09"))
	model.multimesh = _fruit


func set_contents(count: int, capacity: int) -> void:
	_fruit.visible_instance_count = ceili(float(count) * mini(capacity, SLOTS) / capacity)


func try_steer(angle: float, ignore := RID()) -> bool:
	var pose := Transform3D(Basis(Vector3.UP, angle), OFFSET.rotated(Vector3.UP, angle))
	_query.exclude = [get_parent().get_rid(), ignore] if ignore.is_valid() else [get_parent().get_rid()]
	_query.transform = get_parent_node_3d().global_transform * pose
	if not get_world_3d().direct_space_state.intersect_shape(_query, 1).is_empty():
		return false
	transform = pose
	return true


func follow_view(delta: float) -> void:
	var angle := rotation.y
	if not is_zero_approx(angle):
		# Bound each step even after a slow frame or a fast swipe.
		try_steer(rotate_toward(angle, 0.0, minf(6.0 * delta, 0.1)))
