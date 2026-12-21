extends "res://scripts/environment/automatic_juicer.gd"
## The queue includes the lemon being pressed. Only a completed cycle consumes it.
var input_limit: int
var queued := 0
var rack: Cups
var feed: Array[MeshInstance3D] = []
var wheel := MeshInstance3D.new()
var _arrival := 0.0
var _rack_count := -1
var _rack_size := -1


func setup(player, state: Dictionary) -> void:
	rack = player.preparation_table.cups
	queued = state.get("queued",0)
	super.setup(player,state)


func accepts_glass_line() -> bool:
	return false


func _build_model(player) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = SIZE
	shape.position.y = SIZE.y/2
	add_child(shape)
	var g := Geometry.new(null,1,0.32,0.51)
	var silver := Color("#c3d4d7")
	var steel := Color("#8099a2")
	var dark := Color("#203941")
	var teal := Color("#10605f")
	var brass := Color("#f3b043")
	for side in [-1,1]:
		for end in [-1,1]:
			var base := Vector3(side*0.66,0,end*0.34)
			g.box(base+Vector3.UP*0.43,Vector3(0.09,0.82,0.09),steel)
			g.box(base+Vector3.UP*0.045,Vector3(0.16,0.09,0.16),dark)
		g.box(Vector3(side*0.66,0.21,0),Vector3(0.075,0.07,0.73),steel)
	# Lower receiver with sight window and hand-operated tap.
	g.box(Vector3(0,0.23,0),Vector3(1.44,0.08,0.74),steel)
	g.box(Vector3(-0.16,0.48,-0.03),Vector3(0.83,0.44,0.62),silver)
	g.box(Vector3(-0.16,0.48,0.29),Vector3(0.7,0.39,0.03),dark)
	for i in 5:
		g.box(Vector3(0.112,0.32+i*0.08,0.348),Vector3(0.09,0.011,0.01),silver)
	g.box(Vector3(0.33,0.59,0.2),Vector3(0.21,0.11,0.15),steel)
	g.box(Vector3(0.43,0.59,0.31),Vector3(0.09,0.09,0.27),brass)
	g.box(Vector3(0.43,0.51,0.41),Vector3(0.072,0.16,0.07),dark)
	g.box(Vector3(0.43,0.69,0.34),Vector3(0.18,0.043,0.056),teal)
	g.box(Vector3(0.43,0.29,0.32),Vector3(0.32,0.055,0.32),dark)
	for offset: Transform3D in PORTS.values():
		var port := offset.origin-offset.basis.x*0.55+Vector3.UP*0.35
		g.box(port,Vector3(0.17,0.17,0.17),brass)
		g.box(port-offset.basis.x*0.17,Vector3(0.26,0.08,0.26),steel)
	# Stainless cabinet, belt lift, vents and inspection wheel.
	g.box(Vector3(0,0.97,0),Vector3(1.53,0.49,0.88),silver)
	g.box(Vector3(0,0.735,0),Vector3(1.6,0.06,0.92),teal)
	g.box(Vector3(-0.77,1,0),Vector3(0.25,0.13,0.73),dark)
	g.box(Vector3(-0.13,0.98,0.447),Vector3(1.17,0.4,0.035),dark)
	for i in 6:
		g.box(Vector3(0.77,0.88+i*0.04,0),Vector3(0.018,0.018,0.48),dark)
	for side in [-1,1]:
		g.box(Vector3(-0.74,1.21,side*0.32),Vector3(0.08,0.52,0.055),brass)
	# Open tapered hopper with folded lip and contrasting interior.
	g.box(Vector3(-0.09,1.225,0),Vector3(0.8,0.055,0.44),dark)
	for side in [-1,1]:
		g.box(Vector3(-0.09,1.37,side*0.316),Vector3(1.21,0.035,0.365),steel,Vector3(-side*0.62,0,0))
		g.box(Vector3(-0.09+side*0.487,1.37,0),Vector3(0.035,0.375,0.81),silver,Vector3(0,0,-side*0.64))
		g.box(Vector3(-0.09,1.52,side*0.421),Vector3(1.27,0.045,0.05),silver)
		g.box(Vector3(-0.09+side*0.612,1.52,0),Vector3(0.05,0.045,0.88),silver)
	g.build(self,"Steel press")
	var rotor := Geometry.new()
	for i in 4:
		rotor.box(Vector3.ZERO,Vector3(0.236,0.032,0.034),teal,Vector3(0,0,i*PI/4))
	rotor.box(Vector3.ZERO,Vector3(0.08,0.08,0.055),brass)
	wheel.mesh = rotor.make_mesh()
	wheel.position = Vector3(0.61,0.97,0.468)
	add_child(wheel)
	gauge.mesh = BoxMesh.new()
	gauge.mesh.size = Vector3(0.62,0.32,0.025)
	gauge.material_override = StandardMaterial3D.new()
	gauge.material_override.albedo_color = Color("#ffcb2d")
	add_child(gauge)
	display.position = Vector3(-0.13,0.98,0.47)
	display.font_size = 40
	display.pixel_size = 0.00195
	display.modulate = Color("#fff7b7")
	add_child(display)
	for i in 8:
		var lemon := fruit if i == 0 else MeshInstance3D.new()
		lemon.mesh = player.lemon_mountain.fruit_mesh
		lemon.material_override = player.held_lemon.material_override
		lemon.scale = Vector3.ONE*Fruit.FRUIT_SCALE
		lemon.rotation.z = PI/2
		add_child(lemon)
		feed.append(lemon)


func _slot(i: int) -> Vector3:
	return Vector3(-0.09+(i%3-1)*0.33,1.43+floori(i/6.0)*0.22,0.14 if i%6<3 else -0.14)


func _show_level(ratio: float) -> void:
	gauge.visible = units > 0
	gauge.scale.y = maxf(0.001,ratio)
	gauge.position = Vector3(-0.16,0.32+ratio*0.16,0.322)
	processing = queued > 0 and has_room()
	for i in feed.size():
		feed[i].visible = i < queued
		feed[i].position = _slot(i)
	_rack_count = rack.filled_count
	_rack_size = rack.finished_capacity
	var mode := "TANK FULL" if not has_room() else ("PRESSING" if processing else "WAITING")
	display.text = "%s   %d/%d lemons\n%s\nGlasses %d   Rack %d/%d" % [mode,queued,input_limit,storage_text(),empty_count,_rack_count,_rack_size]


func receive(kind: StringName) -> bool:
	if kind != &"lemon" or queued >= input_limit:
		return false
	queued += 1
	_arrival = 0.48
	refresh()
	return true


func _process(delta: float) -> void:
	if not visible or not collision_layer:
		return
	if rack.filled_count != _rack_count or rack.finished_capacity != _rack_size:
		refresh()
	if _arrival > 0 and queued:
		_arrival = maxf(0,_arrival-delta)
		var t := 1-_arrival/0.48
		feed[queued-1].position = Vector3(-0.89,1.14,0).lerp(_slot(queued-1),t)+Vector3.UP*sin(t*PI)*0.68
	if not processing:
		return
	progress += delta*rate/60.0
	wheel.rotation.z = -progress*TAU*2
	if queued > 1 or _arrival <= 0:
		fruit.position.y = 1.43-0.25*progress*progress
		fruit.rotation.x = progress*TAU
	if progress >= 1:
		units += yield_units
		queued -= 1
		progress = 0
		refresh()


func _place_drink(player, drink: Cups.FilledCup) -> bool:
	if not rack.rack(drink):
		player.controls.feedback("Ready Rack full. Take a drink first.")
		return false
	player.controls.feedback("Glass ready. Aim at the hopper cabinet to pick it up.")
	return true


func snapshot() -> Dictionary:
	var data := super.snapshot()
	data["queued"] = queued
	return data
