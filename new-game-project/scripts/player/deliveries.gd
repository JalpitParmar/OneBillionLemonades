extends Node
## Session inventory lives on the same equipment nodes through packing and relocation.
const Collector := preload("res://scripts/environment/lemon_collector.gd")
const CollectorScene := preload("res://scenes/environment/lemon_collector.tscn")
const Tank := preload("res://scripts/environment/juice_tank.gd")
const TankScene := preload("res://scenes/environment/juice_tank.tscn")
var target_host: Automatic
var target_port := &""
const Automatic := preload("res://scripts/environment/automatic_juicer.gd")
const Hopper := preload("res://scripts/environment/hopper_juicer.gd")
const HopperScene := preload("res://scenes/environment/hopper_juicer.tscn")
const AutomaticScene := preload("res://scenes/environment/automatic_juicer.tscn")
const Belt := preload("res://scripts/environment/conveyor.gd")
const BeltScene := preload("res://scenes/environment/conveyor.tscn")
const Box := preload("res://scripts/environment/delivery_box.gd")
const Press := preload("res://scripts/environment/manual_juicer.gd")
const Table := preload("res://scripts/environment/preparation_table.gd")
const TableScene := preload("res://scenes/environment/preparation_table.tscn")
const Entry := preload("res://scripts/player/unlock_entry.gd")
const Geometry := preload("res://scripts/environment/scenery_mesh.gd")

signal equipment_changed

var player
var world: Node3D
var held: Box
var bin := StaticBody3D.new()
var tables: Dictionary[StringName, Table] = {}
var presses: Dictionary[StringName, Press] = {}
var bodies: Dictionary[StringName, StaticBody3D] = {}
var preview: StaticBody3D
var valid := false
var angle := 0.0
var _arrival := Vector3.ZERO
var _blue := StandardMaterial3D.new()
var _originals: Dictionary[GeometryInstance3D, Material] = {}
var _size := Vector3.ZERO
var _marker := MeshInstance3D.new()


func setup(owner_player) -> void:
	player = owner_player
	world = player.get_parent()
	_register(player.preparation_table)
	_build_bin()
	_blue.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_blue.albedo_color = Color(0.08, 0.55, 1, 0.56)
	_blue.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.mesh = BoxMesh.new()
	_marker.material_override = StandardMaterial3D.new()
	_marker.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.hide()
	world.add_child(_marker)


func _build_bin() -> void:
	world.add_child(bin)
	bin.position = Vector3(-1.87,0.02,-14.95)
	bin.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.7,1.1,0.7)
	shape.position.y = 0.55
	bin.add_child(shape)
	var g := Geometry.new(null,1.0,0.43)
	g.box(Vector3(0,0.5,0),Vector3(0.62,1,0.62),Color("#246352"))
	g.box(Vector3(0,1.03,0),Vector3(0.7,0.09,0.7),Color("#132d34"))
	g.box(Vector3(0,1.08,0),Vector3(0.53,0.02,0.47),Color("#091217"))
	g.build(bin,"Recycling")
	var sign := Label3D.new()
	sign.text = "EMPTY BOXES"
	sign.font_size = 48
	sign.pixel_size = 0.0016
	sign.position = Vector3(-0.32,0.68,0)
	sign.rotation.y = -PI/2
	bin.add_child(sign)


func _register(table: Table) -> void:
	var id := table.unit
	var press := table.juicer
	tables[id] = table
	bodies[id] = table
	table.set_meta("equipment", id)
	table.get_node("Sign").text = player.equipment_shop.machine_name(id)
	table.cups.ready_full.connect(func(): player.controls.feedback("Ready rack full. Glass kept on the pad."))

	# Extend the footprint above the worktop without blocking the interaction ray.
	var footprint: CollisionShape3D = table.get_node("Collision")
	var guard := StaticBody3D.new()
	guard.name = "TableBarrier"
	guard.collision_layer = 4
	guard.collision_mask = 0
	var barrier := CollisionShape3D.new()
	barrier.shape = footprint.shape.duplicate()
	barrier.shape.size.y = 2.4
	barrier.position = footprint.position
	barrier.position.y = 1.2
	guard.add_child(barrier)
	table.add_child(guard)

	if table.cut_target:
		table._whole.material_override = player.held_lemon.material_override
	else:
		press.get_node("LoadedHalf").material_override = player.held_lemon.material_override
	presses[id] = press
	press.set_meta("equipment", id)
	var target := Area3D.new()
	target.collision_mask = 0
	target.monitoring = false
	target.set_meta("jar", id)
	target.set_meta("station", id)
	press.add_child(target)
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.18
	shape.shape.height = 0.34
	shape.position = Vector3(0.475,0.17,0)
	target.add_child(shape)


func clear_space(pose: Transform3D, size: Vector3) -> bool:
	if absf(pose.origin.x) > 119 or absf(pose.origin.z) > 59:
		return false
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	query.shape = shape
	query.collision_mask = 3
	query.transform = pose.translated_local(Vector3.UP * (size.y / 2 + 0.025))
	return world.get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()


func reserve() -> bool:
	# A second tap can arrive before physics has indexed the previous delivery.
	var occupied := {}
	for node in world.get_children():
		if node is Box:
			occupied[node.position] = true
	for row in 3:
		for column in 6:
			_arrival = Vector3(-5.47 + column * 0.73, 0.02, -19.47 + row * 0.67)
			if not occupied.has(_arrival) and clear_space(Transform3D(Basis.IDENTITY, _arrival), Box.SIZE):
				return true
	return false


func deliver(entry: Entry, id: StringName) -> void:
	var box := Box.new()
	world.add_child(box)
	box.position = _arrival
	box.setup(entry, id, player.equipment_shop.machine_name(id))


func carry(box: Box) -> void:
	held = box
	box.collision_layer = 0
	box.reparent(player.camera, false)
	box.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.54),Vector3(0.19,-0.39,-0.55))
	update_controls()


func update_controls() -> void:
	player.controls.package_controls(held != null, preview != null, held != null and held.quantity > 0 and (not held.opened or not held.item.supply))


func _floor_pose(distance: float) -> Transform3D:
	var point: Vector3 = player.global_position - player.global_basis.z * distance
	point.y = 0.02 if point.z < -13.4 and point.z > -20 and point.x < -1.2 and point.x > -5.9 else 0.0
	return Transform3D(Basis(Vector3.UP, angle),point)


func _reachable(pose: Transform3D) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(player.camera.global_position, pose.origin + Vector3.UP * 0.15, 1, [player.get_rid()])
	return player.is_on_floor() and absf(player.global_position.y) < 0.1 and world.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func drop() -> void:
	if preview:
		cancel()
		return
	angle = player.rotation.y
	var pose := _floor_pose(0.94)
	if not _reachable(pose) or not clear_space(pose, Box.SIZE):
		player.controls.feedback("Make room to drop")
		return
	held.reparent(world,false)
	held.global_transform = pose
	held.collision_layer = 1
	held = null
	update_controls()


func stock(table = null) -> void:
	var cups = table if table is Automatic else (table.cups if table else player.preparation_table.cups)
	if held.quantity > 0 and held.opened and held.item.supply and cups.empty_count < cups.MAX_STOCK:
		cups.restock(1)
		held.quantity -= 1
		held.refresh()
		var message := "1 glass left in the box" if held.quantity == 1 else "%d glasses left in the box" % held.quantity
		player.controls.feedback(message if held.quantity else "Empty box")
		update_controls()


func dispose() -> void:
	if held.quantity > 0:
		player.controls.feedback("Empty boxes only")
		return
	held.queue_free()
	held = null
	update_controls()
	equipment_changed.emit()
	player.controls.feedback("Empty box discarded")


func _make_station(id: StringName) -> void:
	var table: Table = TableScene.instantiate()
	table.unit = id
	table.get_node("ManualJuicer").hand_model = false
	world.add_child(table)
	player.equipment_shop.apply_press_upgrades(table)
	_register(table)


func _physical(node: Node, enabled: bool) -> void:
	if node is CollisionObject3D:
		node.collision_layer = (4 if node.name == &"TableBarrier" else 1) if enabled else 0
		node.collision_mask = 0
	for child in node.get_children(true):
		_physical(child,enabled)


func _tint(node: Node) -> void:
	if node is GeometryInstance3D:
		_originals[node as GeometryInstance3D] = node.material_override
		node.material_override = _blue
	for child in node.get_children(true):
		_tint(child)


# Align local inlet/outlet frames, including a corner's rotated output.
func _ports(belt: Belt, pose: Transform3D, snapping: bool) -> Transform3D:
	var linked := false
	var invalid := false
	if not snapping:
		belt.destination = null
		belt.glass_port = false
	for other in bodies.values():
		if other == belt or not other.visible or other == preview:
			continue
		var source := other is Collector
		if not (source or other is Belt or other is Automatic or other is Table):
			continue
		for index in 2:
			var upstream := source or (other is Belt and index == 1)
			var rear: bool = other is Automatic and other.accepts_glass_line() and index == 1
			if index and not (other is Belt or rear):
				continue
			var axis: Vector3
			var target: Vector3
			if upstream:
				axis = other.outlet.global_basis.z
				target = other.outlet.global_position - Vector3.UP
			elif other is Belt:
				axis = other.global_basis.z
				target = other.inlet.global_position - Vector3.UP
			elif rear:
				axis = other.global_basis.z
				target = other.to_global(Automatic.GLASS_PORT)
			elif other is Automatic:
				axis = other.global_basis.x
				target = other.global_position - axis * Automatic.SIZE.x/2
			else:
				axis = other.global_basis.x
				var bounds: CollisionShape3D = other.get_node("Collision")
				var edge: float = bounds.position.x - bounds.shape.size.x/2
				target = other.to_global(Vector3(edge-0.05,0,other.holding_target.position.z))
			var port := belt.inlet if upstream else belt.outlet
			var axes := Basis(Vector3.UP.cross(axis),Vector3.UP,axis)*port.basis.transposed()
			var center := target + axis*(0.025 if upstream else -0.025) - axes*(port.position-Vector3.UP)
			if pose.origin.distance_to(center) > (0.44 if snapping else 0.015):
				continue
			if pose.basis.z.dot(axes.z) < 0.94 or belt.compatible.is_empty():
				invalid = true
				continue
			linked = true
			if snapping:
				pose = Transform3D(axes,center)
			elif source:
				other.destination = belt
			elif not upstream:
				belt.destination = other
				belt.glass_port = rear
	if snapping:
		belt.arrows.material_override = null
		belt.arrows.modulate = Color.RED if invalid else (Color.GREEN if linked else Color.WHITE)
	return pose


func _snap_juicer(pose: Transform3D) -> Transform3D:
	# Match either the left intake or the rear glass socket when placing the juicer last.
	for body in bodies.values():
		if not body is Belt or not body.visible or body.destination or &"lemon" not in body.compatible:
			continue
		var axis: Vector3 = body.outlet.global_basis.z
		var outlet: Vector3 = body.outlet.global_position - Vector3.UP
		var rear_axes := Basis(Vector3.UP.cross(axis),Vector3.UP,axis)
		var rear_center := outlet + axis*0.025 - rear_axes*Automatic.GLASS_PORT
		if preview.accepts_glass_line() and pose.origin.distance_to(rear_center) <= 0.44 and pose.basis.z.dot(axis) >= 0.94:
			return Transform3D(rear_axes,rear_center)
		var center: Vector3 = outlet + axis*(Automatic.SIZE.x/2 + 0.025)
		if pose.origin.distance_to(center) <= 0.44 and pose.basis.x.dot(axis) >= 0.94:
			return Transform3D(Basis(axis,Vector3.UP,axis.cross(Vector3.UP)),center)
	return pose


func reconnect() -> void:
	var collector: Collector = bodies.get(&"collector")
	if collector:
		collector.destination = null
	for body in bodies.values():
		if body is Belt:
			body.arrows.modulate = Color.WHITE
			body.destination = null
			if body.visible and body != preview:
				_ports(body,body.global_transform,false)
				if body.destination:
					body.arrows.modulate = Color.GREEN
	if collector:
		collector.refresh()


func _ensure_body(id: StringName, state := {}) -> void:
	if not bodies.has(id):
		if player.equipment_shop.unit_type(id) in [&"hand", &"press"]:
			_make_station(id)
		elif id == &"collector":
			var collector: Collector = CollectorScene.instantiate()
			collector.setup(player,state)
			collector.set_meta("equipment",id)
			bodies[id] = collector
			world.add_child(collector)
			player.equipment_shop.apply_automation(collector,id)
		elif player.equipment_shop.unit_type(id) == &"juice_tank":
			var tank: Tank = TankScene.instantiate()
			tank.set_meta("equipment",id)
			bodies[id] = tank
			world.add_child(tank)
			player.equipment_shop.apply_automation(tank,id)
		elif id in [&"automatic_juicer",&"hopper"]:
			var machine: Automatic = (HopperScene if id == &"hopper" else AutomaticScene).instantiate()
			machine.setup(player,state)
			machine.set_meta("equipment",id)
			bodies[id] = machine
			world.add_child(machine)
			player.equipment_shop.apply_automation(machine,id)
		elif player.equipment_shop.unit_type(id) == &"conveyor":
			var belt: Belt = BeltScene.instantiate()
			var product: StringName = player.equipment_shop.product_id(id)
			belt.turn = 1 if product == &"left_bend" else (-1 if product == &"right_bend" else 0)
			if not state.is_empty():
				belt.length = state.length
				belt.speed = state.speed
				belt.compatible.assign(state.compatible)
				belt.kind = state.get("kind",&"lemon")
				belt.enabled = state.enabled
				belt.positions.assign(state.positions)
			belt.setup(player.lemon_mountain.fruit_mesh,player.held_lemon.material_override,player.preparation_table.cups._stack.multimesh.mesh)
			belt.set_meta("equipment",id)
			bodies[id] = belt
			world.add_child(belt)
			player.equipment_shop.apply_automation(belt,id)
		else:
			player.create_gear(id)
			bodies[id] = player._gear[id]
			bodies[id].set_meta("equipment",id)


func open_or_rotate() -> void:
	if preview:
		angle += PI / 2
		return
	if not held or held.quantity == 0:
		return
	held.opened = true
	held.refresh()
	update_controls()
	if held.item.supply:
		player.controls.feedback("Aim at a juice table or juicer")
		return
	var id := held.unit
	_ensure_body(id)
	preview = bodies[id]
	_physical(preview,false)
	_tint(preview)
	preview.show()
	held.hide()
	angle = player.rotation.y
	_size = Vector3(1.14,1.95,0.7)
	if preview is Collector:
		_size = Collector.SIZE
	elif preview is Tank:
		_size = Tank.SIZE
	elif preview is Automatic:
		_size = Automatic.SIZE
	elif preview is Belt:
		_size = preview.footprint() + Vector3.UP*0.24
	elif tables.has(id):
		_size = tables[id].get_node("Collision").shape.size + Vector3(0.04, 1.0, 0.04)
	elif id == &"shopping_cart":
		_size = Vector3(0.96,1.0,0.96)
	elif id == &"lemon_bucket":
		_size = Vector3(0.55,0.47,0.55)
	_marker.mesh.size = Vector3(_size.x,0.035,_size.z)
	update_preview()
	update_controls()


func _tank_pose(pose: Transform3D) -> Transform3D:
	target_port = &""
	target_host = null
	for machine in bodies.values():
		if not machine is Automatic or not machine.visible:
			continue
		for port in Automatic.PORTS:
			if machine.tanks.has(port):
				continue
			var dock: Transform3D = machine.global_transform * Automatic.PORTS[port]
			if pose.origin.distance_to(dock.origin) <= 0.55 and pose.basis.x.dot(dock.basis.x) > 0.84:
				target_host = machine
				target_port = port
				return dock
	return pose


func _collector_pose(pose: Transform3D) -> Transform3D:
	var pile = player.lemon_mountain
	var radial: Vector3 = pose.origin - pile.global_position
	radial.y = 0
	var radius: float = pile.base_radius + Collector.REACH
	var axis := radial.normalized()
	if absf(radial.length()-radius) > 0.55 or axis.dot(pose.basis.z) < 0.8:
		return pose
	var snapped := Transform3D(Basis(Vector3.UP.cross(axis),Vector3.UP,axis),pile.global_position + axis*radius)
	# Reuse a matching inlet when returning a packed collector to a line.
	for body in bodies.values():
		if not body is Belt or not body.visible or &"lemon" not in body.compatible:
			continue
		var port: Vector3 = body.inlet.global_position - Vector3.UP
		var center: Vector3 = port - body.global_basis.z*(Collector.SIZE.z/2+0.025)
		var candidate := Transform3D(body.global_basis,center)
		if center.distance_to(snapped.origin) < 0.4 and Collector.in_range(candidate,pile):
			return candidate
	return snapped


func update_preview() -> void:
	var distance := clampf(1.55 / maxf(0.1,-tan(player.camera.rotation.x)),1.15,3.2)
	var pose := _floor_pose(distance)
	if preview is Collector:
		pose = _collector_pose(pose)
	elif preview is Tank:
		pose = _tank_pose(pose)
	elif preview is Belt:
		pose = _ports(preview,pose,true)
	elif preview is Automatic:
		pose = _snap_juicer(pose)
	preview.global_transform = pose
	var footprint := pose
	if preview is Table:
		var center: Vector3 = preview.get_node("Collision").position
		footprint = pose.translated_local(Vector3(center.x, 0, center.z))
	valid = _reachable(pose) and clear_space(footprint,_size)
	if preview is Tank:
		valid = valid and not target_port.is_empty()
	elif preview is Collector:
		valid = valid and Collector.in_range(pose,player.lemon_mountain)
	_marker.global_transform = footprint.translated_local(Vector3.UP * 0.046)
	_marker.material_override.albedo_color = Color("#52ea86") if valid else Color("#f94849")
	_marker.show()


func cancel() -> void:
	for mesh in _originals:
		mesh.material_override = _originals[mesh]
	_originals.clear()
	preview.hide()
	preview = null
	_marker.hide()
	held.show()
	update_controls()


func confirm() -> void:
	update_preview()
	if not valid:
		if preview is Collector:
			player.controls.feedback("Aim at the pile edge. Rotate the arrow outward.")
			return
		player.controls.feedback("Align with a free brass port and rotate" if preview is Tank else "Blocked. Aim at clear ground")
		return
	var placed := preview
	cancel()
	_physical(placed,true)
	placed.show()
	if placed is Tank:
		target_host.attach(target_port,placed)
	reconnect()
	held.quantity = 0
	held.refresh()
	update_controls()
	equipment_changed.emit()
	player.controls.feedback("Tank attached • +%d cups" % placed.capacity if placed is Tank else "Placed. Drop or discard the empty box")


func pack(id: StringName) -> void:
	if held or preview or not player.equipment_shop.owns(id):
		return
	if presses.has(id):
		var press := presses[id]
		if press.busy() or press.detached or tables[id].cups.pouring:
			player.controls.feedback("Finish juicing and return the jar")
			return
	if not bodies.has(id) or not bodies[id].visible:
		return
	if bodies[id] is Automatic and not bodies[id].tanks.is_empty():
		player.controls.feedback("Pack attached tanks first")
		return
	if bodies[id] is Tank:
		var host: Automatic
		for machine in bodies.values():
			if machine is Automatic and bodies[id] in machine.tanks.values():
				host = machine
				break
		if not host:
			return
		var reason := host.detach(bodies[id])
		if not reason.is_empty():
			player.controls.feedback(reason)
			return
		player.controls.feedback("Tank detached")
	_physical(bodies[id],false)
	bodies[id].hide()
	reconnect()
	for entry in player.equipment_shop.entries:
		if entry.id == player.equipment_shop.product_id(id):
			var box := Box.new()
			world.add_child(box)
			box.setup(entry, id, player.equipment_shop.machine_name(id))
			carry(box)
			equipment_changed.emit()
			return


func snapshot() -> Dictionary:
	var boxes := []
	var placed := {}
	var contents := {}
	var jars := {}
	var belts := {}
	var machines := {}
	var collector := {}
	for node in world.get_children():
		if node is Box and not node.is_queued_for_deletion():
			boxes.append(_box_data(node))
	if held:
		boxes.append(_box_data(held))
	for id in bodies:
		var body := bodies[id]
		if body is Collector:
			collector = body.snapshot()
		if body is Automatic:
			machines[id] = body.snapshot()
		if body is Belt:
			belts[id] = body.snapshot()
		if body.visible and body != preview:
			placed[id] = body.global_transform.orthonormalized()
		if id == player._carrier:
			contents[id] = player.lemon_count
		elif player._stored.has(id):
			contents[id] = player._stored[id]
	for id in presses:
		var table := tables[id]
		jars[id] = {"units": presses[id].jar_units, "loaded": false, "pending": table.pending_units}
		if id != &"hand":
			jars[id].inventory = table.inventory()
	return {"carrier": player._carrier, "steering": player.cart.rotation.y,
		"preview": preview != null, "angle": angle, "boxes": boxes, "placed": placed, "contents": contents, "jars": jars, "belts": belts, "machines": machines, "collector": collector}


func _box_data(box: Box) -> Dictionary:
	return {"id": box.unit, "quantity": box.quantity, "opened": box.opened,
		"pose": null if box == held else box.global_transform.orthonormalized()}


func restore(data: Dictionary) -> void:
	var shop = player.equipment_shop
	var units: Array[StringName] = shop.machines()
	for item in shop.entries:
		if item.supply or item.id in [player.CART_ID, player.BUCKET_ID] and shop.owns(item.id):
			units.append(item.id)
	for id in units:
		if id == &"table":
			continue
		var entry: Entry = shop.product(id)
		var placed: bool = data.placed.has(id)
		var packed := false
		for parcel in data.boxes:
			if parcel.id != id:
				continue
			var box := Box.new()
			world.add_child(box)
			box.setup(entry, id, player.equipment_shop.machine_name(id))
			box.quantity = parcel.quantity
			box.opened = parcel.opened
			box.refresh()
			if parcel.pose == null:
				carry(box)
			else:
				box.global_transform = parcel.pose.orthonormalized()
			packed = packed or parcel.quantity > 0
		var state: Dictionary = data.get("belts",{}).get(id,data.get("machines",{}).get(id,{}))
		if id == &"collector":
			state = data.get("collector",{})
		if id == data.carrier or placed or (packed and (id == &"hand" or data.jars.has(id) or data.contents.has(id) or not state.is_empty())):
			_ensure_body(id,state)
			var body := bodies[id]
			body.visible = placed
			_physical(body, placed)
			if placed:
				body.global_transform = data.placed[id].orthonormalized()
		if data.contents.has(id):
			var amount: int = data.contents[id]
			player._stored[id] = amount
			if id == player.CART_ID:
				player.cart.set_contents(amount, player.cart_capacity)
			else:
				player.bucket.set_contents(amount, player.bucket_capacity)
		if presses.has(id) and data.jars.has(id):
			var press := presses[id]
			press.jar_units = data.jars[id].units
			press.show_level(press.jar_units)
			var table := tables[id]
			table.pending_units = data.jars[id].get("pending", int(data.jars[id].loaded) * table.units_per_half)
			if id != &"hand" and data.jars[id].has("inventory"):
				table.restore_inventory(data.jars[id].inventory, player.lemon_mountain.fruit_mesh)
	for id in data.get("machines",{}):
		var links: Dictionary = data.machines[id].get("attachments",{})
		for port in links:
			bodies[id].attach(port,bodies[links[port]])
	reconnect()
