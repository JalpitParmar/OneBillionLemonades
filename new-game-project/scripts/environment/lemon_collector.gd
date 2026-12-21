extends StaticBody3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const Mountain := preload("res://scripts/environment/lemon_mountain.gd")
const Belt := preload("res://scripts/environment/conveyor.gd")
const SIZE := Vector3(1.18,1.66,1.2)
const REACH := 0.88
var pile: Mountain
var destination: Belt
var enabled := false
var stored := 0
var progress := 0.0
var rate: int
var capacity: int
var outlet := Marker3D.new()
var shuttle := Node3D.new()
var fruit := MeshInstance3D.new()
var displays: Array[Label3D] = []
var _status_delay := 0.0
var lamp := MeshInstance3D.new()
var _status := ""


static func in_range(pose: Transform3D, mountain: Mountain) -> bool:
	var radial := pose.origin - mountain.global_position
	return absf(radial.y) < 0.05 and absf(radial.length()-mountain.base_radius-REACH) < 0.02 and radial.normalized().dot(pose.basis.z) > 0.99


func setup(player, state: Dictionary) -> void:
	pile = player.lemon_mountain
	enabled = state.get("enabled",false)
	stored = state.get("stored",0)
	progress = state.get("progress",0.0)
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = SIZE
	collision.position.y = SIZE.y/2
	add_child(collision)
	outlet.name = "Output"
	outlet.position = Vector3(0,1,SIZE.z/2)
	add_child(outlet)
	var teal := Color("#126566")
	var steel := Color("#a8c2c5")
	var gold := Color("#ffb531")
	var dark := Color("#16343d")
	var g := Geometry.new(null,1,0.36,0.22)
	for side in [-1,1]:
		for end in [-1,1]:
			g.box(Vector3(side*0.44,0.12,end*0.42),Vector3(0.18,0.24,0.19),dark)
		g.box(Vector3(side*0.43,1.25,-0.36),Vector3(0.1,0.8,0.12),steel)
		g.box(Vector3(side*0.43,1.05,0.08),Vector3(0.11,0.25,1.02),gold)
		g.box(Vector3(side*0.22,1.62,-0.58),Vector3(0.075,0.09,1.73),steel)
	g.box(Vector3(0,0.53,0),Vector3(1.12,0.77,1.08),teal)
	g.box(Vector3(0,0.88,0),Vector3(1.17,0.08,1.15),steel)
	g.box(Vector3(0,0.95,0.04),Vector3(0.8,0.08,1.12),dark)
	g.box(Vector3(0,1.6,-0.36),Vector3(1,0.13,0.18),teal)
	g.box(Vector3(0,1.62,-1.45),Vector3(0.58,0.14,0.12),gold)
	for side in [-1,1]:
		g.box(Vector3(side*0.563,0.55,0),Vector3(0.04,0.57,1),dark)
		var display := Label3D.new()
		display.position = Vector3(side*0.588,0.55,0)
		display.rotation.y = side*PI/2
		display.font_size = 40
		display.pixel_size = 0.00255
		display.modulate = Color("#fff4b0")
		add_child(display)
		displays.append(display)
	for i in 5:
		g.box(Vector3(0,0.44+i*0.062,0.54),Vector3(0.55,0.03,0.02),dark)
	g.build(self,"Housing")
	var grip := Geometry.new()
	grip.box(Vector3.ZERO,Vector3(0.59,0.15,0.29),gold)
	grip.box(Vector3(0,-0.14,0),Vector3(0.13,0.2,0.13),steel)
	for side in [-1,1]:
		grip.box(Vector3(side*0.14,-0.28,0),Vector3(0.06,0.23,0.12),dark)
	grip.build(shuttle,"Grabber")
	add_child(shuttle)
	fruit.mesh = pile.fruit_mesh
	fruit.material_override = player.held_lemon.material_override
	fruit.scale = Vector3.ONE*Mountain.FRUIT_SCALE
	fruit.position.y = -0.33
	shuttle.add_child(fruit)
	lamp.mesh = BoxMesh.new()
	lamp.mesh.size = Vector3(0.29,0.08,0.19)
	lamp.material_override = StandardMaterial3D.new()
	lamp.position = Vector3(0,1.73,-0.36)
	add_child(lamp)
	var arrow := Label3D.new()
	arrow.text = "OUT ↓"
	arrow.rotation.x = -PI/2
	arrow.position = Vector3(0,1.005,0.38)
	arrow.pixel_size = 0.003
	add_child(arrow)


func refresh() -> void:
	var mode := "OFF"
	if enabled:
		mode = "COLLECTING"
		if stored >= capacity:
			mode = "STORAGE FULL"
		elif pile.remaining == 0:
			mode = "PILE EMPTY"
	var delivery := "NO BELT"
	if destination:
		delivery = "PAUSED" if not enabled else "BELT READY"
		if not destination.enabled or not destination.accepts(&"lemon"):
			delivery = "BELT BLOCKED"
	var text := "%s\n%d / %d lemons\n%s" % [mode,stored,capacity,delivery]
	if text != _status:
		_status = text
		for display in displays:
			display.text = text
		lamp.material_override.albedo_color = Color("#42df91") if enabled else Color("#ed6044")
	_animate()


func _animate() -> void:
	# The fruit is a pickup preview until the claw completes the cycle.
	shuttle.position = Vector3(0,1.61,-0.03-1.34*sin(PI*progress))
	fruit.visible = progress >= 0.5 and pile.remaining > 0


func _process(delta: float) -> void:
	if not visible or not collision_layer or not enabled:
		return
	var before := stored
	if stored and destination and destination.enabled and destination.receive(&"lemon"):
		stored -= 1
	if stored < capacity and pile.remaining > 0:
		progress += delta*rate/60.0
		if progress >= 1:
			stored += pile.take(1)
			progress = 0.0
		_animate()
	_status_delay -= delta
	if stored != before or _status_delay <= 0:
		_status_delay = 0.2
		refresh()


func snapshot() -> Dictionary:
	return {"stored":stored,"enabled":enabled,"progress":progress}
