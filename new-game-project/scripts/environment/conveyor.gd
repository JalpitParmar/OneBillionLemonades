extends StaticBody3D
## Front-to-back queue. One cargo type per segment until it clears.
const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const Fruit := preload("res://scripts/environment/lemon_mountain.gd")
const Automatic := preload("res://scripts/environment/automatic_juicer.gd")
const Table := preload("res://scripts/environment/preparation_table.gd")

@export_range(1.0, 3.0) var length := 2.0
@export_range(0.05, 3.0) var speed := 0.6 # Prototype metres per second
@export var compatible: Array[StringName] = [&"lemon",&"glass"]
const RADIUS := 0.8
var turn := 0
var kind := &"lemon"
var glass_mesh: Mesh
var fruit_mesh: Mesh
var rind: Material
var _phase := 0.0
var glass_port := false
var _label_time := 0.0
var enabled := true:
	set(value):
		enabled = value
		if drive.material_override:
			_update_drive()
var capacity := 1
var positions: Array[float] = []
var models: Array[MeshInstance3D] = []
var loaded: bool:
	get: return not positions.is_empty()
var progress: float:
	get: return positions.front() if loaded else 0.0
var destination: StaticBody3D
var cargo := MeshInstance3D.new()
var surface := MultiMeshInstance3D.new()
var arrows := Label3D.new()
var spacing := 0.0
var inlet := Marker3D.new()
var outlet := Marker3D.new()
var drive := MeshInstance3D.new()


func setup(fruit: Mesh, material: Material, glass: Mesh) -> void:
	fruit_mesh = fruit
	rind = material
	glass_mesh = glass
	if turn:
		length = RADIUS*PI/2
	inlet.name = "Input"
	outlet.name = "Output"
	add_child(inlet)
	add_child(outlet)
	inlet.position = point(0)
	outlet.position = point(1)
	outlet.rotation.y = turn*PI/2
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = footprint()
	shape.position.y = 0.5
	add_child(shape)
	if turn:
		_corner()
	else:
		_straight()
	_finish(fruit,material)


func footprint() -> Vector3:
	return Vector3(2*RADIUS,1,2*RADIUS) if turn else Vector3(0.76,1,length)


func point(t: float) -> Vector3:
	if not turn:
		return Vector3(0,1,(t-0.5)*length)
	var angle := PI/2*t
	return Vector3(turn*RADIUS*(1-cos(angle)),1,RADIUS*(sin(angle)-1))


func _corner() -> void:
	var frame := Geometry.new(null,1,0.48,0.35)
	for i in 12:
		var t := (i+0.5)/12.0
		var yaw := turn*t*PI/2
		var center := point(t)
		var angles := Vector3(0,yaw,0)
		frame.box(center-Vector3.UP*0.11,Vector3(0.64,0.18,0.15),Color("#253b46"),angles)
		for side in [-1,1]:
			var rail: Vector3 = center+Vector3.RIGHT.rotated(Vector3.UP,yaw)*side*0.34
			var depth: float = (RADIUS-side*turn*0.34)*PI/24+0.012
			frame.box(rail-Vector3.UP*0.08,Vector3(0.075,0.2,depth),Color("#77939c"),angles)
			frame.box(rail+Vector3.UP*0.025,Vector3(0.074,0.015,depth),Color("#ffc341"),angles)
			if i in [1,10]:
				frame.box(rail-Vector3.UP*0.57,Vector3(0.085,0.86,0.085),Color("#77939c"),angles)
	frame.build(self,"CurvedFrame")
	var slat := BoxMesh.new()
	slat.size = Vector3(0.59,0.025,0.095)
	slat.material = StandardMaterial3D.new()
	slat.material.albedo_color = Color("#49606a")
	surface.multimesh = MultiMesh.new()
	surface.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	surface.multimesh.mesh = slat
	surface.multimesh.instance_count = 11
	add_child(surface)
	_scroll(0)


func _scroll(delta: float) -> void:
	if not turn:
		surface.position.z = fposmod(surface.position.z + delta*speed,spacing)
		return
	var batch := surface.multimesh
	_phase = fposmod(_phase+delta*speed*batch.instance_count/length,1)
	for i in batch.instance_count:
		var t := (i+_phase)/batch.instance_count
		batch.set_instance_transform(i,Transform3D(Basis(Vector3.UP,turn*t*PI/2),point(t)-Vector3.UP*0.014))


func _straight() -> void:
	var frame := Geometry.new(null, 1, 0.48, 0.35)
	var steel := Color("#77939c")
	var dark := Color("#253b46")
	frame.box(Vector3(0,0.88,0), Vector3(0.62,0.18,length - 0.16), dark)
	for side in [-1,1]:
		frame.box(Vector3(side*0.34,0.92,0), Vector3(0.075,0.2,length), steel)
		frame.box(Vector3(side*0.34,1.025,0), Vector3(0.072,0.015,length - 0.1), Color("#ffc341"))
		for end in [-1,1]:
			var point := Vector3(side*0.3,0.41,end*(length/2-0.22))
			frame.box(point, Vector3(0.085,0.82,0.085), steel)
			frame.box(point-Vector3.UP*0.38, Vector3(0.15,0.06,0.15), dark)
		var roller := MeshInstance3D.new()
		var drum := CylinderMesh.new()
		drum.radial_segments = 10
		drum.rings = 1
		drum.top_radius = 0.09
		drum.bottom_radius = 0.09
		drum.height = 0.61
		roller.mesh = drum
		roller.rotation.z = PI/2
		roller.position = Vector3(0,0.89,side*(length/2-0.09))
		add_child(roller)
	frame.build(self,"Chassis")
	var slat := BoxMesh.new()
	var count := ceili((length-0.2)/0.15)
	slat.size = Vector3(0.59,0.027,(length-0.2)/count*0.88)
	slat.material = StandardMaterial3D.new()
	slat.material.albedo_color = Color("#49606a")
	surface.multimesh = MultiMesh.new()
	surface.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	surface.multimesh.mesh = slat
	surface.multimesh.instance_count = count
	spacing = (length-0.2)/count
	for i in count:
		var z := (i-count*0.5)*spacing
		surface.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(0,0.986,z)))
	add_child(surface)


func _finish(fruit: Mesh, material: Material) -> void:
	drive.mesh = BoxMesh.new()
	drive.mesh.size = Vector3(0.54,0.04,0.12)
	drive.material_override = StandardMaterial3D.new()
	drive.position = inlet.position+Vector3.BACK*0.08
	add_child(drive)
	_update_drive()
	arrows.text = "IN\n↓\n↓\nOUT"
	arrows.rotation.x = -PI/2
	arrows.position = point(0.5)+Vector3.UP*0.024
	if turn:
		arrows.text = "IN ↓\n→ OUT" if turn > 0 else "↓ IN\nOUT ←"
		arrows.rotation.y = turn*PI/4
	arrows.font_size = 48
	arrows.pixel_size = 0.0027
	add_child(arrows)
	cargo.mesh = fruit
	cargo.material_override = material
	cargo.scale = Vector3.ONE * Fruit.FRUIT_SCALE
	cargo.rotation.z = PI/2
	add_child(cargo)
	models.append(cargo)
	for i in 2:
		var copy := cargo.duplicate() as MeshInstance3D
		add_child(copy)
		models.append(copy)
	refresh()


func gap() -> float:
	return 0.32/(length-0.32)


func accepts(item: StringName) -> bool:
	if (loaded and item != kind) or item not in compatible or positions.size() >= capacity:
		return false
	return not loaded or positions.back() >= gap()


func receive(item: StringName) -> bool:
	if not accepts(item):
		return false
	kind = item
	positions.append(0.0)
	refresh()
	return true


func unload() -> void:
	positions.pop_front()
	refresh()


func refresh() -> void:
	for i in models.size():
		models[i].visible = i < positions.size()
		if models[i].visible:
			var glass := kind == &"glass"
			var model := models[i]
			if model.mesh != (glass_mesh if glass else fruit_mesh):
				model.mesh = glass_mesh if glass else fruit_mesh
				model.material_override = null if glass else rind
				model.scale = Vector3.ONE if glass else Vector3.ONE*Fruit.FRUIT_SCALE
				model.rotation.z = 0 if glass else PI/2
			model.position = point(positions[i])+Vector3.UP*(0.005 if glass else 0.14)


func _update_drive() -> void:
	drive.material_override.albedo_color = Color("#44db85") if enabled else Color("#fa5242")


func _process(delta: float) -> void:
	if not visible or not collision_layer:
		return
	_label_time -= delta
	if _label_time <= 0:
		_label_time = 0.25
		var state := "MOVING" if enabled else "OFF"
		if enabled and not destination:
			state = "NO LINK"
		elif enabled and loaded and progress >= 1:
			state = "BLOCKED"
		elif enabled and positions.size() >= capacity:
			state = "FULL"
		var direction := "↓" if not turn else ("↳" if turn > 0 else "↲")
		arrows.text = "%s\n%s %d/%d" % [state,direction,positions.size(),capacity]
		arrows.pixel_size = 0.002
	if not enabled:
		return
	_scroll(delta)
	if not loaded:
		return
	var limit := 1.0
	if destination and destination.get_script() == get_script() and destination.loaded:
		limit -= maxf(0.0,0.32-destination.positions.back()*destination.length)/length
	for i in positions.size():
		positions[i] = maxf(0,minf(limit,positions[i]+delta*speed/length))
		limit = positions[i]-gap()
	if progress >= 1 and _deliver():
		positions.pop_front()
	refresh()


func _deliver() -> bool:
	if not destination or not destination.visible or not destination.collision_layer:
		return false
	if kind == &"glass" and (destination is Table or destination is Automatic):
		if destination is Automatic and not destination.accepts_glass_line():
			return false
		var cups = destination.cups if destination is Table else destination
		if cups.empty_count >= cups.MAX_STOCK:
			return false
		cups.restock(1)
		return true
	if glass_port and kind != &"glass":
		return false
	if destination is Table:
		return destination.store_lemons(cargo.mesh,1) == 1
	if destination is Automatic or destination.enabled:
		return destination.receive(kind)
	return false


func snapshot() -> Dictionary:
	return {"kind":kind,"enabled":enabled,"positions":positions.duplicate(),"speed":speed,
		"length":length,"compatible":compatible.duplicate()}
