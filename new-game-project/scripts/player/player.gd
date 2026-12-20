extends CharacterBody3D

const PlayerProgression := preload("res://scripts/player/player_progression.gd")
const MobileControls := preload("res://ui/mobile_controls.gd")
const LemonMountain := preload("res://scripts/environment/lemon_mountain.gd")
const PreparationTable := preload("res://scripts/environment/preparation_table.gd")
const CupStation := preload("res://scripts/environment/cup_station.gd")
const LemonadeStand := preload("res://scripts/environment/lemonade_stand.gd")
const TABLE_HINT_RANGE := 3.0
const HAND_REACH := 1.7
const WALK_SPEED := 5.0
const MOUSE_SENSITIVITY := 0.0025
const PITCH_LIMIT := deg_to_rad(85.0)

@export var lemon_mountain: LemonMountain
@export var preparation_table: PreparationTable
@export var lemonade_stand: LemonadeStand

var lemon_count := 0
# Only the finished tray can supply this slot. Empty cups stay at preparation.
var carried_drink: CupStation.FilledCup
var _pending_presses := 0

@onready var progression: PlayerProgression = $Progression
@onready var aim: RayCast3D = $Camera3D/Aim
@onready var held_lemon: MeshInstance3D = $Camera3D/HeldLemon
@onready var held_leaf: MeshInstance3D = $Camera3D/HeldLemon/Leaf
@onready var held_drink: MeshInstance3D = $Camera3D/HeldDrink
@onready var camera: Camera3D = $Camera3D
@onready var controls: MobileControls = $HUD/MobileControls


func _ready() -> void:
	controls.look_requested.connect(_look)
	controls.interact_requested.connect(_request_interaction)
	progression.leveled_up.connect(controls.show_level_up)
	controls.update_progress(progression)
	if lemonade_stand:
		lemonade_stand.sales_changed.connect(_on_sales_changed)
		controls.update_sales(lemonade_stand.available_cups, lemonade_stand.total_sold, lemonade_stand.balance, 0)
	aim.add_exception(self)
	if lemon_mountain:
		# The walk-blocking cylinder is wider and shorter than the visible pile.
		aim.add_exception(lemon_mountain)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_sales_changed(available: int, sold: int, balance: int, payment: int) -> void:
	# Stocking also updates the counter but carries no payment.
	var earned := 0
	if payment > 0:
		if sold != lemonade_stand.total_sold or not progression.reward_sale(sold):
			return
		earned = progression.xp_per_sale
		controls.update_progress(progression)
	controls.update_sales(available, sold, balance, payment, earned)


func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event.is_action_pressed("interact"):
		_request_interaction()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look(event.screen_relative * MOUSE_SENSITIVITY)


func _look(delta_angles: Vector2) -> void:
	rotate_y(-delta_angles.x)
	camera.rotation.x = clampf(camera.rotation.x - delta_angles.y, -PITCH_LIMIT, PITCH_LIMIT)


func _physics_process(delta: float) -> void:
	_update_interaction()
	if not is_on_floor():
		velocity += get_gravity() * delta

	var movement := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if controls.movement != Vector2.ZERO:
		movement = controls.movement
	var direction := basis * Vector3(movement.x, 0.0, movement.y)
	velocity.x = direction.x * WALK_SPEED
	velocity.z = direction.z * WALK_SPEED
	move_and_slide()


func _request_interaction() -> void:
	# Keep rapid taps distinct. Never turn a held key into repeated actions.
	_pending_presses += 1


func _update_interaction() -> void:
	var near_pile := lemon_mountain != null and global_position.distance_to(
		lemon_mountain.global_position) <= lemon_mountain.base_radius + HAND_REACH
	var near_table := preparation_table != null and global_position.distance_to(
		preparation_table.global_position) <= TABLE_HINT_RANGE
	var near_stand := lemonade_stand != null and global_position.distance_to(
		lemonade_stand.global_position) <= TABLE_HINT_RANGE
	var hit: Object = null
	if near_pile or near_table or near_stand:
		aim.force_raycast_update()
		hit = aim.get_collider()

	var on_pile := near_pile and hit == lemon_mountain.collection_target
	var in_reach := hit != null and (
		aim.get_collision_point().distance_to(camera.global_position) <= HAND_REACH
	)
	var action := _action_for(hit) if in_reach else ""
	# Resolve the target once, so a burst of taps never loads and squeezes together.
	if _pending_presses > 0:
		if on_pile:
			_set_carried(lemon_count + _pending_presses)
		elif not action.is_empty():
			_interact(action)
			action = _action_for(hit)
		_pending_presses = 0

	controls.set_in_reach(on_pile or not action.is_empty())
	controls.set_action("INTERACT" if action.is_empty() else action)
	if near_table:
		controls.show_table_counts(preparation_table, lemon_count > 0)
	else:
		controls.hide_table_counts()


func _action_for(hit: Object) -> String:
	if lemonade_stand and hit == lemonade_stand.sales_target:
		return "STOCK" if carried_drink and lemonade_stand.has_space() else ""
	if not preparation_table:
		return ""
	var cups := preparation_table.cups
	if hit == cups.drink_target:
		return "CARRY" if not carried_drink and cups.filled_count > 0 and not cups.pouring else ""
	return preparation_table.action_for(hit, lemon_count > 0)


func _interact(action: String) -> void:
	match action:
		"CARRY":
			if not carried_drink:
				_set_drink(preparation_table.cups.take_drink())
		"STOCK":
			if carried_drink and lemonade_stand.stock_drink(carried_drink):
				_set_drink(null)
		"PLACE":
			var amount := mini(lemon_count, _pending_presses)
			for i in amount:
				preparation_table.place_lemon(held_lemon.mesh)
			_set_carried(lemon_count - amount)
		"CUT":
			for i in mini(_pending_presses, preparation_table.whole_count):
				preparation_table.cut_lemon()
		"LOAD":
			preparation_table.load_half(aim.get_collider_shape())
		"TAKE CUP":
			preparation_table.cups.take_cup()
		"FILL":
			preparation_table.cups.fill(preparation_table.juicer, preparation_table.units_per_cup)
		"SQUEEZE":
			preparation_table.squeeze()


func _set_drink(drink: CupStation.FilledCup) -> void:
	carried_drink = drink
	held_drink.mesh = drink.mesh if drink else null
	held_drink.visible = drink != null
	held_lemon.visible = lemon_count > 0 and drink == null
	controls.set_carrying_drink(drink != null)


func _set_carried(amount: int) -> void:
	if amount > 0 and not held_lemon.mesh:
		held_lemon.mesh = lemon_mountain.fruit_mesh
		held_leaf.mesh = lemon_mountain.leaf_mesh
	lemon_count = amount
	held_lemon.visible = amount > 0 and not carried_drink
	controls.set_lemon_count(amount)
