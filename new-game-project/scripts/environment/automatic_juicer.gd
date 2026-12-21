extends StaticBody3D
## One lemon in the press. Juice stays in integer table units until a manual pour.
const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const Cups := preload("res://scripts/environment/cup_station.gd")
const Fruit := preload("res://scripts/environment/lemon_mountain.gd")
const MAX_STOCK := Cups.MAX_STOCK
const GLASS_PORT := Vector3(-0.46,0,-0.5)
const SIZE := Vector3(1.8,1.65,1.0)
const Tank := preload("res://scripts/environment/juice_tank.gd")
# Port transforms describe the attached tank center, with its coupling facing the host.
const PORTS := {
	&"right": Transform3D(Basis.IDENTITY,Vector3(1.4,0,0)),
	&"rear": Transform3D(Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT),Vector3(0.42,0,-1.0))
}
var tanks: Dictionary[StringName,Tank] = {}
var integrated_capacity: int
var capacity: int:
	get:
		var total := integrated_capacity
		for tank in tanks.values():
			total += tank.capacity
		return total
var rate: int
var units_per_cup: int
var yield_units: int
var units := 0
var empty_count := 0
var processing := false
var progress := 0.0
var gauge := MeshInstance3D.new()
var fruit := MeshInstance3D.new()
var display := Label3D.new()


func setup(player, state: Dictionary) -> void:
	units_per_cup = player.preparation_table.units_per_cup
	yield_units = player.preparation_table.units_per_half * 2
	units = state.get("units",0)
	empty_count = state.get("empty",0)
	processing = state.get("processing",false)
	progress = state.get("progress",0.0)
	_build_model(player)


func accepts_glass_line() -> bool:
	return true


func _build_model(player) -> void:
	var collision := CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = SIZE
	collision.position.y = SIZE.y/2
	add_child(collision)
	var frame := Geometry.new(null,1,0.4,0.25)
	var teal := Color("#126566")
	var dark := Color("#17343c")
	var steel := Color("#afc6c7")
	var gold := Color("#ffb531")
	for x in [-0.69,0.69]:
		for z in [-0.34,0.34]:
			frame.box(Vector3(x,0.06,z),Vector3(0.19,0.12,0.18),dark)
	frame.box(Vector3(0,0.43,0),Vector3(1.65,0.68,0.86),teal)
	frame.box(Vector3(0,0.76,0),Vector3(1.76,0.08,0.94),steel)
	frame.box(Vector3(0,0.49,0.435),Vector3(1.55,0.37,0.035),dark)
	for i in 5:
		frame.box(Vector3(-0.57+i*0.09,0.193,0.435),Vector3(0.046,0.082,0.03),dark)
	# Recessed feed chute and motor housing.
	frame.box(Vector3(-0.45,0.89,0),Vector3(0.9,0.18,0.75),dark)
	for z in [-0.36,0.36]:
		frame.box(Vector3(-0.45,1.02,z),Vector3(0.88,0.13,0.05),gold)
	frame.box(Vector3(-0.19,1.19,0),Vector3(0.32,0.8,0.83),teal)
	frame.box(Vector3(-0.29,1.53,0),Vector3(0.55,0.14,0.86),steel)
	frame.box(Vector3(-0.43,1.39,0),Vector3(0.21,0.14,0.5),dark)
	frame.box(Vector3(-0.19,1.29,0.42),Vector3(0.19,0.08,0.03),gold)
	# Tank behind a steel surround with a front spout.
	frame.box(Vector3(0.42,1.2,-0.3),Vector3(0.76,0.8,0.14),dark)
	for y in [0.84,1.58]:
		frame.box(Vector3(0.42,y,0),Vector3(0.8,0.1,0.76),steel)
	for x in [0.075,0.765]:
		frame.box(Vector3(x,1.2,0.32),Vector3(0.065,0.7,0.065),teal)
	for i in 6:
		frame.box(Vector3(0.7,0.96+0.1*i,0.325),Vector3(0.09,0.014,0.02),steel)
	frame.box(Vector3(0.42,0.91,0.39),Vector3(0.105,0.1,0.22),dark)
	frame.box(Vector3(0.42,0.855,0.47),Vector3(0.065,0.09,0.065),gold)
	for offset: Transform3D in PORTS.values():
		var socket := offset.origin - offset.basis.x*0.55 + Vector3.UP*0.35
		frame.box(socket,Vector3(0.18,0.18,0.18),gold)
		frame.box(socket+offset.basis.x*0.08,Vector3(0.12,0.12,0.12),dark)
	frame.box(GLASS_PORT+Vector3.UP*0.93,Vector3(0.52,0.11,0.06),Color("#6fe5df"))
	frame.build(self,"Juicer")
	gauge.mesh = BoxMesh.new()
	gauge.mesh.size = Vector3(0.64,0.64,0.53)
	gauge.material_override = StandardMaterial3D.new()
	gauge.material_override.albedo_color = Color("#ffcf26")
	add_child(gauge)
	fruit.mesh = player.lemon_mountain.fruit_mesh
	fruit.material_override = player.held_lemon.material_override
	fruit.scale = Vector3.ONE * Fruit.FRUIT_SCALE
	fruit.rotation.z = PI/2
	fruit.position = Vector3(-0.59,1.11,0)
	add_child(fruit)
	display.position = Vector3(0,0.49,0.46)
	display.font_size = 36
	display.pixel_size = 0.0024
	display.modulate = Color("#fff6ac")
	add_child(display)


func storage_text() -> String:
	var count := tanks.size()
	return "%s / %d cups • %d tank%s (+%d)" % [String.num(float(units)/units_per_cup,2),capacity,count,"" if count == 1 else "s",capacity-integrated_capacity]


func attach(port: StringName, tank: Tank) -> void:
	tanks[port] = tank
	refresh()


func detach(tank: Tank) -> String:
	if processing:
		return "Wait for the press to finish"
	if amount_in(tank) > 0:
		return "Fill glasses until this tank is empty"
	tanks.erase(tanks.find_key(tank))
	refresh()
	return ""


func amount_in(tank: Tank) -> int:
	# Fixed fill order keeps the same juice levels regardless of load order.
	var remaining := units-integrated_capacity*units_per_cup
	for port in PORTS:
		if tanks.has(port):
			if tanks[port] == tank:
				return clampi(remaining,0,tanks[port].capacity*units_per_cup)
			remaining -= tanks[port].capacity*units_per_cup
	return 0


func refresh() -> void:
	for tank in tanks.values():
		tank.show_level(amount_in(tank),units_per_cup)
	_show_level(minf(1,float(units)/(integrated_capacity*units_per_cup)))


func _show_level(ratio: float) -> void:
	gauge.visible = units > 0
	gauge.scale.y = maxf(0.001,ratio)
	gauge.position = Vector3(0.42,0.89+ratio*0.32,0.03)
	fruit.visible = processing
	var status := "FULL" if not has_room() else ("PRESSING" if processing else "READY")
	display.text = "%s\n%s • %d glasses" % [storage_text(),status,empty_count]


func has_room() -> bool:
	return units + yield_units <= capacity*units_per_cup


func receive(kind: StringName) -> bool:
	if kind != &"lemon" or processing or not has_room():
		return false
	processing = true
	refresh()
	return true


func _process(delta: float) -> void:
	if not processing or not visible or not collision_layer or not has_room():
		return
	progress += delta*rate/60.0
	fruit.rotation.x = progress*TAU
	if progress >= 1:
		units += yield_units
		progress = 0
		processing = false
		refresh()


func restock(amount: int) -> void:
	empty_count = clampi(empty_count+amount,0,MAX_STOCK)
	refresh()


func fill(player) -> void:
	if not player._free_hands():
		return
	if units < units_per_cup:
		player.controls.feedback("Not enough juice for a glass")
		return
	if empty_count == 0:
		player.controls.feedback("Stock glasses from an opened box")
		return
	if not _place_drink(player,Cups.FilledCup.new(player.preparation_table.cups._drinks.multimesh.mesh)):
		return
	empty_count -= 1
	units -= units_per_cup
	refresh()


func _place_drink(player, drink: Cups.FilledCup) -> bool:
	player._set_drink(drink)
	return true


func snapshot() -> Dictionary:
	var attachments := {}
	for port in tanks:
		attachments[port] = tanks[port].get_meta("equipment")
	return {"attachments":attachments,"units":units,"empty":empty_count,"processing":processing,"progress":progress}
