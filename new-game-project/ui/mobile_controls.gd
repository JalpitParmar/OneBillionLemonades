extends Control

signal interact_requested
signal look_requested(delta_angles: Vector2)

const PlayerProgression := preload("res://scripts/player/player_progression.gd")
const PreparationTable := preload("res://scripts/environment/preparation_table.gd")
const DEAD_ZONE := 0.12
const SWIPE_RADIANS := PI

var movement := Vector2.ZERO
var _action := ""
var _last_counts := Vector4i.ZERO
var _last_stock := Vector4i.ZERO
var _last_carrying := false
var _carrying_drink := false
var _last_loaded := false
var _in_reach := false
var _interact_index := -1
var _stick_index := -1
var _look_index := -1
var _radius := 0.0
var _center := Vector2.ZERO
var _knob := Vector2.ZERO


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
	set_action("INTERACT")
	_receipt.timeout.connect(_show_delivery_hint)
	_receipt.timeout.connect(_level_up.hide)
	resized.connect(_layout)
	_layout()


func set_lemon_count(value: int) -> void:
	_count.text = str(value)


func update_progress(progress: PlayerProgression) -> void:
	_level.text = "LEVEL %d" % progress.level
	_xp.text = "%d / %d XP" % [progress.current_xp, progress.required_xp]
	_bar.max_value = progress.required_xp
	_bar.value = progress.current_xp


func show_level_up(previous_level: int, new_level: int) -> void:
	_level_up.text = "LEVEL UP!    %d → %d" % [previous_level, new_level]
	_level_up.show()


func update_sales(available: int, sold: int, balance: int, payment: int, earned_xp := 0) -> void:
	_money.text = "%d COINS" % balance if balance != 1 else "1 COIN"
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
		_action = action
		_interact.text = action if OS.has_feature("mobile") else "[E]  " + action


func show_table_counts(table: PreparationTable, carrying: bool) -> void:
	var loaded := table.juicer.loaded
	var juice := table.juicer.jar_units
	var cups := table.cups
	var counts := Vector4i(table.whole_count, table.half_count, table.squeezed_count, juice)
	var stock := Vector4i(cups.empty_count, cups.filled_count, int(cups.cup_ready), int(cups.pouring))
	if (_table_info.visible and counts == _last_counts and stock == _last_stock
			and loaded == _last_loaded and carrying == _last_carrying):
		return
	_table_info.show()
	_last_counts = counts
	_last_stock = stock
	_last_loaded = loaded
	_last_carrying = carrying
	_totals.text = "Whole  %d     Unsqueezed  %d     Squeezed  %d" % [
		table.whole_count, table.half_count, table.squeezed_count
	]
	_jar.text = "Jar  %d %s     Empty stack  %d     Filled  %d" % [
		juice, "unit" if juice == 1 else "units", cups.empty_count, cups.filled_count
	]
	if cups.pouring:
		_hint.text = "Pouring lemonade."
	elif cups.cup_ready and juice >= table.units_per_cup:
		_hint.text = "Cup ready. Aim at the jar to fill"
	elif loaded:
		_hint.text = "Half loaded. Aim at the press to squeeze"
	elif cups.cup_ready:
		_hint.text = "Cup ready. Fill when the jar reaches %d" % table.units_per_cup
	elif cups.filled_count > 0 and not _carrying_drink:
		_hint.text = "Aim at a yellow cup to carry it to the stand"
	elif juice >= table.units_per_cup and cups.empty_count > 0:
		_hint.text = "Aim at the teal stack to take a cup"
	elif table.half_count > 0:
		_hint.text = "Aim at a cut half to load the press"
	elif table.whole_count > 0:
		_hint.text = "Aim at whole fruit to cut, bare table to place more" if carrying else "Aim at a whole lemon to cut it"
	elif cups.empty_count == 0:
		_hint.text = "Empty cup stack depleted"
	else:
		_hint.text = "Aim at the table to place a lemon" if carrying else "Bring a lemon from the pile"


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
	_interact_index = -1
	if is_node_ready():
		_interact.self_modulate = Color.WHITE
	_look_index = -1
	_stick_index = -1
	_knob = Vector2.ZERO
	movement = Vector2.ZERO
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			if event.index == _interact_index:
				_interact_index = -1
				_interact.self_modulate = Color.WHITE
			elif event.index == _stick_index:
				_stick_index = -1
				_update_stick(_center)
			elif event.index == _look_index:
				_look_index = -1
		elif _interact.get_rect().has_point(event.position):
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
