extends Control

const EquipmentShop := preload("res://scripts/player/equipment_shop.gd")
const ShopPanel := preload("res://ui/equipment_shop.gd")
const UnlockManager := preload("res://scripts/player/unlock_manager.gd")
const Entry := preload("res://scripts/player/unlock_entry.gd")
var _restore_capture := false
@onready var _shop: ShopPanel = $Overlay/Shop
@onready var _overlay: Control = $Overlay


func setup(manager: UnlockManager, equipment: EquipmentShop) -> void:
	_shop.setup(equipment)
	manager.unlocked.connect(_shop.on_unlock)


func show_totals(_level: int, _sold: int) -> void:
	_shop.refresh()


func is_open() -> bool:
	return _overlay.visible


func show_panel(open: bool, shop := false) -> void:
	var was_open := is_open()
	_overlay.visible = open
	_shop.visible = open
	if open:
		_shop.select_tab(1 if shop else 0)
	if was_open == open:
		return
	if not OS.has_feature("mobile"):
		if is_open():
			_restore_capture = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif _restore_capture:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func handle_input(event: InputEvent) -> bool:
	if not is_open():
		return false
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			show_panel(false)
			return true
		return _shop.handle_key(event.keycode)
	var point: Vector2
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		point = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			return false
		point = event.position
	else:
		return false
	if _shop.close_button.get_global_rect().has_point(point):
		show_panel(false)
		return true
	return _shop.handle_press(point)
