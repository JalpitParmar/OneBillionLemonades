@tool
extends Area3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const STEEL := Color("#b4bdc1")
const GLOW := Color("#daf3ed")
const CORAL := Color("#b4402c")
const DARK := Color("#2e353a")

@export var hand_model := false
var detached := false
var stream: MeshInstance3D
var jar_units := 0
var capacity_units := 10
var _motion: Tween

@onready var jar: Node3D = $Jar
@onready var _lever: Node3D = $Lever
@onready var _fruit: MeshInstance3D = $LoadedHalf
@onready var _juice: MeshInstance3D = $Jar/Juice


func _ready() -> void:
	if hand_model:
		_build_hand()
	else:
		_build_press()
	_build_jar()
	stream = MeshInstance3D.new()
	var flow := CylinderMesh.new()
	flow.top_radius = 0.012
	flow.bottom_radius = 0.007
	flow.height = 0.25
	flow.radial_segments = 6
	var juice := StandardMaterial3D.new()
	juice.albedo_color = Color("#ffbe10")
	flow.material = juice
	stream.mesh = flow
	stream.position = Vector3(0.475, 0.34 if hand_model else 0.22, 0)
	stream.hide()
	add_child(stream)


func _build_hand() -> void:
	$HandleTarget.disabled = true
	$PressTarget.position = Vector3(0.475, 0.53, 0)
	$PressTarget.shape = BoxShape3D.new()
	$PressTarget.shape.size = Vector3(0.45, 0.33, 0.45)
	_fruit.position = Vector3(0.475, 0.55, 0)
	var frame := Geometry.new(null, 1.0, 0.34, 0.4)
	frame.box(Vector3(0.475, 0.01, 0), Vector3(0.51, 0.02, 0.45), DARK)
	for side: float in [-1.0, 1.0]:
		frame.box(Vector3(0.475 + side * 0.208, 0.27, 0), Vector3(0.032, 0.53, 0.045), STEEL)
	frame.build(self, "Cradle")
	var bowl := Geometry.new(null, 1.0, 0.28)
	_band(bowl, 0.036, 0.44, 0.206, 0.52, CORAL)
	_band(bowl, 0.206, 0.52, 0.206, 0.56, CORAL)
	_band(bowl, 0.206, 0.56, 0.182, 0.56, GLOW)
	_band(bowl, 0.182, 0.56, 0.047, 0.49, STEEL)
	_band(bowl, 0.085, 0.5, 0.026, 0.64, Color("#ffbe2a"))
	var top := Node3D.new()
	top.position.x = 0.475
	add_child(top)
	bowl.build(top, "HandReamer")


func busy() -> bool:
	return _motion != null and _motion.is_running()


func show_lemon(mesh: Mesh, size: float) -> void:
	_fruit.mesh = mesh
	_fruit.scale = Vector3.ONE * size
	_fruit.rotation.z = PI if hand_model else PI / 2
	_fruit.show()


func can_squeeze(amount: int) -> bool:
	return jar_units + amount <= capacity_units


func squeeze(amount: int) -> bool:
	if busy() or detached or not can_squeeze(amount):
		return false
	jar_units += amount

	# Animate the hand lever independently of inventory and input.
	if _motion:
		_motion.kill()
	_motion = create_tween()
	if hand_model:
		_motion.tween_property(_fruit, "rotation:y", PI, 0.26).as_relative()
		_motion.tween_callback(_fruit.hide)
	else:
		_motion.tween_property(_lever, "rotation:z", 0.0, 0.12)
		_motion.tween_callback(_fruit.hide)
		_motion.tween_property(_lever, "rotation:z", deg_to_rad(36), 0.2)
	_motion.tween_callback(stream.show)
	_motion.tween_method(show_level, float(jar_units - amount), float(jar_units), 0.4)
	_motion.tween_callback(stream.hide)
	return true


func dispense(amount: int) -> bool:
	if amount <= 0 or jar_units < amount:
		return false
	jar_units -= amount
	return true


func show_level(units: float) -> void:
	_juice.visible = units > 0.0
	if _juice.visible:
		var height := 0.268 * clampf(units / capacity_units, 0.0, 1.0)
		_juice.scale.y = height
		_juice.position.y = 0.025 + height * 0.5


func _build_press() -> void:
	var g := Geometry.new(null, 1.0, 0.26, 0.62)
	g.box(Vector3(-0.04, 0.034, 0), Vector3(0.55, 0.068, 0.46), DARK)
	g.box(Vector3(-0.04, 0.083, 0), Vector3(0.53, 0.039, 0.44), CORAL)
	g.box(Vector3(-0.25, 0.331, 0), Vector3(0.074, 0.48, 0.092), STEEL)
	g.blob(Vector3(-0.25, 0.55, 0), Vector3(0.065, 0.065, 0.084), DARK)
	_band(g, 0.143, 0.10, 0.095, 0.265, CORAL)
	_band(g, 0.102, 0.265, 0.218, 0.362, STEEL)
	_band(g, 0.218, 0.362, 0.218, 0.397, CORAL)
	_band(g, 0.218, 0.397, 0.192, 0.397, GLOW)
	_band(g, 0.192, 0.397, 0.135, 0.363, DARK)
	_band(g, 0.135, 0.363, 0.097, 0.385, STEEL)
	# Fluted reamer and a short channel ending over the jar.
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 16)
		var tint := Color("#ff9822") if i % 2 else Color("#ffca32")
		g.triangle(a * 0.1 + Vector3.UP * 0.385, b * 0.1 + Vector3.UP * 0.385, Vector3.UP * 0.52, tint)
	g.box(Vector3(0.33, 0.355, 0), Vector3(0.30, 0.024, 0.095), STEEL, Vector3(0, 0, -0.075))
	for z in [-0.05, 0.05]:
		g.box(Vector3(0.33, 0.372, z), Vector3(0.30, 0.04, 0.013), GLOW, Vector3(0, 0, -0.075))
	_band(g, 0.144, 0.11, 0.139, 0.128, STEEL)
	for side: float in [-1.0, 1.0]:
		g.blob(Vector3(-0.25, 0.55, side * 0.083), Vector3(0.036, 0.036, 0.013), STEEL, 10)
		for x in [-0.26, 0.18]:
			g.blob(Vector3(x, 0.104, side * 0.18), Vector3(0.016, 0.006, 0.016), STEEL)
	g.build(self, "Press")

	var arm := Geometry.new(null, 1.0, 0.35, 0.42)
	arm.box(Vector3(0.31, 0, 0), Vector3(0.62, 0.055, 0.068), STEEL)
	arm.box(Vector3(0.54, 0, 0), Vector3(0.223, 0.089, 0.105), CORAL)
	arm.blob(Vector3(0.25, -0.078, 0), Vector3(0.154, 0.092, 0.154), DARK, 12, 4)
	arm.build(_lever, "Handle")


func _build_jar() -> void:
	var g := Geometry.new(null, 1.0, 0.26, 0.62)
	_band(g, 0.165, 0, 0.18, 0.025, STEEL)
	_band(g, 0.18, 0.025, 0.165, 0.035, GLOW)
	_band(g, 0.173, 0.292, 0.143, 0.308, STEEL)
	_band(g, 0.152, 0.308, 0.152, 0.332, GLOW)
	_band(g, 0.152, 0.332, 0.132, 0.332, STEEL)
	_band(g, 0.132, 0.332, 0.132, 0.305, GLOW)
	for z in [-0.146, 0.146]:
		g.box(Vector3(-0.093, 0.178, z), Vector3(0.012, 0.17, 0.012), GLOW)
	for i in 9:
		var width := 0.052 if i % 2 == 0 else 0.028
		g.box(Vector3(0, 0.054 + i * 0.026, 0.174), Vector3(width, 0.004, 0.003), GLOW)
	g.build($Jar, "GlassTrim")


func _band(g: Geometry, r1: float, y1: float, r2: float, y2: float, tint: Color) -> void:
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 16)
		g.quad(a * r1 + Vector3.UP * y1, b * r1 + Vector3.UP * y1,
			b * r2 + Vector3.UP * y2, a * r2 + Vector3.UP * y2, tint)
