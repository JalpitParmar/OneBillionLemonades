extends Node3D
## A single walker reused for each visit. Local waypoints follow the street side of the stall.

signal arrived
signal departed

enum Visit { IDLE, APPROACHING, AT_COUNTER, LEAVING }

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const STREET := Vector3(-3.76, 0.02, 4.5)
const COUNTER := Vector3(0, 0.02, 1.24)
const CORNER := Vector3(-3.44, 0.02, 1.85)
const EXIT := Vector3(-2.89, 0.02, -2.35)
const CREAM := Color("#fff6d8")
const NAVY := Color("#223554")
const SKIN := Color("#e59762")
const HAIR := Color("#522b29")
const SHIRTS := [Color("#f14d44"), Color("#0dbbb4"), Color("#9463da")]

var _state := Visit.IDLE
var _style := 0
var _stride := 0.0

@onready var _body: Node3D = $Body
@onready var _outfit: MeshInstance3D = $Body/Outfit
@onready var _left_leg: Node3D = $Body/LeftLeg
@onready var _right_leg: Node3D = $Body/RightLeg
@onready var _left_arm: Node3D = $Body/LeftArm
@onready var _right_arm: Node3D = $Body/RightArm
@onready var _drink: MeshInstance3D = $Body/RightArm/Drink


func _ready() -> void:
	_build_model()


func visit() -> void:
	if _state != Visit.IDLE:
		return
	_state = Visit.APPROACHING
	var cloth := _outfit.mesh.surface_get_material(0) as StandardMaterial3D
	cloth.albedo_color = SHIRTS[_style]
	_style = (_style + 1) % SHIRTS.size()
	position = STREET
	rotation.y = PI
	_stride = 0.0
	show()
	var path := create_tween()
	_walk(path, STREET, COUNTER)
	path.tween_property(self, "rotation:y", PI, 0.22)
	path.tween_interval(0.35)
	path.tween_callback(_arrive)


func _arrive() -> void:
	_state = Visit.AT_COUNTER
	arrived.emit()


func at_counter() -> bool:
	return _state == Visit.AT_COUNTER


func leave(drink: Mesh) -> void:
	if not at_counter():
		return
	_state = Visit.LEAVING
	_drink.mesh = drink
	_drink.visible = drink != null
	_pose(0.0)
	var path := create_tween()
	path.tween_interval(0.65)
	_walk(path, COUNTER, CORNER)
	_walk(path, CORNER, EXIT)
	path.tween_callback(_depart)


func _depart() -> void:
	hide()
	_drink.hide()
	_pose(0.0)
	_state = Visit.IDLE
	departed.emit()


func _walk(path: Tween, from: Vector3, to: Vector3) -> void:
	var direction := to - from
	var angle := wrapf(atan2(direction.x, direction.z), 0.0, TAU)
	path.tween_property(self, "rotation:y", angle, 0.16)
	path.tween_method(_step.bind(from, to), 0.0, 1.0, direction.length() / 1.9)
	path.tween_callback(_pose.bind(0.0))


func _step(progress: float, from: Vector3, to: Vector3) -> void:
	var next := from.lerp(to, progress)
	_stride += position.distance_to(next) * 5.8
	position = next
	_pose(sin(_stride))


func _pose(swing: float) -> void:
	_body.position.y = absf(swing) * 0.033
	_left_leg.rotation.x = swing * 0.45
	_right_leg.rotation.x = -swing * 0.45
	_left_arm.rotation.x = -swing * 0.37
	_right_arm.rotation.x = deg_to_rad(-72.0) if _drink.visible else swing * 0.37


func _build_model() -> void:
	# Positive Z faces forward. Bake fixed details together and pivot only the limbs.
	var g := Geometry.new()
	g.blob(Vector3(0, 0.7, 0), Vector3(0.239, 0.126, 0.163), NAVY, 10)
	g.blob(Vector3(0, 1.25, 0), Vector3(0.118, 0.142, 0.12), SKIN)
	g.blob(Vector3(0, 1.492, 0), Vector3(0.268, 0.293, 0.25), SKIN, 12, 8)
	g.blob(Vector3(0, 1.543, -0.082), Vector3(0.291, 0.294, 0.219), HAIR, 10, 6)
	for side: float in [-1.0, 1.0]:
		g.blob(Vector3(side * 0.256, 1.465, 0), Vector3(0.053, 0.072, 0.047), SKIN)
		g.blob(Vector3(side * 0.092, 1.496, 0.228), Vector3(0.025, 0.041, 0.016), NAVY)
		g.blob(Vector3(side * 0.145, 1.432, 0.197), Vector3(0.041, 0.019, 0.016), Color("#ee7359"))
		g.box(Vector3(side * 0.029, 1.394, 0.229), Vector3(0.062, 0.014, 0.014), HAIR, Vector3(0, 0, side * 0.31))
		g.blob(Vector3(side * 0.195, 1.62, 0.108), Vector3(0.075, 0.081, 0.081), HAIR)
	g.blob(Vector3(0, 1.657, 0.204), Vector3(0.3, 0.026, 0.185), CREAM, 10)
	g.blob(Vector3(0, 1.689, 0.24), Vector3(0.063, 0.061, 0.029), Color("#ffe24b"))
	g.blob(Vector3(0, 1.234, 0), Vector3(0.173, 0.036, 0.158), CREAM)
	g.box(Vector3(0.106, 1.064, 0.171), Vector3(0.1, 0.088, 0.022), CREAM)
	g.build(_body, "HeadAndDetails")

	var outfit := Geometry.new()
	outfit.blob(Vector3(0, 0.973, 0), Vector3(0.283, 0.315, 0.206), Color.WHITE, 12, 6)
	outfit.box(Vector3(0, 0.873, 0), Vector3(0.459, 0.274, 0.293), Color.WHITE)
	outfit.blob(Vector3(0, 1.648, -0.005), Vector3(0.306, 0.208, 0.292), Color.WHITE, 12, 6)
	_outfit.mesh = outfit.make_mesh()

	for leg: Node3D in [_left_leg, _right_leg]:
		var pants := Geometry.new()
		pants.box(Vector3(0, -0.286, 0), Vector3(0.176, 0.57, 0.203), Color("#365682"))
		pants.box(Vector3(0, -0.585, 0.047), Vector3(0.195, 0.133, 0.321), NAVY)
		pants.box(Vector3(0, -0.648, 0.047), Vector3(0.201, 0.055, 0.326), CREAM)
		pants.build(leg, "JeansAndShoes")
	for arm: Node3D in [_left_arm, _right_arm]:
		var sleeve := Geometry.new()
		sleeve.blob(Vector3(0, -0.054, 0), Vector3(0.101, 0.132, 0.111), CREAM)
		sleeve.box(Vector3(0, -0.257, 0), Vector3(0.117, 0.263, 0.125), SKIN)
		sleeve.blob(Vector3(0, -0.399, 0.014), Vector3(0.079, 0.093, 0.086), SKIN)
		sleeve.build(arm, "SleeveAndHand")
