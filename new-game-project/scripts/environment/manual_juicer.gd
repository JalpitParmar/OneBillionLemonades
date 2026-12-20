@tool
extends Area3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const STEEL := Color("#94b4be")
const GLOW := Color("#daf3ed")
const CORAL := Color("#ee5035")
const DARK := Color("#153f46")

var loaded := false
var jar_units := 0
var _motion: Tween

@onready var jar: Node3D = $Jar
@onready var _lever: Node3D = $Lever
@onready var _fruit: MeshInstance3D = $LoadedHalf
@onready var _juice: MeshInstance3D = $Jar/Juice


func _ready() -> void:
	_build_press()
	_build_jar()


func load_half(half_mesh: Mesh) -> void:
	if loaded:
		return
	loaded = true
	_fruit.mesh = half_mesh
	_fruit.show()


func squeeze(units_per_half: int) -> bool:
	if not loaded:
		return false
	loaded = false
	_fruit.hide()
	jar_units += units_per_half
	show_level(jar_units)

	# Animate the hand lever independently of inventory and input.
	if _motion:
		_motion.kill()
	_motion = create_tween()
	_motion.tween_property(_lever, "rotation:z", 0.0, 0.12)
	_motion.tween_property(_lever, "rotation:z", deg_to_rad(36), 0.2)
	return true


func dispense(amount: int) -> bool:
	if amount <= 0 or jar_units < amount:
		return false
	jar_units -= amount
	return true


func show_level(units: float) -> void:
	# The HUD is exact. Compress the visual height without imposing a jar capacity.
	_juice.visible = units > 0.0
	if _juice.visible:
		var height := 0.268 * (1.0 - 1.0 / sqrt(1.0 + units))
		_juice.scale.y = height
		_juice.position.y = 0.025 + height * 0.5


func _build_press() -> void:
	var g := Geometry.new()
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
	g.build(self, "Press")

	var arm := Geometry.new()
	arm.box(Vector3(0.31, 0, 0), Vector3(0.62, 0.055, 0.068), STEEL)
	arm.box(Vector3(0.54, 0, 0), Vector3(0.223, 0.089, 0.105), CORAL)
	arm.blob(Vector3(0.25, -0.078, 0), Vector3(0.154, 0.092, 0.154), DARK, 12, 4)
	arm.build(_lever, "Handle")


func _build_jar() -> void:
	var g := Geometry.new()
	_band(g, 0.165, 0, 0.18, 0.025, STEEL)
	_band(g, 0.18, 0.025, 0.165, 0.035, GLOW)
	_band(g, 0.173, 0.292, 0.143, 0.308, STEEL)
	_band(g, 0.152, 0.308, 0.152, 0.332, GLOW)
	_band(g, 0.152, 0.332, 0.132, 0.332, STEEL)
	_band(g, 0.132, 0.332, 0.132, 0.305, GLOW)
	for z in [-0.146, 0.146]:
		g.box(Vector3(-0.093, 0.178, z), Vector3(0.012, 0.17, 0.012), GLOW)
	g.build($Jar, "GlassTrim")


func _band(g: Geometry, r1: float, y1: float, r2: float, y2: float, tint: Color) -> void:
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 16)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 16)
		g.quad(a * r1 + Vector3.UP * y1, b * r1 + Vector3.UP * y1,
			b * r2 + Vector3.UP * y2, a * r2 + Vector3.UP * y2, tint)
