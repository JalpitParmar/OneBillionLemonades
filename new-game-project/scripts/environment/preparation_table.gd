@tool
extends StaticBody3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const ManualJuicer := preload("res://scripts/environment/manual_juicer.gd")
const CupStation := preload("res://scripts/environment/cup_station.gd")
const TEAL := Color("#12615d")
const WOOD := Color("#b56634")
const CREAM := Color("#fff5ce")

@export_group("Prototype balance - pending approval")
@export_range(1, 100, 1, "or_greater") var units_per_half := 1
@export_range(1, 100, 1, "or_greater") var units_per_cup := 2
# Six independent display spots on the side shelf.
@export_range(1, 6) var starting_cups := 6

var whole_count := 0
# Includes a loaded half until the player actually squeezes it.
var half_count := 0
var squeezed_count := 0
var _slots: Array[CollisionShape3D] = []

@onready var cups: CupStation = $CupStation
@onready var juicer: ManualJuicer = $ManualJuicer
@onready var half_targets: Area3D = $HalfTargets

@onready var cut_target: Area3D = $CutTarget
@onready var _whole: MultiMeshInstance3D = $Whole
@onready var _halves: MultiMeshInstance3D = $Halves


func _ready() -> void:
	_build_table()
	cups.setup(starting_cups)
	if Engine.is_editor_hint():
		return
	_halves.multimesh = _display(_half_mesh(), 6)
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.245, 0.19, 0.252)
	for z in [0.30, 0.027]:
		for x in [0.16, 0.66, 0.41]:
			var slot := CollisionShape3D.new()
			slot.position = Vector3(x, 1.10, z)
			slot.shape = shape
			slot.disabled = true
			half_targets.add_child(slot)
			_slots.append(slot)


func action_for(hit: Object, carrying: bool) -> String:
	if hit == cups:
		return "TAKE CUP" if cups.empty_count > 0 and not cups.cup_ready and not cups.pouring else ""
	if hit == cups.jar_target:
		return "FILL" if cups.cup_ready and juicer.jar_units >= units_per_cup else ""
	if hit == juicer:
		return "SQUEEZE" if juicer.loaded and not cups.pouring else ""
	if hit == half_targets:
		return "LOAD" if half_count > 0 and not juicer.loaded else ""
	if hit == cut_target and whole_count > 0:
		return "CUT"
	if carrying and (hit == self or hit == cut_target):
		return "PLACE"
	return ""


func place_lemon(fruit_mesh: Mesh) -> void:
	if not _whole.multimesh:
		# Reuse the pile's mesh. Only the visible samples need transforms.
		_whole.multimesh = _display(fruit_mesh, 3, true)
		var positions := [Vector3(-0.41, 1.17, 0.285), Vector3(-0.59, 1.14, 0.015), Vector3(-0.23, 1.14, 0.015)]
		for i in positions.size():
			var size := 0.6 if i == 0 else 0.46
			var pose := Basis.from_euler(Vector3(0, 0.24 if i == 0 else -0.2, PI / 2))
			_whole.multimesh.set_instance_transform(i, Transform3D(pose.scaled(Vector3.ONE * size), positions[i]))
			_whole.multimesh.set_instance_color(i, Color("#ffdb10"))
	whole_count += 1
	_refresh_fruit()


func cut_lemon() -> void:
	if whole_count == 0:
		return
	whole_count -= 1
	half_count += 2
	_refresh_fruit()


func load_half(shape_index: int) -> void:
	if juicer.loaded or half_count == 0:
		return
	var owner_id := half_targets.shape_find_owner(shape_index)
	var slot := half_targets.shape_owner_get_owner(owner_id) as CollisionShape3D
	if not slot or slot.disabled:
		return
	# Empty the selected spot first. Extra stock can refill it from the queue.
	_slots.erase(slot)
	_slots.append(slot)
	juicer.load_half(_halves.multimesh.mesh)
	_refresh_fruit()


func squeeze() -> void:
	if half_count == 0 or cups.pouring or not juicer.squeeze(units_per_half):
		return
	half_count -= 1
	squeezed_count += 1
	_refresh_fruit()


func _refresh_fruit() -> void:
	# Keep the true counts independent of the number of models that fit on the board.
	_whole.multimesh.visible_instance_count = mini(whole_count, _whole.multimesh.instance_count)
	var visible_halves := mini(half_count - int(juicer.loaded), _slots.size())
	for i in _slots.size():
		_slots[i].disabled = i >= visible_halves
		if i < visible_halves:
			var center := _slots[i].position + Vector3.UP * 0.077
			_halves.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, center))
	_halves.multimesh.visible_instance_count = visible_halves


func _display(geometry: Mesh, slots: int, colors := false) -> MultiMesh:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = colors
	batch.mesh = geometry
	batch.instance_count = slots
	batch.visible_instance_count = 0
	return batch


func _build_table() -> void:
	var g := Geometry.new()
	for x in [-0.74, 0.74]:
		for z in [-0.345, 0.345]:
			g.box(Vector3(x, 0.46, z), Vector3(0.13, 0.92, 0.13), TEAL)
			g.box(Vector3(x, 0.09, z), Vector3(0.15, 0.18, 0.15), WOOD)
		g.box(Vector3(x, 0.27, 0), Vector3(0.1, 0.11, 0.7), TEAL)
	g.box(Vector3(0, 0.27, 0), Vector3(1.48, 0.1, 0.12), WOOD)
	g.box(Vector3(0, 0.815, 0), Vector3(1.63, 0.185, 0.89), TEAL)
	g.box(Vector3(0, 0.935, -0.11), Vector3(1.76, 0.09, 1.18), WOOD)
	for i in 5:
		var plank := Color("#ffd485") if i % 2 else Color("#f4be70")
		g.box(Vector3(-0.41, 1, 0.16 + (i - 2) * 0.11), Vector3(0.77, 0.05, 0.109), plank)
	# Contrasting tray makes the pale cut faces easy to read on a phone.
	g.box(Vector3(0.41, 0.99, 0.16), Vector3(0.8, 0.034, 0.59), CREAM)
	g.box(Vector3(0.41, 1.008, 0.16), Vector3(0.765, 0.01, 0.545), Color("#258a87"))
	g.build(self, "Woodwork")


func _half_mesh() -> ArrayMesh:
	# Profile from the pointed peel up to the cut face. The face lies in the XZ plane.
	var g := Geometry.new()
	var peel := Color("#ffd213")
	var flesh := Color("#ffb91a")
	var tip := Vector3(0, -0.164, 0)
	for i in 12:
		var a := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 12)
		var b := Vector3.RIGHT.rotated(Vector3.UP, (i + 1) * TAU / 12)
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
