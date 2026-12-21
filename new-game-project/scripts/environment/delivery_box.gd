extends StaticBody3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const Entry := preload("res://scripts/player/unlock_entry.gd")
const SIZE := Vector3(0.58, 0.46, 0.44)
const PAPER := Color("#ce9963")
const TAPE := Color("#ffe2a4")
const INK := Color("#243f46")

var unit: StringName
var item: Entry
var _title: String
var quantity := 0
var opened := false
var _lid := Node3D.new()
var _flaps := Node3D.new()
var _print := Node3D.new()
var _labels: Array[Label3D] = []


func setup(entry: Entry, unit_id: StringName, title: String) -> void:
	unit = unit_id
	_title = title
	item = entry
	quantity = item.quantity
	collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = SIZE
	collider.position.y = SIZE.y / 2
	add_child(collider)
	var carton := Geometry.new(Geometry.STONE, 0.48)
	carton.box(Vector3(0, 0.01, 0), Vector3(0.58, 0.02, 0.44), PAPER.darkened(0.5))
	for side: float in [-1, 1]:
		carton.box(Vector3(0, 0.23, 0.213 * side), Vector3(0.58, 0.46, 0.014), PAPER)
		carton.box(Vector3(0.283 * side, 0.23, 0), Vector3(0.014, 0.46, 0.43), PAPER)
		carton.box(Vector3(0.291 * side, 0.23, 0), Vector3(0.004, 0.46, 0.075), TAPE)
	carton.build(self, "Kraft")
	add_child(_lid)
	var top := Geometry.new(Geometry.STONE, 0.48)
	top.box(Vector3(0, 0.46, 0), Vector3(0.58, 0.012, 0.44), PAPER)
	top.box(Vector3(0, 0.468, 0), Vector3(0.58, 0.004, 0.075), TAPE)
	top.build(_lid, "Seal")
	add_child(_flaps)
	var folded := Geometry.new(Geometry.STONE, 0.48)
	for side: float in [-1, 1]:
		folded.box(Vector3(0,0.49,side * 0.309),Vector3(0.57,0.01,0.201),PAPER,Vector3(-side * 0.32,0,0))
	folded.build(_flaps, "OpenFlaps")
	add_child(_print)
	for side: float in [-1, 1]:
		var face := Node3D.new()
		_print.add_child(face)
		face.rotation.y = 0 if side > 0 else PI
		face.position = Vector3(0, 0.24, 0.224 * side)
		var stamp := Geometry.new()
		stamp.box(Vector3.ZERO, Vector3(0.5, 0.33, 0.004), Color("#fff9de"))
		if item.supply:
			for i in 3:
				var x := (i - 1) * 0.115
				stamp.quad(Vector3(x-0.029,0,0.005),Vector3(x+0.029,0,0.005),
					Vector3(x+0.044,0.109,0.005),Vector3(x-0.044,0.109,0.005),INK)
				stamp.box(Vector3(x, 0.105, 0.007), Vector3(0.097, 0.012, 0.004), Color.TEAL)
		elif item.id == &"shopping_cart":
			stamp.box(Vector3(0,0.067,0.005), Vector3(0.23,0.08,0.006), INK)
			stamp.box(Vector3(-0.13,0.12,0.005), Vector3(0.077,0.016,0.006), INK)
			for x in [-0.08,0.08]:
				stamp.blob(Vector3(x,0,0.005),Vector3(0.024,0.024,0.005),INK)
		elif item.id == &"lemon_bucket":
			stamp.box(Vector3(0,0.035,0.005),Vector3(0.15,0.091,0.005),Color.TEAL)
			stamp.box(Vector3(0,0.084,0.005),Vector3(0.17,0.012,0.005),INK)
			for x in [-0.04,0,0.04]:
				stamp.blob(Vector3(x,0.113,0.005),Vector3(0.025,0.025,0.005),Color.GOLD)
		else:
			stamp.box(Vector3(0,0,0.005),Vector3(0.23,0.025,0.006),INK)
			stamp.box(Vector3(-0.08,0.06,0.005),Vector3(0.018,0.13,0.006),INK)
			stamp.box(Vector3(0.01,0.124,0.005),Vector3(0.2,0.018,0.006),INK)
			stamp.box(Vector3(0.025,0.047,0.005),Vector3(0.09,0.072,0.006),Color.CORAL)
		stamp.build(face,"Product")
		var label := Label3D.new()
		label.position = Vector3(0,-0.081,0.01)
		label.pixel_size = 0.0014
		label.font_size = 31
		label.modulate = INK
		label.outline_size = 0
		face.add_child(label)
		_labels.append(label)
	refresh()


func refresh() -> void:
	_lid.visible = not opened
	_flaps.visible = opened
	_print.visible = quantity > 0
	for label in _labels:
		label.text = _title if not item.supply else "%s  x%d" % [_title, quantity]
		if not quantity:
			label.text = ""
