extends Control

signal aux_requested
signal drop_requested
signal jump_requested
signal interaction_canceled
signal interact_requested
signal look_requested(delta_angles: Vector2)

const Unlocks := preload("res://ui/unlocks.gd")
const PlayerProgression := preload("res://scripts/player/player_progression.gd")
const PreparationTable := preload("res://scripts/environment/preparation_table.gd")
const DEAD_ZONE := 0.12
const SWIPE_RADIANS := PI

var movement := Vector2.ZERO
var _action := ""
var _last_counts := Vector4i.ZERO
var _last_board := Vector2i.ZERO
var _last_stock := Vector4i.ZERO
var _last_carrying := false
var _last_table: PreparationTable
var _jar_capacity := 0
var _storage := Vector3i(-1, -1, -1)
var _carrying_drink := false
var _in_reach := false
var _interact_index := -1
var _stick_index := -1
var _look_index := -1
var _radius := 0.0
var _center := Vector2.ZERO
var _knob := Vector2.ZERO


@onready var unlocks: Unlocks = $Unlocks
@onready var _level: Label = $Experience/Rows/Stats/Level
@onready var _xp: Label = $Experience/Rows/Stats/XP
@onready var _bar: ProgressBar = $Experience/Rows/Progress
@onready var _level_up: Label = $LevelUp
@onready var _money: Label = $Sales/Rows/Money
@onready var _stock: Label = $Sales/Rows/Stock
@onready var _message: Label = $Message
@onready var _receipt: Timer = $Receipt
@onready var _table_info: PanelContainer = $TableInfo
@onready var _totals: Label = $TableInfo/Rows/Totals
@onready var _jar: Label = $TableInfo/Rows/Jar
@onready var _hint: Label = $TableInfo/Rows/Hint
@onready var _interact: Label = $Interact
@onready var _count: Label = $Counter/Row/Count


func _ready() -> void:
	_interact.hide()
	$Jump.text = "JUMP" if OS.has_feature("mobile") else "[Space] Jump"
	_receipt.timeout.connect(_show_delivery_hint)
	_receipt.timeout.connect(_level_up.hide)
	resized.connect(_layout)
	_layout()


func interacting() -> bool:
	return _interact_index >= 0


func pack_hint(active: bool) -> void:
	$PackHint.visible = active


func package_controls(active: bool, placing: bool, can_open: bool) -> void:
	$Switch.visible = active
	$Switch.text = ("" if OS.has_feature("mobile") else "[Q] ") + ("Cancel" if placing else "Drop")
	$Aux.visible = can_open
	$Aux.text = ("" if OS.has_feature("mobile") else "[R] ") + ("Rotate" if placing else "Open")


func show_carrier(label: String, value: int, capacity: int) -> void:
	$Counter.visible = not label.is_empty()
	$Switch.visible = $Counter.visible
	if $Counter.visible:
		$Counter/Row/Title.text = label
		_count.text = "%d / %d" % [value, capacity]
		$Switch.text = "DROP" if OS.has_feature("mobile") else "[Q]  DROP"


func feedback(message: String) -> void:
	_message.text = message
	_message.show()
	_receipt.start()


func update_progress(progress: PlayerProgression) -> void:
	_level.text = "LEVEL %d" % progress.level
	_xp.text = "%d / %d XP" % [progress.current_xp, progress.required_xp]
	_bar.max_value = progress.required_xp
	_bar.value = progress.current_xp


func show_level_up(previous_level: int, new_level: int) -> void:
	_level_up.text = "LEVEL UP!  %d to %d" % [previous_level, new_level]
	_level_up.show()


func set_balance(balance: int) -> void:
	_money.text = "%d COINS" % balance if balance != 1 else "1 COIN"


func update_sales(available: int, sold: int, balance: int, payment: int, earned_xp := 0) -> void:
	set_balance(balance)
	_stock.text = "For sale  %d     Sold  %d" % [available, sold]
	if payment > 0:
		_message.text = "Lemonade sold!   +%d %s" % [payment, "coin" if payment == 1 else "coins"]
		if earned_xp > 0:
			_message.text += "   +%d XP" % earned_xp
		_message.show()
		_receipt.start()


func set_carrying_drink(carrying: bool) -> void:
	_carrying_drink = carrying
	if _receipt.is_stopped():
		_show_delivery_hint()


func _show_delivery_hint() -> void:
	_message.visible = _carrying_drink
	_message.text = "Aim at the stand's teal mat"


func set_action(action: String) -> void:
	if action != _action:
		_interact.visible = not action.is_empty()
		_action = action
		_interact.text = action if OS.has_feature("mobile") or action.ends_with(" FULL") or action == "RESTOCK" else "[E]  " + action


func show_table_counts(table: PreparationTable, carrying: bool) -> void:
	var active := table.juicer
	var cups := table.cups
	var counts := Vector4i(table.pending_units, int(active.detached), int(active.busy()) + 2 * int(cups.on_pad), active.jar_units)
	var stock := Vector4i(cups.empty_count, cups.filled_count, int(cups.cup_ready), int(cups.pouring))
	var storage := Vector3i(table.stored_count, table.holding_capacity, cups.finished_capacity)
	var board := Vector2i(table.whole_count, table.half_count)
	if (_table_info.visible and board == _last_board and _last_table == table and _jar_capacity == active.capacity_units and _storage == storage and counts == _last_counts
			and stock == _last_stock and carrying == _last_carrying):
		return
	_last_table = table
	_jar_capacity = active.capacity_units
	_storage = storage
	_table_info.show()
	_last_counts = counts
	_last_stock = stock
	_last_board = board
	_last_carrying = carrying
	_totals.text = "%s    Tray %d/%d" % [table.get_node("Sign").text, table.stored_count, table.holding_capacity]
	if table.cut_target:
		_totals.text = "Tray %d/%d   Board %d/1   Halves %d/%d" % [table.stored_count, table.holding_capacity, table.whole_count, table.half_count, table.half_capacity]
	_jar.text = "Juice %s/%d glasses   Empty %d   Ready %d/%d" % [
		String.num(float(active.jar_units) / table.units_per_cup, 2), roundi(float(active.capacity_units) / table.units_per_cup),
		cups.empty_count, cups.filled_count, cups.finished_capacity]
	if cups.pouring:
		_hint.text = "Pouring lemonade"
	elif active.detached:
		if cups.on_pad or active.jar_units < table.units_per_cup or cups.empty_count == 0:
			_hint.text = "Return the jar to its table"
		elif not cups.cup_ready:
			_hint.text = "Take an empty glass from the stack"
		else:
			_hint.text = "Aim at the glass on the pad to pour"
	elif cups.on_pad:
		_hint.text = "Ready rack full. Take a glass from the rack."
	elif active.busy():
		_hint.text = "Squeezing juice"
	elif carrying:
		_hint.text = "Place a lemon on the board or in the tray" if table.cut_target and not table.whole_count else "Place lemons in the tray"
	elif cups.is_full():
		_hint.text = "Take a ready glass to the stand"
	elif active.jar_units >= table.units_per_cup:
		_hint.text = "Pick up the jar to pour" if cups.cup_ready else "Take an empty glass and pick up the jar"
		if not cups.empty_count:
			_hint.text = "Stock empty glasses from a delivery box"
	elif table.next_yield():
		_hint.text = "Aim at the cone to squeeze" if active.hand_model else "Aim at the lever to squeeze"
	elif table.whole_count:
		_hint.text = "Aim at the board to cut the lemon"
	elif table.cut_target and table.stored_count:
		_hint.text = "Move a lemon from the tray to the board"
	elif cups.filled_count:
		_hint.text = "Take a ready glass to the stand"
	else:
		_hint.text = "Bring a lemon to the tray"


func hide_table_counts() -> void:
	_table_info.hide()


func set_in_reach(available: bool) -> void:
	if available == _in_reach:
		return
	_in_reach = available
	queue_redraw()


func _layout() -> void:
	var short_side := minf(size.x, size.y)
	_radius = short_side * 0.125
	var inset := short_side * 0.205
	_center = Vector2(inset, size.y - inset)
	_reset_touches()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_reset_touches()


func _reset_touches() -> void:
	if _interact_index >= 0:
		interaction_canceled.emit()
	_interact_index = -1
	if is_node_ready():
		_interact.self_modulate = Color.WHITE
	_look_index = -1
	_stick_index = -1
	_knob = Vector2.ZERO
	movement = Vector2.ZERO
	queue_redraw()


func open_shop() -> void:
	_reset_touches()
	unlocks.show_panel(true, true)


func _input(event: InputEvent) -> void:
	if unlocks.handle_input(event):
		_reset_touches()
		get_viewport().set_input_as_handled()
		return
	if unlocks.is_open():
		return
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			if event.index == _interact_index:
				if event.canceled:
					interaction_canceled.emit()
				_interact_index = -1
				_interact.self_modulate = Color.WHITE
			elif event.index == _stick_index:
				_stick_index = -1
				_update_stick(_center)
			elif event.index == _look_index:
				_look_index = -1
		elif $Aux.visible and $Aux.get_rect().has_point(event.position):
			aux_requested.emit()
		elif $Jump.get_rect().has_point(event.position):
			jump_requested.emit()
		elif $Switch.visible and $Switch.get_rect().has_point(event.position):
			drop_requested.emit()
		elif _interact.visible and _interact.get_rect().has_point(event.position):
			if _interact_index == -1:
				_interact_index = event.index
				_interact.self_modulate = Color(0.83, 0.83, 0.83)
				interact_requested.emit()
		elif event.position.x >= size.x * 0.5 and _look_index == -1:
			_look_index = event.index
		elif _stick_index == -1 and event.position.distance_to(_center) <= _radius * 1.2:
			_stick_index = event.index
			_update_stick(event.position)
	elif event is InputEventScreenDrag:
		# Ownership stays with the finger that started each gesture.
		if event.index == _stick_index:
			_update_stick(event.position)
		elif event.index == _look_index:
			look_requested.emit(event.relative * (SWIPE_RADIANS / size.y))


func _update_stick(point: Vector2) -> void:
	_knob = ((point - _center) / (_radius * 0.7)).limit_length()
	var strength := maxf(0.0, (_knob.length() - DEAD_ZONE) / (1.0 - DEAD_ZONE))
	movement = _knob.normalized() * strength
	queue_redraw()


func _draw() -> void:
	var aim := size * 0.5
	draw_circle(aim, 5, Color(0.02, 0.1, 0.1, 0.68), true, -1, true)
	draw_circle(aim, 3, Color.WHITE, true, -1, true)
	if _in_reach:
		draw_arc(aim, 12, 0, TAU, 24, Color("#103d38"), 5, true)
		draw_arc(aim, 12, 0, TAU, 24, Color("#ffe438"), 3, true)

	var rim := Color(1, 1, 1, 0.65)
	var line := _radius * 0.025
	draw_circle(_center, _radius, Color(0.03, 0.12, 0.17, 0.32), true, -1.0, true)
	draw_arc(_center, _radius, 0, TAU, 64, rim, line, true)
	for axis in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]:
		var tip: Vector2 = _center + axis * _radius * 0.84
		var base: Vector2 = tip - axis * _radius * 0.09
		var wing: Vector2 = axis.orthogonal() * _radius * 0.10
		draw_polyline(PackedVector2Array([base - wing, tip, base + wing]), rim, line * 1.5, true)
	var thumb := _center + _knob * _radius * 0.65
	draw_circle(thumb, _radius * 0.34, Color(1, 1, 1, 0.78), true, -1.0, true)
