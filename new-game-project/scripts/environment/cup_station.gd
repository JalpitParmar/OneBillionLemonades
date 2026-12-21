@tool
extends Area3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const ManualJuicer := preload("res://scripts/environment/manual_juicer.gd")
const STACK := Vector3(-0.75, 1.08, -0.42)
const RIM_SPACING := 0.053
const PAD := Vector3(1.08, 1.005, -0.557)
const CREAM := Color("#fff9dc")
const TEAL := Color("#287672")
const GOLD := Color("#e5a428")
const CORAL := Color("#ef4d37")

# A finished serving travels separately from its shared display mesh.
class FilledCup:
	var mesh: Mesh
	var stocked := false

	func _init(model: Mesh) -> void:
		mesh = model


const MAX_STOCK := 18
const MAX_FINISHED := 8
const DEFAULT_READY := 2
@export_range(1, 8) var finished_capacity := DEFAULT_READY
var empty_count := 0
var filled_count := 0
var cup_ready := false
var pouring := false
var on_pad := false

@onready var drink_target: Area3D = $DrinkTarget
@onready var jar_target: Area3D = $JarTarget
@onready var _target: CollisionShape3D = $StackTarget
@onready var _stack: MultiMeshInstance3D = $Stack
@onready var _drinks: MultiMeshInstance3D = $Drinks
@onready var _cup: MeshInstance3D = $ActiveCup
@onready var _stream: MeshInstance3D = $Stream


signal ready_full


func setup(supply: int) -> void:
	_target.shape = _target.shape.duplicate()
	empty_count = supply
	var g := Geometry.new()
	# Keep the stack clear of the lemon tray.
	g.box(STACK - Vector3.UP * 0.06, Vector3(0.31, 0.08, 0.31), TEAL)
	g.box(STACK - Vector3.UP * 0.01, Vector3(0.33, 0.02, 0.33), CREAM)
	g.box(STACK + Vector3(0.30, -0.05, 0), Vector3(0.62, 0.1, 0.3), TEAL)
	# Side shelf with a marked filling spot and two columns of finished drinks.
	g.box(Vector3(1.165, 0.935, -0.11), Vector3(0.57, 0.09, 1.18), Color("#a47145"))
	g.box(Vector3(1.165, 0.99, -0.11), Vector3(0.555, 0.03, 1.15), Color("#115655"))
	g.box(Vector3(1.165, 1.006, -0.438), Vector3(0.52, 0.005, 0.012), CREAM)
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16)
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 16)
		var p := PAD + Vector3.UP * 0.003
		g.quad(p + a * 0.15, p + b * 0.15, p + b * 0.12, p + a * 0.12, GOLD)
	for z in [-0.51, 0.33]:
		g.box(Vector3(1.32, 0.45, z), Vector3(0.09, 0.9, 0.09), Color("#12615d"))
	g.build(self, "CupShelf")

	_stack.multimesh = _batch(_cup_mesh(false), MAX_STOCK)
	_drinks.multimesh = _batch(_cup_mesh(true), MAX_FINISHED)
	_drinks.multimesh.visible_instance_count = 0
	for i in MAX_STOCK:
		var spot := STACK + Vector3(0.235 * floorf(i / 6.0), RIM_SPACING * (i % 6), 0)
		_stack.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spot))
	for i in MAX_FINISHED:
		_drinks.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _slot(i)))
	_update_stack()


func is_full() -> bool:
	return filled_count >= finished_capacity


func restock(quantity: int) -> void:
	if quantity > 0 and empty_count + quantity <= MAX_STOCK:
		empty_count += quantity
		_update_stack()


func _update_stack() -> void:
	# A glass on the pad is reserved until a successful pour consumes it.
	var stacked := empty_count - int(cup_ready)
	_stack.multimesh.visible_instance_count = stacked
	_target.disabled = false
	$DrinkTarget/Shape.disabled = false
	# Keep the top of the target at the top rim as the stack gets shorter.
	var height := 0.24 + RIM_SPACING * maxf(0, mini(6, stacked) - 1)
	var columns := clampi(ceili(stacked / 6.0), 1, 3)
	_target.shape.size = Vector3(0.23 * columns, height, 0.23)
	_target.position = STACK + Vector3(0.1175 * (columns - 1), height * 0.5, 0)


func _slot(index: int) -> Vector3:
	return Vector3(1.035 + 0.26 * (index % 2), PAD.y, 0.35 - 0.226 * floori(index / 2.0))


func take_cup() -> void:
	if on_pad or empty_count <= 0 or cup_ready or pouring:
		return
	cup_ready = true
	_update_stack()
	_cup.mesh = _stack.multimesh.mesh
	_cup.position = PAD
	_cup.show()


func fill(press: ManualJuicer, required: int) -> void:
	if on_pad or empty_count <= 0 or not cup_ready or pouring or not press.dispense(required):
		return
	# Commit both sides together. The tween only presents the completed transfer.
	empty_count -= 1
	pouring = true
	cup_ready = false
	var jar := press.jar
	var home := jar.get_parent()
	var rest := jar.transform
	jar.reparent(self)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(jar, "transform", Transform3D(Basis(Vector3.BACK, deg_to_rad(-68)), PAD + Vector3(-0.33, 0.39, 0)), 0.32)
	tween.tween_callback(_stream.show)
	tween.tween_method(press.show_level, float(press.jar_units + required), float(press.jar_units), 0.35)
	tween.tween_callback(_stream.hide)
	tween.tween_callback(func():
		jar.reparent(home, false)
		jar.transform = rest
		pouring = false
		finish_pour()
	)


func finish_pour() -> void:
	# A completed serving has exactly one home, including during save restoration.
	on_pad = true
	if is_full():
		_cup.mesh = _drinks.multimesh.mesh
		_cup.position = PAD
		_cup.show()
		ready_full.emit()
	else:
		move_to_ready()


func move_to_ready() -> void:
	if not on_pad or pouring or is_full():
		return
	on_pad = false
	_cup.hide()
	filled_count += 1
	_refresh_drinks()


func rack(drink: FilledCup) -> bool:
	if not drink or drink.stocked or is_full():
		return false
	drink.stocked = true
	filled_count += 1
	_refresh_drinks()
	return true


func take_drink() -> FilledCup:
	if pouring or filled_count <= 0:
		return null
	filled_count -= 1
	if on_pad:
		move_to_ready()
	else:
		_refresh_drinks()
	return FilledCup.new(_drinks.multimesh.mesh)


func _refresh_drinks() -> void:
	_drinks.multimesh.visible_instance_count = filled_count
	$DrinkTarget/Shape.disabled = false


func _batch(geometry: Mesh, count: int) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = geometry
	batch.instance_count = count
	return batch


# All tables can reuse the same two immutable meshes. Counts stay per station.
static var _models: Dictionary[bool, ArrayMesh] = {}


func _cup_mesh(full: bool) -> ArrayMesh:
	if not _models.has(full):
		_models[full] = _build_cup(full)
	return _models[full]


func _build_cup(full: bool) -> ArrayMesh:
	var g := Geometry.new(null, 1.0, 0.32)
	# A hollow, tapered shell. A bright liquid surface sits below the rolled rim.
	for i in 20:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 20)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 20)
		var top := Vector3.UP * 0.24
		var lip := Vector3.UP * 0.223
		g.quad(a * 0.073, b * 0.073, b * 0.102 + lip, a * 0.102 + lip, GOLD if full else TEAL)
		for y in [0.028, 0.177, 0.192]:
			var r: float = 0.074 + y * 0.13
			var band: Vector3 = Vector3.UP * y
			g.quad(a * r + band, b * r + band, b * r + band + Vector3.UP * 0.005, a * r + band + Vector3.UP * 0.005, CREAM)
		g.quad(a * 0.11 + lip, b * 0.11 + lip, b * 0.11 + top, a * 0.11 + top, CREAM)
		g.quad(a * 0.11 + top, b * 0.11 + top, b * 0.092 + top, a * 0.092 + top, CREAM)
		var surface := Vector3.UP * (0.213 if full else 0.015)
		var radius := 0.091 if full else 0.066
		g.quad(a * 0.092 + top, b * 0.092 + top, b * radius + surface, a * radius + surface, CREAM)
		g.triangle(surface, a * radius + surface, b * radius + surface, Color("#ffdb27") if full else Color("#749496"))
	if full:
		g.box(Vector3(0.042, 0.277, 0), Vector3(0.017, 0.15, 0.017), CORAL, Vector3(0, 0, -0.21))
	return g.make_mesh()
