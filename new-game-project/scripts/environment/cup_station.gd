@tool
extends Area3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const ManualJuicer := preload("res://scripts/environment/manual_juicer.gd")
const STACK := Vector3(-0.60, 1.08, -0.42)
const RIM_SPACING := 0.053
const PAD := Vector3(1.08, 1.005, -0.42)
const CREAM := Color("#fff9dc")
const TEAL := Color("#168987")
const GOLD := Color("#ffbf14")
const CORAL := Color("#ef4d37")

# A finished serving travels separately from its shared display mesh.
class FilledCup:
	var mesh: Mesh
	var stocked := false

	func _init(model: Mesh) -> void:
		mesh = model


var empty_count := 0
var filled_count := 0
var cup_ready := false
var pouring := false

@onready var drink_target: Area3D = $DrinkTarget
@onready var jar_target: Area3D = $JarTarget
@onready var _target: CollisionShape3D = $StackTarget
@onready var _stack: MultiMeshInstance3D = $Stack
@onready var _drinks: MultiMeshInstance3D = $Drinks
@onready var _cup: MeshInstance3D = $ActiveCup
@onready var _stream: MeshInstance3D = $Stream


func setup(supply: int) -> void:
	empty_count = supply
	var g := Geometry.new()
	# Raise the last cup above the cutting board's interaction area.
	g.box(STACK - Vector3.UP * 0.06, Vector3(0.31, 0.08, 0.31), TEAL)
	g.box(STACK - Vector3.UP * 0.01, Vector3(0.33, 0.02, 0.33), CREAM)
	# Side shelf with a marked filling spot and two columns of finished drinks.
	g.box(Vector3(1.165, 0.935, -0.11), Vector3(0.57, 0.09, 1.18), Color("#b56634"))
	g.box(Vector3(1.165, 0.99, -0.11), Vector3(0.555, 0.03, 1.15), Color("#115655"))
	g.box(Vector3(1.165, 1.006, -0.216), Vector3(0.52, 0.005, 0.012), CREAM)
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 16)
		var p := PAD + Vector3.UP * 0.003
		g.quad(p + a * 0.15, p + b * 0.15, p + b * 0.12, p + a * 0.12, GOLD)
	for z in [-0.51, 0.33]:
		g.box(Vector3(1.32, 0.45, z), Vector3(0.09, 0.9, 0.09), Color("#12615d"))
	g.build(self, "CupShelf")

	_stack.multimesh = _batch(_cup_mesh(false), supply)
	_drinks.multimesh = _batch(_cup_mesh(true), supply)
	_drinks.multimesh.visible_instance_count = 0
	for i in supply:
		_stack.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, STACK + Vector3.UP * (RIM_SPACING * i)))
		_drinks.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _slot(i)))
	_update_stack()


func _update_stack() -> void:
	_stack.multimesh.visible_instance_count = empty_count
	_target.disabled = empty_count == 0
	# Keep the top of the target at the top rim as the stack gets shorter.
	var height := 0.24 + RIM_SPACING * (empty_count - 1)
	_target.shape.height = height
	_target.position = STACK + Vector3.UP * height * 0.5


func _slot(index: int) -> Vector3:
	return Vector3(1.035 + 0.26 * (index % 2), PAD.y, 0.35 - 0.221 * floori(index / 2.0))


func take_cup() -> void:
	if empty_count <= 0 or cup_ready or pouring:
		return
	empty_count -= 1
	cup_ready = true
	_update_stack()
	_cup.mesh = _stack.multimesh.mesh
	_cup.position = PAD
	_cup.show()


func fill(press: ManualJuicer, required: int) -> void:
	if not cup_ready or pouring or not press.dispense(required):
		return
	# Commit both sides together. The tween only presents the completed transfer.
	pouring = true
	cup_ready = false
	filled_count += 1
	var jar := press.jar
	var rest := jar.position
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(jar, "position", rest + Vector3(0.19, 0, 0), 0.13)
	tween.tween_property(jar, "position", Vector3(0.53, 0.47, 0), 0.26)
	tween.parallel().tween_property(jar, "rotation:z", deg_to_rad(-68), 0.22).set_delay(0.04)
	tween.tween_callback(_stream.show)
	tween.tween_method(press.show_level, float(press.jar_units + required), float(press.jar_units), 0.3)
	tween.tween_callback(_stream.hide)
	tween.tween_callback(func(): _cup.mesh = _drinks.multimesh.mesh)
	tween.tween_property(jar, "rotation:z", 0.0, 0.17)
	tween.parallel().tween_property(jar, "position", rest + Vector3(0.19, 0, 0), 0.24)
	tween.tween_property(jar, "position", rest, 0.13)
	tween.tween_property(_cup, "position", _slot(filled_count - 1), 0.2)
	tween.tween_callback(_finish_pour)


func _finish_pour() -> void:
	_cup.hide()
	pouring = false
	_refresh_drinks()


func take_drink() -> FilledCup:
	# The active pour is counted but cannot leave the station until it lands.
	if pouring or filled_count <= 0:
		return null
	filled_count -= 1
	_refresh_drinks()
	return FilledCup.new(_drinks.multimesh.mesh)


func _refresh_drinks() -> void:
	_drinks.multimesh.visible_instance_count = filled_count
	$DrinkTarget/Shape.disabled = filled_count == 0


func _batch(geometry: Mesh, count: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = geometry
	batch.instance_count = count
	return batch


func _cup_mesh(full: bool) -> ArrayMesh:
	var g := Geometry.new()
	# A hollow, tapered shell. A bright liquid surface sits below the rolled rim.
	for i in 12:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 12)
		var top := Vector3.UP * 0.24
		var lip := Vector3.UP * 0.223
		g.quad(a * 0.073, b * 0.073, b * 0.102 + lip, a * 0.102 + lip, GOLD if full else TEAL)
		g.quad(a * 0.11 + lip, b * 0.11 + lip, b * 0.11 + top, a * 0.11 + top, CREAM)
		g.quad(a * 0.11 + top, b * 0.11 + top, b * 0.092 + top, a * 0.092 + top, CREAM)
		var surface := Vector3.UP * (0.213 if full else 0.015)
		var radius := 0.091 if full else 0.066
		g.quad(a * 0.092 + top, b * 0.092 + top, b * radius + surface, a * radius + surface, CREAM)
		g.triangle(surface, a * radius + surface, b * radius + surface, Color("#ffdb27") if full else Color("#749496"))
	if full:
		g.box(Vector3(0.042, 0.277, 0), Vector3(0.017, 0.15, 0.017), CORAL, Vector3(0, 0, -0.21))
	return g.make_mesh()
