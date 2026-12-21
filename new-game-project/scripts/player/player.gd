extends CharacterBody3D

const Deliveries := preload("res://scripts/player/deliveries.gd")
const Box := preload("res://scripts/environment/delivery_box.gd")
const Press := preload("res://scripts/environment/manual_juicer.gd")
const LemonBucket := preload("res://scripts/player/lemon_bucket.gd")
const EquipmentShop := preload("res://scripts/player/equipment_shop.gd")
const UnlockManager := preload("res://scripts/player/unlock_manager.gd")
const PlayerProgression := preload("res://scripts/player/player_progression.gd")
const MobileControls := preload("res://ui/mobile_controls.gd")
const LemonMountain := preload("res://scripts/environment/lemon_mountain.gd")
const PreparationTable := preload("res://scripts/environment/preparation_table.gd")
const CupStation := preload("res://scripts/environment/cup_station.gd")
const LemonadeStand := preload("res://scripts/environment/lemonade_stand.gd")
const ShoppingCart := preload("res://scripts/player/shopping_cart.gd")
const CART_ID := &"shopping_cart"
const HANDS := &"hands"
const BUCKET_ID := &"lemon_bucket"
const TABLE_HINT_RANGE := 3.0
const HAND_REACH := 1.7
const WALK_SPEED := 5.0
const MOUSE_SENSITIVITY := 0.0025
const PITCH_LIMIT := deg_to_rad(85.0)

@export var lemon_mountain: LemonMountain
@export var preparation_table: PreparationTable
@export var lemonade_stand: LemonadeStand

@export_group("Prototype balance - pending approval")
@export_range(1, 100, 1, "or_greater") var bucket_capacity := 8

@export_range(1, 100, 1, "or_greater") var cart_capacity := 24

var _carrier := HANDS
# Only inactive carriers have entries. The active load lives in lemon_count.
var _stored: Dictionary[StringName, int] = {}
var _drop_pending := false
var _jump_pending := false
var _gear: Dictionary[StringName, StaticBody3D] = {}
@onready var _bucket_pose: Transform3D = $Camera3D/LemonBucket.transform
var saves := preload("res://scripts/player/progress_save.gd").new()
var deliveries := Deliveries.new()
var dropped: Array[StaticBody3D] = []
var _lemon_shape := SphereShape3D.new()
var jar_owner: Press
var _aux_pending := false
var _hold_target: Object
var _hold_time := 0.0
var equipment_shop: EquipmentShop
var lemon_count := 0
# Only the finished tray can supply this slot. Empty cups stay at preparation.
var carried_drink: CupStation.FilledCup
var _pending_presses := 0

@onready var _shop_sign := get_tree().get_first_node_in_group(&"equipment_shop") as StaticBody3D
@onready var unlock_manager: UnlockManager = $UnlockManager
@onready var progression: PlayerProgression = $Progression
@onready var aim: RayCast3D = $Camera3D/Aim
@onready var held_lemon: MeshInstance3D = $Camera3D/HeldLemon
@onready var held_leaf: MeshInstance3D = $Camera3D/HeldLemon/Leaf
@onready var cart: ShoppingCart = $ShoppingCart
@onready var bucket: LemonBucket = $Camera3D/LemonBucket
@onready var held_drink: MeshInstance3D = $Camera3D/HeldDrink
@onready var camera: Camera3D = $Camera3D
@onready var controls: MobileControls = $HUD/MobileControls


const Automatic := preload("res://scripts/environment/automatic_juicer.gd")
const Belt := preload("res://scripts/environment/conveyor.gd")
var mouse_scale := 1.0
var touch_scale := 1.0


func _ready() -> void:
	add_child(deliveries)
	deliveries.setup.call_deferred(self)
	_lemon_shape.radius = 0.16
	aim.collision_mask |= 2
	collision_mask |= 4 # Table barriers block movement only.
	controls.aux_requested.connect(func(): _aux_pending = true)
	controls.drop_requested.connect(_request_drop)
	controls.jump_requested.connect(_request_jump)
	controls.look_requested.connect(func(delta): _look(delta * touch_scale))
	controls.interact_requested.connect(_request_interaction)
	controls.interaction_canceled.connect(_cancel_interaction)
	progression.leveled_up.connect(controls.show_level_up)
	controls.update_progress(progression)
	equipment_shop = EquipmentShop.new(unlock_manager, lemonade_stand, preparation_table)
	equipment_shop.delivery_space = deliveries.reserve
	equipment_shop.purchased.connect(_on_equipment_purchased)
	controls.unlocks.setup(unlock_manager, equipment_shop)
	progression.leveled_up.connect(_check_unlocks.unbind(2))
	_check_unlocks()
	if lemonade_stand:
		unlock_manager.spend = lemonade_stand.try_spend
		unlock_manager.started.connect(func(_entry): controls.set_balance(equipment_shop.balance()))
		lemonade_stand.sales_changed.connect(_on_sales_changed)
		add_child(saves)
		saves.setup.call_deferred(self)
		controls.update_sales(lemonade_stand.available_cups, lemonade_stand.total_sold, lemonade_stand.balance, 0)
	held_lemon.scale = Vector3.ONE * LemonMountain.FRUIT_SCALE
	aim.add_exception(self)
	if lemon_mountain:
		# The walk-blocking cylinder is wider and shorter than the visible pile.
		aim.add_exception(lemon_mountain)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_equipment_purchased(id: StringName, unit: StringName) -> void:
	controls.set_balance(equipment_shop.balance())
	if deliveries.bodies.has(unit):
		equipment_shop.apply_automation(deliveries.bodies[unit],unit)
	if deliveries.tables.has(unit) and equipment_shop.unit_type(unit) == &"press":
		equipment_shop.apply_press_upgrades(deliveries.tables[unit])
	for entry in equipment_shop.entries:
		if entry.id == id and entry.machine.is_empty():
			deliveries.deliver(entry, unit)


func create_gear(id: StringName) -> void:
	var body := StaticBody3D.new()
	body.name = String(id)
	var collider := CollisionShape3D.new()
	if id == CART_ID:
		cart.setup(lemon_mountain.fruit_mesh)
		collider.shape = cart.shape
		collider.position.y = 0.5
	else:
		bucket.setup(lemon_mountain.fruit_mesh)
		var cylinder := CylinderShape3D.new()
		cylinder.radius = 0.27
		cylinder.height = 0.43
		collider.shape = cylinder
		collider.position.y = 0.225
	body.collision_mask = 0
	body.add_child(collider)
	get_parent().add_child(body)
	_gear[id] = body
	var spot := Vector3(-2.32 if id == CART_ID else -4.42, 0.02, -19.1)
	_park(id, Transform3D(Basis.IDENTITY, spot), 0)


func _park(id: StringName, pose: Transform3D, amount: int) -> void:
	var body := _gear[id]
	body.global_transform = pose
	body.collision_layer = 1
	body.show()
	_stored[id] = amount
	if id == CART_ID:
		cart.disabled = true
		cart.model.reparent(body, false)
		cart.model.position = Vector3.ZERO
	else:
		bucket.reparent(body, false)
		bucket.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.24), Vector3.UP * 0.293)
		bucket.show()


func _take_equipment(id: StringName) -> void:
	if _carrier != HANDS or lemon_count > 0 or carried_drink or not is_on_floor():
		controls.feedback("Stand on the ground with empty hands")
		return
	_equip(id, 0.0)


func _equip(id: StringName, steering: float) -> void:
	var body := _gear[id]
	if id == CART_ID:
		if not cart.try_steer(steering, body.get_rid()):
			controls.feedback("Step back for cart space")
			return
		cart.model.reparent(cart, false)
		cart.model.position = Vector3.DOWN * 0.5
		cart.disabled = false
		cart.show()
	else:
		bucket.reparent(camera, false)
		bucket.transform = _bucket_pose
		bucket._layout()
	body.hide()
	body.collision_layer = 0
	_carrier = id
	_set_carried(_stored[id])
	_stored.erase(id)


func _drop_equipment() -> void:
	if _carrier == HANDS:
		return
	var pose := cart.global_transform if _carrier == CART_ID else global_transform.translated_local(Vector3.FORWARD * 0.79)
	var space := get_world_3d().direct_space_state
	var floor_ray := PhysicsRayQueryParameters3D.create(pose.origin + Vector3.UP * 0.19,
			pose.origin + Vector3.DOWN * 0.7, 1, [get_rid()])
	var floor_hit := space.intersect_ray(floor_ray)
	if not is_on_floor() or floor_hit.is_empty() or absf(floor_hit.position.y) > 0.08:
		controls.feedback("Drop on clear ground")
		return
	pose.origin.y = floor_hit.position.y
	var collider := _gear[_carrier].get_child(0) as CollisionShape3D
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = collider.shape
	query.transform = pose * collider.transform
	query.exclude = [get_rid()]
	if not space.intersect_shape(query, 1).is_empty():
		controls.feedback("Make room to drop")
		return
	_park(_carrier, pose, lemon_count)
	_carrier = HANDS
	_set_carried(0)


func _request_drop() -> void:
	_drop_pending = true


func _request_jump() -> void:
	if is_on_floor() and not controls.unlocks.is_open():
		_jump_pending = true


func _capacity() -> int:
	if _carrier == CART_ID:
		return cart_capacity
	return bucket_capacity if _carrier == BUCKET_ID else 1


func _check_unlocks() -> void:
	var sold := lemonade_stand.total_sold if lemonade_stand else 0
	unlock_manager.update_progress(progression.level, sold)
	controls.unlocks.show_totals(progression.level, sold)


func _on_sales_changed(available: int, sold: int, balance: int, payment: int) -> void:
	# Stocking also updates the counter but carries no payment.
	var earned := 0
	if payment > 0:
		if sold != lemonade_stand.total_sold or not progression.reward_sale(sold):
			return
		earned = progression.xp_per_sale
		controls.update_progress(progression)
		_check_unlocks()
	controls.update_sales(available, sold, balance, payment, earned)


func _unhandled_input(event: InputEvent) -> void:
	if controls.unlocks.is_open() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		_aux_pending = true
	elif deliveries.preview and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_request_interaction()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_request_drop()
	elif event.is_action_pressed("jump"):
		_request_jump()
	elif event.is_action_pressed("interact"):
		_request_interaction()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
		_request_drop()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.screen_relative * MOUSE_SENSITIVITY * mouse_scale)


func _look(delta_angles: Vector2) -> void:
	# Keep the cart stationary during free look. Steer in physics time.
	if _carrier == CART_ID:
		cart.transform = cart.transform.rotated(Vector3.UP, delta_angles.x)
	rotation.y -= delta_angles.x
	camera.rotation.x = clampf(camera.rotation.x - delta_angles.y, -PITCH_LIMIT, PITCH_LIMIT)


func _physics_process(delta: float) -> void:
	if _drop_pending or _aux_pending or _pending_presses:
		saves.request_save()
	if _drop_pending:
		_drop_pending = false
		if not controls.unlocks.is_open():
			if deliveries.held:
				deliveries.drop()
			elif _carrier == HANDS and lemon_count:
				_drop_lemon()
			else:
				_drop_equipment()
	if _aux_pending:
		_aux_pending = false
		if not controls.unlocks.is_open():
			deliveries.open_or_rotate()
	if _carrier == CART_ID:
		cart.follow_view(delta)
	_update_interaction(delta)
	if _jump_pending and is_on_floor() and velocity.y <= 0.0 and not controls.unlocks.is_open():
		velocity.y = 3.1
	_jump_pending = false
	if not is_on_floor():
		velocity += get_gravity() * delta

	var movement := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if controls.unlocks.is_open():
		movement = Vector2.ZERO
	elif controls.movement != Vector2.ZERO:
		movement = controls.movement
	var direction := basis * Vector3(movement.x, 0.0, movement.y)
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	move_and_slide()


func _cancel_interaction() -> void:
	_hold_target = null
	_pending_presses = 0


func _request_interaction() -> void:
	# Keep rapid taps distinct. Never turn a held key into repeated actions.
	_pending_presses += 1


func _free_hands() -> bool:
	return _carrier == HANDS and lemon_count == 0 and not carried_drink and not deliveries.held and not jar_owner


func _update_interaction(delta: float) -> void:
	if controls.unlocks.is_open():
		_pending_presses = 0
		return
	if deliveries.preview:
		deliveries.update_preview()
		if deliveries.preview is Deliveries.Tank:
			controls.set_action("ATTACH" if deliveries.valid else "ALIGN PORT")
		else:
			controls.set_action("PLACE" if deliveries.valid else "BLOCKED")
		controls.set_in_reach(deliveries.valid)
		controls.hide_table_counts()
		if _pending_presses:
			deliveries.confirm()
		_pending_presses = 0
		return
	var near_pile := lemon_mountain != null and global_position.distance_to(
		lemon_mountain.global_position) <= lemon_mountain.base_radius + HAND_REACH
	aim.force_raycast_update()
	var hit: Object = aim.get_collider()
	var on_pile := near_pile and not carried_drink and not jar_owner and not deliveries.held and hit == lemon_mountain.collection_target
	var in_reach := hit != null and (
		aim.get_collision_point().distance_to(camera.global_position) <= HAND_REACH
	)
	var action := _action_for(hit) if in_reach else ""
	# Defer a tap on packable equipment until release, so a hold never also operates it.
	var can_pack := in_reach and (hit.has_meta("equipment") or hit.has_meta("jar")) and _free_hands()
	if _hold_target and (_hold_target != hit or not can_pack):
		_hold_target = null
	if can_pack and _pending_presses:
		_hold_target = hit
		_hold_time = 0
		_pending_presses = 0
	if _hold_target:
		if Input.is_action_pressed("interact") or controls.interacting():
			_hold_time += delta
			action = "PACK %d%%" % mini(100, int(_hold_time * 100))
			if _hold_time >= 1:
				deliveries.pack(hit.get_meta("jar") if hit.has_meta("jar") else hit.get_meta("equipment"))
				_hold_target = null
				action = ""
		else:
			_hold_target = null
			_pending_presses = 1
	# Resolve the target once, so a burst of taps never loads and squeezes together.
	if _pending_presses > 0:
		if on_pile:
			var collected := lemon_mountain.take(mini(_pending_presses, _capacity() - lemon_count))
			if collected > 0:
				_set_carried(lemon_count + collected)
		elif not action.is_empty():
			_interact(action)
			saves.request_save()
			action = ""
		_pending_presses = 0

	var full := on_pile and lemon_count >= _capacity()
	if on_pile:
		action = "COLLECT" if lemon_mountain.remaining else "PILE EMPTY"
	if full:
		action = "HANDS FULL" if _carrier == HANDS else ("CART FULL" if _carrier == CART_ID else "BUCKET FULL")
	controls.set_in_reach(not action.ends_with(" FULL") and not action.is_empty() and action != "RESTOCK")
	controls.set_action(action)
	controls.pack_hint(can_pack and not deliveries.held)
	var station := _station(hit) if in_reach else null
	if jar_owner:
		station = jar_owner.get_parent() as PreparationTable
	if not station:
		var nearest := TABLE_HINT_RANGE * TABLE_HINT_RANGE
		for id in deliveries.tables:
			var candidate: PreparationTable = deliveries.tables[id]
			if not candidate.visible:
				continue
			var distance := global_position.distance_squared_to(candidate.global_position)
			if distance < nearest:
				station = candidate
				nearest = distance
	if station:
		controls.show_table_counts(station, lemon_count > 0)
	else:
		controls.hide_table_counts()


func _station(hit: Object) -> PreparationTable:
	return deliveries.tables.get(hit.get_meta("station")) if hit and hit.has_meta("station") else null


func _action_for(hit: Object) -> String:
	if hit is Deliveries.Collector:
		if _free_hands():
			return "STOP PICKUP" if hit.enabled else "START PICKUP"
		return ""
	if hit is Deliveries.Tank:
		return "HOLD TO PACK" if _free_hands() else ""
	if hit is Automatic:
		var box := deliveries.held
		if box and box.opened and box.quantity and box.item.supply:
			return "STOCK +1" if hit.empty_count < hit.MAX_STOCK else "STACK FULL"
		if lemon_count:
			if hit is Deliveries.Hopper:
				return "HOPPER FULL" if hit.queued >= hit.input_limit else "FEED LEMON"
			if not hit.has_room():
				return "TANK FULL"
			return "PRESSING" if hit.processing else "FEED LEMON"
		if hit is Deliveries.Hopper and _free_hands() and hit.rack.filled_count > 0 and not hit.rack.pouring:
			if hit.rack.filled_count >= hit.rack.finished_capacity or hit.to_local(aim.get_collision_point()).y >= 0.8:
				return "TAKE GLASS"
		return "FILL GLASS" if _free_hands() else ""
	if hit is Belt:
		if lemon_count and hit.accepts(&"lemon"):
			return "LOAD LEMON"
		if _free_hands():
			if hit.to_local(aim.get_collision_point()).z > -hit.length * 0.32 and hit.loaded and hit.kind == &"lemon":
				return "TAKE LEMON"
			return "STOP BELT" if hit.enabled else "START BELT"
		return ""
	var table := _station(hit)
	if deliveries.held:
		if hit == deliveries.bin:
			return "DISCARD" if deliveries.held.quantity == 0 else "NOT EMPTY"
		if table and deliveries.held.quantity and deliveries.held.item.supply and deliveries.held.opened:
			return "STOCK +1" if table.cups.empty_count < table.cups.MAX_STOCK else "STACK FULL"
		return ""
	if hit is Box:
		return "PICK BOX" if _free_hands() else ""
	if hit.has_meta("loose_lemon"):
		return "PICK UP LEMON" if _free_hands() else ""
	if jar_owner and (not table or table.juicer != jar_owner):
		return ""
	if hit == _shop_sign:
		return "SHOP"
	if lemonade_stand and hit == lemonade_stand.sales_target:
		return "STOCK" if carried_drink and lemonade_stand.has_space() else ""
	if carried_drink:
		return ""
	if _free_hands():
		if hit == _gear.get(BUCKET_ID):
			return "BUCKET"
		if hit == _gear.get(CART_ID):
			return "PUSH CART"
	if not table:
		return ""
	var cups := table.cups
	var press := table.juicer
	var at_press := hit == press or hit.has_meta("jar") or hit == table
	if cups.pouring:
		return ""
	if (hit == cups or (hit == cups.jar_target and not cups.cup_ready)) and (_free_hands() or jar_owner):
		if cups.cup_ready or cups.on_pad:
			return ""
		return "TAKE GLASS" if cups.empty_count else "RESTOCK"
	if jar_owner:
		if at_press:
			return "RETURN JAR"
		if hit == cups.jar_target and cups.cup_ready:
			return "POUR" if press.jar_units >= table.units_per_cup else "LOW JUICE"
		return ""
	if table.cut_target and hit == table.cut_target:
		if lemon_count:
			return "BOARD FULL" if table.whole_count else "PLACE ON BOARD"
		if not _free_hands():
			return ""
		if table.whole_count:
			return "CUT" if table.half_count + 2 <= table.half_capacity else "HALVES FULL"
		return "TO BOARD" if table.stored_count else ""
	if hit == table.holding_target and table.cut_target and table.stored_count and _free_hands():
		return "BOARD FULL" if table.whole_count else "TO BOARD"
	if hit == table.holding_target and lemon_count:
		if table.stored_count >= table.holding_capacity:
			return "TRAY FULL"
		return "PLACE LEMON" if _carrier == HANDS else "UNLOAD"
	if not _free_hands():
		return ""
	if hit == cups.drink_target and cups.filled_count:
		return "CARRY"
	if at_press and not press.busy():
		if hit.has_meta("jar") and press.jar_units:
			return "TAKE JAR"
		var amount := table.next_yield()
		if amount and press.can_squeeze(amount):
			return "SQUEEZE"
		return "TAKE JAR" if press.jar_units else "HOLD TO PACK"
	return ""


func _interact(action: String) -> void:
	var hit := aim.get_collider()
	var table := _station(hit)
	match action:
		"TAKE GLASS":
			if hit is Deliveries.Hopper and _free_hands():
				_set_drink(hit.rack.take_drink())
			elif table:
				table.cups.take_cup()
		"FILL GLASS":
			hit.fill(self)
		"FEED LEMON", "LOAD LEMON":
			if lemon_count and hit.receive(&"lemon"):
				_set_carried(lemon_count - 1)
		"TAKE LEMON":
			if _free_hands() and hit.loaded and hit.kind == &"lemon":
				hit.unload()
				_set_carried(1)
		"STOP PICKUP", "START PICKUP":
			hit.enabled = not hit.enabled
			hit.refresh()
		"STOP BELT", "START BELT":
			hit.enabled = not hit.enabled
		"PICK UP LEMON":
			if _free_hands() and hit in dropped:
				dropped.erase(hit)
				hit.collision_layer = 0
				hit.queue_free()
				_set_carried(1)
		"PICK BOX":
			deliveries.carry(hit)
		"DISCARD", "NOT EMPTY":
			deliveries.dispose()
		"STOCK +1":
			deliveries.stock(hit if hit is Automatic else table)
		"TAKE JAR":
			_hold_jar(table.juicer)
			controls.feedback("Pour into a glass on the pad")
		"RETURN JAR":
			jar_owner.jar.reparent(jar_owner,false)
			jar_owner.jar.transform = Transform3D(Basis.IDENTITY,Vector3(0.475,0,0))
			jar_owner.detached = false
			jar_owner = null
		"LOW JUICE":
			controls.feedback("Return the jar and squeeze another lemon")
		"POUR":
			table.cups.fill(jar_owner,table.units_per_cup)
		"BUCKET":
			_take_equipment(BUCKET_ID)
		"PUSH CART":
			_take_equipment(CART_ID)
		"RESTOCK":
			controls.feedback("Buy glasses at the garage workbench")
		"SHOP":
			controls.open_shop()
		"CARRY":
			if not carried_drink:
				_set_drink(table.cups.take_drink())
		"STOCK":
			if carried_drink and lemonade_stand.stock_drink(carried_drink):
				_set_drink(null)
		"PLACE LEMON", "UNLOAD":
			var accepted := table.store_lemons(lemon_mountain.fruit_mesh, lemon_count)
			_set_carried(lemon_count - accepted)
		"PLACE ON BOARD":
			if lemon_count and table.place_on_board(lemon_mountain.fruit_mesh):
				_set_carried(lemon_count - 1)
		"TO BOARD":
			table.move_to_board()
		"CUT":
			table.cut_lemon()
		"SQUEEZE":
			table.squeeze()


func _drop_lemon() -> void:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _lemon_shape
	query.collision_mask = 3
	var from := global_position + Vector3.UP * 0.21
	# Try angled releases too when facing the pile.
	for angle: float in [0.0, 0.58, -0.58, 1.38, -1.38]:
		var point := global_transform * Vector3(0, 0.21, -0.82).rotated(Vector3.UP, angle)
		var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			point, point + Vector3.DOWN * 0.4, 1, [get_rid()]))
		if not is_on_floor() or floor_hit.is_empty() or absf(floor_hit.position.y) > 0.08:
			continue
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, point, 1, [get_rid()])).is_empty():
			continue
		query.transform = Transform3D(Basis.IDENTITY, floor_hit.position + Vector3.UP * 0.17)
		if not space.intersect_shape(query, 1).is_empty():
			continue
		spawn_lemon(floor_hit.position + Vector3.UP * 0.106, true)
		_set_carried(0)
		return
	controls.feedback("Find clear ground to drop the lemon")


func spawn_lemon(at: Vector3, falling := false) -> void:
	var fruit := StaticBody3D.new()
	fruit.set_meta("loose_lemon", true)
	fruit.collision_layer = 2
	fruit.collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.shape = _lemon_shape
	fruit.add_child(collider)
	var model := MeshInstance3D.new()
	model.mesh = lemon_mountain.fruit_mesh
	# Single instances need the rind tint normally supplied by the pile MultiMesh.
	model.material_override = held_lemon.material_override
	model.scale = Vector3.ONE * LemonMountain.FRUIT_SCALE
	model.rotation.z = PI / 2
	fruit.add_child(model)
	get_parent().add_child(fruit)
	fruit.global_position = at
	dropped.append(fruit)
	if falling:
		# Only animate the mesh. Saving mid-drop records the safe landing point.
		model.position.y = 0.74
		var fall := model.create_tween()
		fall.tween_property(model, "position:y", 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(model, "position:y", 0.045, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fall.tween_property(model, "position:y", 0.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _hold_jar(press: Press) -> void:
	jar_owner = press
	press.detached = true
	press.jar.reparent(camera, false)
	press.jar.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.62), Vector3(0.18,-0.33,-0.57))


func _set_drink(drink: CupStation.FilledCup) -> void:
	carried_drink = drink
	held_drink.mesh = drink.mesh if drink else null
	held_drink.visible = drink != null
	_update_held_items()
	controls.set_carrying_drink(drink != null)


func _set_carried(amount: int) -> void:
	lemon_count = amount
	if _carrier == CART_ID:
		cart.set_contents(amount, cart_capacity)
		controls.show_carrier("CART", amount, cart_capacity)
	elif _carrier == BUCKET_ID:
		bucket.set_contents(mini(amount, bucket_capacity), bucket_capacity)
		controls.show_carrier("BUCKET", amount, bucket_capacity)
	else:
		if amount > 0 and not held_lemon.mesh:
			held_lemon.mesh = lemon_mountain.fruit_mesh
			held_leaf.mesh = lemon_mountain.leaf_mesh
		controls.show_carrier("", 0, 0)
		controls.package_controls(amount > 0, false, false)
	_update_held_items()


func _update_held_items() -> void:
	if _carrier == BUCKET_ID:
		bucket.show()
	held_lemon.visible = not carried_drink and _carrier == HANDS and lemon_count > 0
