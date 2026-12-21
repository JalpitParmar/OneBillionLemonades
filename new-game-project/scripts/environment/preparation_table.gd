@tool
extends StaticBody3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const ManualJuicer := preload("res://scripts/environment/manual_juicer.gd")
const CupStation := preload("res://scripts/environment/cup_station.gd")
const TEAL := Color("#12615d")
const WOOD := Color("#b47d4f")
const CREAM := Color("#fff5ce")

@export_group("Prototype balance - pending approval")
@export_range(1, 100, 1, "or_greater") var units_per_half := 1
@export_range(1, 100, 1, "or_greater") var units_per_cup := 2
# Six independent display spots on the side shelf.
@export_range(1, 6) var starting_cups := 6

const LemonMountain := preload("res://scripts/environment/lemon_mountain.gd")
const DEFAULT_TRAY := 4
var _press_tray := 1
const MAX_STORAGE := 8
@export_range(1, 8) var holding_capacity := DEFAULT_TRAY
var half_capacity := 2
var jar_glasses := 5:
	set(value):
		jar_glasses = value
		if is_node_ready():
			_update_jar_capacity()

var stored_count := 0
@onready var holding_target: Area3D = $Holding
@onready var _stored: MultiMeshInstance3D = $Stored

var unit := &"hand"
var squeezed_count := 0
var cut_target: Area3D
var whole_count := 0
var half_count := 0
var _whole: MeshInstance3D
var _halves: MultiMeshInstance3D
# Unfinished fruit from Phase 14 retains its exact yield, including odd halves.
var pending_units := 0
@onready var cups: CupStation = $CupStation
@onready var juicer: ManualJuicer = $ManualJuicer


func _update_jar_capacity() -> void:
	juicer.capacity_units = jar_glasses * units_per_cup
	juicer.show_level(juicer.jar_units)


func _ready() -> void:
	_update_jar_capacity()
	if unit == &"hand":
		_build_table()
		_build_cutting_board()
		cups.setup(starting_cups)
	else:
		holding_capacity = _press_tray
		_build_worktop()
		# Delivered tables start empty. Only the original table has starting stock.
		cups.setup(0)
	for target in [self, holding_target, juicer, cups, cups.drink_target, cups.jar_target]:
		target.set_meta("station", unit)


func set_press_tray(capacity: int) -> void:
	_press_tray = capacity
	holding_capacity = maxi(_press_tray, stored_count)
	var batch := _stored.multimesh
	if batch and batch.instance_count < holding_capacity:
		_build_tray_display(batch.mesh)
		_stored.multimesh.visible_instance_count = stored_count


func store_lemons(mesh: Mesh, amount: int) -> int:
	var accepted := clampi(amount, 0, holding_capacity - stored_count)
	if accepted == 0:
		return 0
	if not _stored.multimesh:
		_build_tray_display(mesh)
	stored_count += accepted
	_stored.multimesh.visible_instance_count = stored_count
	return accepted


func _build_tray_display(mesh: Mesh) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = MAX_STORAGE if unit == &"hand" else holding_capacity
	var axes := Basis(Vector3.FORWARD, PI / 2).scaled(Vector3.ONE * LemonMountain.FRUIT_SCALE)
	for i in batch.instance_count:
		var spot := holding_target.position + Vector3.UP * 0.043
		if unit != &"hand" and batch.instance_count > 1:
			spot += Vector3(0.32 * ((i % 2) - 0.5), 0.212 * floorf(i / 4.0), 0.12 if i % 4 < 2 else -0.12)
		if unit == &"hand":
			spot = Vector3(-1.465 + 0.35 * (i % 2), 1.101, 0.265 - 0.25 * floorf(i / 2.0))
		batch.set_instance_transform(i, Transform3D(axes, spot))
		batch.set_instance_color(i, Color("#ffda32"))
	_stored.multimesh = batch


func _build_cutting_board() -> void:
	cut_target = Area3D.new()
	cut_target.name = "CutTarget"
	cut_target.position = Vector3(-0.41, 1.10, 0.16)
	cut_target.collision_mask = 0
	cut_target.monitoring = false
	cut_target.monitorable = false
	cut_target.set_meta("station", unit)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.78, 0.24, 0.565)
	cut_target.add_child(shape)
	add_child(cut_target)
	_whole = MeshInstance3D.new()
	_whole.position = Vector3(-0.41, 1.131, 0.16)
	_whole.rotation.z = PI / 2
	_whole.scale = Vector3.ONE * LemonMountain.FRUIT_SCALE
	_whole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_whole)
	_halves = MultiMeshInstance3D.new()
	_halves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = _half_mesh()
	batch.instance_count = MAX_STORAGE
	batch.visible_instance_count = 0
	for i in MAX_STORAGE:
		var spot := Vector3(0.125 + 0.19 * (i % 4), 1.177, 0.30 if i < 4 else 0.027)
		batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, spot))
	_halves.multimesh = batch
	add_child(_halves)


func place_on_board(mesh: Mesh) -> bool:
	if not cut_target or whole_count or not mesh:
		return false
	whole_count = 1
	_whole.mesh = mesh
	return true


func move_to_board() -> void:
	if stored_count and place_on_board(_stored.multimesh.mesh):
		stored_count -= 1
		_stored.multimesh.visible_instance_count = stored_count


func cut_lemon() -> void:
	if not cut_target or not whole_count or half_count + 2 > half_capacity:
		return
	whole_count = 0
	_whole.mesh = null
	half_count += 2
	_halves.multimesh.visible_instance_count = half_count


func next_yield() -> int:
	if pending_units:
		return mini(pending_units, mini(units_per_half * 2, juicer.capacity_units - juicer.jar_units))
	if cut_target:
		return units_per_half if half_count else 0
	return units_per_half * 2 if stored_count else 0


func squeeze() -> void:
	var amount := next_yield()
	if amount <= 0 or cups.pouring or juicer.busy() or juicer.detached or not juicer.can_squeeze(amount):
		return
	if pending_units:
		pending_units -= amount
	elif cut_target:
		half_count -= 1
		_halves.multimesh.visible_instance_count = half_count
		juicer.show_lemon(_halves.multimesh.mesh, 1.0)
	else:
		var batch := _stored.multimesh
		juicer.show_lemon(batch.mesh, LemonMountain.FRUIT_SCALE)
		stored_count -= 1
		holding_capacity = maxi(_press_tray, stored_count)
		batch.visible_instance_count = stored_count
		if stored_count == 0 and batch.instance_count > _press_tray:
			_stored.multimesh = null # Retire the legacy layout after its last lemon.
	juicer.squeeze(amount)
	squeezed_count += 1


func _build_worktop() -> void:
	$LEMONS.hide()
	holding_target.get_node("Shape").shape = BoxShape3D.new()
	holding_target.get_node("Shape").shape.size = Vector3(0.78, 0.24, 0.565)
	# Retain the Level 2 steel stand. The side shelves hold its own supplies.
	var frame := Geometry.new(null,1,0.48,0.32)
	frame.box(Vector3(0,0.87,0),Vector3(1.12,0.08,0.65),Color("#20605d"))
	for x in [-0.47,0.47]:
		for z in [-0.26,0.26]:
			frame.box(Vector3(x,0.42,z),Vector3(0.065,0.84,0.065),Color("#879ca2"))
		frame.box(Vector3(-0.86,0.87,-0.11),Vector3(0.72,0.08,1.18),TEAL)
	frame.box(Vector3(-0.86,0.92,0.12),Vector3(0.70,0.02,0.55),CREAM)
	# Recessed enamel insert and folded steel rim, batched with the existing worktop.
	var steel := Color("#a5babe")
	frame.box(Vector3(-0.86,0.933,0.12),Vector3(0.64,0.008,0.49),Color("#255759"))
	for side in [-1, 1]:
		frame.box(Vector3(-0.86 + side * 0.34,0.952,0.12),Vector3(0.028,0.07,0.55),steel)
		frame.box(Vector3(-0.86,0.952,0.12 + side * 0.26),Vector3(0.66,0.07,0.028),steel)
	# The Ready shelf is offset with the cup station. Keep the pouring pad clear.
	var shelf := Vector3(-0.25,-0.07,0)
	for side in [-1, 1]:
		var x: float = 1.165 + side * 0.262
		for z in [-0.39,0.44]:
			frame.box(shelf + Vector3(x,1.055,z),Vector3(0.025,0.11,0.025),steel)
		frame.box(shelf + Vector3(x,1.11,0.025),Vector3(0.025,0.024,0.855),steel)
	for z in [-0.39,0.44]:
		frame.box(shelf + Vector3(1.165,1.11,z),Vector3(0.52,0.024,0.025),steel)
	frame.box(shelf + Vector3(1.165,1.024,0.025),Vector3(0.018,0.04,0.84),steel)
	frame.build(self,"Worktop")
	juicer.position = Vector3(-0.165,0.91,0)
	cups.position = shelf
	holding_target.position = Vector3(-0.86,1.0,0.12)
	$Collision.shape = BoxShape3D.new()
	$Collision.shape.size = Vector3(2.44,0.91,1.18)
	$Collision.position = Vector3(0,0.455,-0.11)
	$Sign.position = Vector3(0,0.87,0.328)
	$Sign.pixel_size = 0.0012
	$READY.position += cups.position


func _build_table() -> void:
	var g := Geometry.new(Geometry.OAK, 1.05, 0.52)
	for x in [-0.74, 0.74]:
		for z in [-0.345, 0.345]:
			g.box(Vector3(x, 0.46, z), Vector3(0.13, 0.92, 0.13), TEAL)
			g.box(Vector3(x, 0.09, z), Vector3(0.15, 0.18, 0.15), WOOD)
		g.box(Vector3(x, 0.27, 0), Vector3(0.1, 0.11, 0.7), TEAL)
	g.box(Vector3(0, 0.27, 0), Vector3(1.48, 0.1, 0.12), WOOD)
	g.box(Vector3(0, 0.815, 0), Vector3(1.63, 0.185, 0.89), TEAL)
	g.box(Vector3(0, 0.935, -0.11), Vector3(1.76, 0.09, 1.18), WOOD)
	for i in 5:
		var plank := Color("#ecc99c") if i % 2 else Color("#dbad76")
		g.box(Vector3(-0.41, 1, 0.16 + (i - 2) * 0.11), Vector3(0.77, 0.05, 0.109), plank)
	# Original wooden board and enamel tray.
	for x in [-0.74, 0.74]:
		for y in [0.77, 0.86]:
			g.blob(Vector3(x, y, 0.446), Vector3(0.018, 0.018, 0.008), Color("#bec1b9"))
	# Two columns of four, with a lip separating the holding tray from the board.
	g.box(Vector3(-1.29, 0.935, -0.11), Vector3(0.82, 0.09, 1.18), WOOD)
	g.box(Vector3(-1.29, 0.985, -0.11), Vector3(0.8, 0.02, 1.12), Color("#294453"))
	for x in [-1.67, -0.91]:
		g.box(Vector3(x, 1.015, -0.11), Vector3(0.035, 0.065, 1.16), CREAM)
	for z in [-0.65, 0.43]:
		g.box(Vector3(-1.29, 1.015, z), Vector3(0.8, 0.065, 0.04), CREAM)
		g.box(Vector3(-1.6, 0.46, z), Vector3(0.1, 0.92, 0.1), TEAL)
	g.build(self, "Woodwork")
	g = Geometry.new(null, 1.0, 0.33)
	g.box(Vector3(0.41, 0.99, 0.16), Vector3(0.8, 0.034, 0.59), CREAM)
	g.box(Vector3(0.41, 1.008, 0.16), Vector3(0.765, 0.01, 0.545), Color("#258a87"))
	g.build(self, "EnamelTray")


func inventory() -> Dictionary:
	return {"stored": stored_count, "squeezed": squeezed_count, "empty": cups.empty_count,
		"filled": cups.filled_count, "ready": cups.cup_ready, "pad": cups.on_pad or cups.pouring}


func restore_inventory(data: Dictionary, fruit: Mesh) -> void:
	squeezed_count = data.squeezed
	# Older hand tables could hold four. Let that stock drain without refilling it.
	if unit != &"hand":
		holding_capacity = maxi(_press_tray, data.stored)
	else:
		if data.whole:
			place_on_board(fruit)
		half_count = data.halves
		_halves.multimesh.visible_instance_count = half_count
	store_lemons(fruit, data.stored)
	cups.empty_count = data.empty
	cups._update_stack()
	cups.filled_count = data.filled
	cups._refresh_drinks()
	if data.ready:
		cups.take_cup()
	if data.pad:
		cups.finish_pour()


func _half_mesh() -> ArrayMesh:
	# Profile from the pointed peel up to the cut face. The face lies in the XZ plane.
	var g := Geometry.new()
	var peel := Color("#ffd213")
	var flesh := Color("#ffce47")
	var tip := Vector3(0, -0.164, 0)
	for i in 12:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12) * 0.74
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 12) * 0.74
		var low_a := a * 0.089 + Vector3.DOWN * 0.102
		var low_b := b * 0.089 + Vector3.DOWN * 0.102
		g.triangle(tip, low_b, low_a, peel)
		g.quad(low_a, low_b, b * 0.125, a * 0.125, peel)
		g.quad(a * 0.125, b * 0.125, b * 0.116, a * 0.116, peel)
		g.triangle(Vector3.ZERO, a * 0.116, b * 0.116, CREAM)
		var segment_a := a.lerp(b, 0.06) * 0.104
		var segment_b := a.lerp(b, 0.94) * 0.104
		var center := (a + b) * 0.009
		var lift := Vector3.UP * 0.001
		g.triangle(center + lift, segment_a + lift, segment_b + lift, flesh)
	return g.make_mesh()
