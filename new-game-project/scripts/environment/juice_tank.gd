extends StaticBody3D
## A tank displays a share of the host's juice. It never stores a second balance.
const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
var capacity := 8
const SIZE := Vector3(0.82,1.58,0.82)
var gauge: MeshInstance3D
var label := Label3D.new()


func _ready() -> void:
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = SIZE
	collision.position.y = SIZE.y/2
	add_child(collision)
	var frame := Geometry.new(null,1,0.37,0.28)
	var steel := Color("#b8ced0")
	var dark := Color("#17343c")
	var teal := Color("#126566")
	var brass := Color("#ffb531")
	for side in [-1,1]:
		for end in [-1,1]:
			frame.box(Vector3(side*0.31,0.1,end*0.31),Vector3(0.12,0.2,0.12),dark)
		frame.box(Vector3(side*0.32,0.94,0.28),Vector3(0.055,1.0,0.07),steel)
	frame.box(Vector3(0,0.29,0),Vector3(0.79,0.3,0.79),teal)
	frame.box(Vector3(0,0.29,0.398),Vector3(0.69,0.2,0.02),dark)
	frame.box(Vector3(0,0.95,-0.3),Vector3(0.64,1,0.065),dark)
	for i in 9:
		frame.box(Vector3(0.265,0.5+i*0.1125,0.35),Vector3(0.11 if i%4==0 else 0.06,0.017,0.02),steel)
	# The brass coupling meets the machine socket on local -X.
	frame.box(Vector3(-0.46,0.35,0),Vector3(0.2,0.105,0.105),steel)
	frame.box(Vector3(-0.43,0.35,0),Vector3(0.07,0.18,0.18),brass)
	frame.build(self,"Stand")
	_drum(0.46,0.09,0.395,steel)
	_drum(1.445,0.09,0.395,steel)
	_drum(1.525,0.08,0.18,teal)
	gauge = _drum(0.95,0.9,0.333,Color("#ffcf26"))
	var shell := _drum(0.95,0.91,0.345,Color(0.55,0.87,0.94,0.21))
	shell.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.position = Vector3(0,0.29,0.414)
	label.font_size = 40
	label.pixel_size = 0.0024
	label.modulate = Color("#fff6ac")
	add_child(label)
	show_level(0,1)


func _drum(y: float, height: float, radius: float, color: Color) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 1
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	model.mesh = mesh
	model.position.y = y
	model.material_override = StandardMaterial3D.new()
	model.material_override.albedo_color = color
	add_child(model)
	return model


func show_level(amount: int, per_cup: int) -> void:
	var ratio := float(amount)/(per_cup*capacity)
	gauge.visible = amount > 0
	gauge.scale.y = maxf(0.001,ratio)
	gauge.position.y = 0.5+0.45*ratio
	label.text = "%s / %d cups" % [float(amount)/per_cup,capacity]
