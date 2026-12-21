extends Node
## Single local slot. Research time advances during gameplay only.
const VERSION := 10
var fresh_start := false
const MAGIC := 0x324C424F
const MAX_BYTES := 8388608
const SaveCheck := preload("res://scripts/player/save_check.gd")

# Keep the original slot name so version 1 saves are discovered automatically.
var path := "user://lemonades_v1.save"
var _player
var _previous := {}
var _elapsed := 0.0
var _pending := 0.0
var _primary_valid := false
var _future := false
var blocked := false
var recovered := false
var recovery_path := ""
var last_error := ""


func setup(player) -> void:
	_player = player
	var data := _read(path)
	_primary_valid = not data.is_empty()
	if not _primary_valid and not _future:
		data = _read(path + ".bak")
		recovered = not data.is_empty()
		if recovered:
			recovery_path = path + ".bak"
	# Old builds left checksummed snapshots behind when rotation drift failed validation.
	# Never let an old temporary file supersede a later intentional new game.
	var pending := path + ".tmp"
	var source := recovery_path if recovered else path
	if not _future and FileAccess.file_exists(pending) and (data.is_empty() or FileAccess.get_modified_time(pending) > FileAccess.get_modified_time(source)):
		var candidate := _read(pending)
		if not candidate.is_empty() and (data.is_empty() or candidate.sold >= data.sold):
			data = candidate
			recovered = true
			recovery_path = pending
	if _future or (data.is_empty() and (FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak") or FileAccess.file_exists(pending))):
		blocked = true
		player.controls.feedback("Save unreadable. Autosave disabled")
		return
	if not fresh_start and not data.is_empty():
		_restore(data)
		if recovered:
			player.controls.feedback("Recovered saved progress")
	_previous = _snapshot()
	player.unlock_manager.started.connect(flush.unbind(1))
	player.unlock_manager.unlocked.connect(flush.unbind(1))
	player.equipment_shop.purchased.connect(flush.unbind(2))
	player.deliveries.equipment_changed.connect(flush)
	player.lemonade_stand.sales_changed.connect(_on_sale)


func _on_sale(_available: int, _sold: int, _balance: int, payment: int) -> void:
	if payment > 0:
		flush()
	else:
		request_save()


func request_save() -> void:
	# Coalesce rapid actions and finish the entire transfer before taking a snapshot.
	if _pending <= 0:
		_pending = 0.35


func _process(delta: float) -> void:
	_elapsed += delta
	if _pending > 0:
		_pending -= delta
		if _pending <= 0:
			flush()
	elif _elapsed >= 3.0:
		flush()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		flush()


func _digest(bytes: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish()


func _read(slot: String) -> Dictionary:
	if not FileAccess.file_exists(slot):
		return {}
	var file := FileAccess.open(slot, FileAccess.READ)
	if not file or file.get_length() < 8 or file.get_length() > MAX_BYTES:
		return {}
	var header := file.get_32()
	var payload: PackedByteArray
	if header == MAGIC:
		if file.get_length() <= 36:
			return {}
		var checksum := file.get_buffer(32)
		payload = file.get_buffer(file.get_length() - 36)
		if checksum != _digest(payload):
			return {}
	elif header == file.get_length() - 4:
		# Original FileAccess.store_var length prefix.
		payload = file.get_buffer(header)
	else:
		return {}
	if payload.size() < 8 or payload.decode_u32(0) != TYPE_DICTIONARY:
		return {}
	var data: Variant = bytes_to_var(payload)
	if not data is Dictionary or not data.get("version") is int:
		return {}
	if data.version > VERSION:
		_future = true
		return {}
	if data.version < 1 or (header != MAGIC and data.version != 1):
		return {}
	if not SaveCheck.valid(data, _player):
		return {}
	return data


func save_now() -> bool:
	return _write(true)


func flush() -> void:
	_write(false)


func _fail(message: String) -> bool:
	last_error = message
	if is_instance_valid(_player) and is_instance_valid(_player.controls):
		_player.controls.feedback(message)
	return false


func _write(force: bool) -> bool:
	_elapsed = 0
	_pending = 0
	last_error = ""
	if blocked:
		return _fail("Save protected. Existing data is unreadable or newer.")
	if not is_instance_valid(_player) or not is_instance_valid(_player.lemonade_stand):
		return _fail("Game is still loading. Try again.")
	var data := _snapshot()
	if not force and data == _previous:
		return true
	# Keep legacy recovery data intact throughout the first successful write.
	var temp := path + ".writing"
	var payload := var_to_bytes(data)
	if payload.is_empty() or payload.size()+36 > MAX_BYTES:
		return _fail("Game data could not be encoded.")
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return _fail("Cannot open save file. Check storage access.")
	file.store_32(MAGIC)
	file.store_buffer(_digest(payload))
	file.store_buffer(payload)
	file.flush()
	var success := file.get_error() == OK
	file.close()
	if not success:
		return _fail("Write failed. Check free storage space.")
	if _read(temp).is_empty():
		return _fail("Save verification failed. Previous save kept.")
	var backup := path + ".bak"
	if _primary_valid:
		if DirAccess.rename_absolute(path,backup) != OK:
			return _fail("Cannot back up the current save.")
		_primary_valid = false
	if DirAccess.rename_absolute(temp,path) != OK:
		return _fail("Cannot finish saving. Previous progress retained.")
	if _read(path).is_empty():
		return _fail("Cannot verify the saved game. Backup retained.")
	_primary_valid = true
	_previous = data
	recovered = false
	recovery_path = ""
	return true


func _drop_positions() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for lemon in _player.dropped:
		points.append(lemon.global_position)
	return points


func _snapshot() -> Dictionary:
	var xp = _player.progression
	var stand = _player.lemonade_stand
	var table = _player.preparation_table
	var cups = table.cups
	return {
		"version": VERSION, "supply": _player.lemon_mountain.remaining, "pose": _player.global_transform.orthonormalized(), "pitch": _player.camera.rotation.x,
		"jar": _player.deliveries.presses.find_key(_player.jar_owner) if _player.jar_owner else &"",
		"ready": cups.cup_ready, "squeezed": table.squeezed_count,
		"level": xp.level, "xp": xp.current_xp, "lifetime": xp.lifetime_xp,
		"balance": stand.balance, "sold": stand.total_sold, "stock": stand.available_cups,
		"research": _player.unlock_manager.snapshot(), "shop": _player.equipment_shop.snapshot(),
		"deliveries": _player.deliveries.snapshot(),
		"empty": cups.empty_count, "filled": cups.filled_count, "pad": cups.on_pad or cups.pouring,
		"drink": _player.carried_drink != null, "fresh": false,
		"stored": table.stored_count, "whole": table.whole_count, "halves": table.half_count, "dropped": _drop_positions(),
		"half": false, "hands": _player.lemon_count if _player._carrier == _player.HANDS else 0
	}


func _restore(data: Dictionary) -> void:
	_player.lemon_mountain.remaining = data.get("supply",_player.lemon_mountain.starting_supply)
	var xp = _player.progression
	var stand = _player.lemonade_stand
	xp.level = data.level
	xp.current_xp = data.xp
	xp.lifetime_xp = data.lifetime
	xp._last_rewarded_sale = data.sold
	# Paid sales are the single source of truth for progress toward one billion.
	stand.total_sold = data.sold
	stand.balance = data.balance
	_player._check_unlocks()
	_player.unlock_manager.restore(data.research)
	_player.equipment_shop.restore(data.shop)
	_player.deliveries.restore(data.deliveries)
	_restore_inventory(data)
	_restore_player(data)
	_player.controls.update_progress(xp)
	_player.controls.update_sales(stand.available_cups, stand.total_sold, stand.balance, 0)


func _restore_inventory(data: Dictionary) -> void:
	var table = _player.preparation_table
	var fruit = _player.lemon_mountain.fruit_mesh
	table.restore_inventory(data, fruit)
	# Older saves could also contain a loose half in the player's hand.
	if data.half:
		table.pending_units += table.units_per_half
	for point in data.get("dropped", []):
		_player.spawn_lemon(point)
	if data.hands:
		_player._set_carried(data.hands)
	var mesh = table.cups._drinks.multimesh.mesh
	if data.drink:
		var drink = _player.CupStation.FilledCup.new(mesh)
		if not data.fresh or not table.cups.rack(drink):
			_player._set_drink(drink)
	for i in data.stock:
		_player.lemonade_stand.stock_drink(_player.CupStation.FilledCup.new(mesh))


func _restore_player(data: Dictionary) -> void:
	var pose: Transform3D = data.pose.orthonormalized()
	var point := pose.origin
	var space: PhysicsDirectSpaceState3D = _player.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 0.2,
		point + Vector3.DOWN * 1.6, 1, [_player.get_rid()])
	var floor_hit := space.intersect_ray(ray)
	if absf(point.x) <= 119 and absf(point.z) <= 59 and not floor_hit.is_empty() and absf(floor_hit.position.y) < 0.1:
		var capsule: CollisionShape3D = _player.get_node("CollisionShape3D")
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = capsule.shape
		query.exclude = [_player.get_rid()]
		query.transform = Transform3D(Basis.IDENTITY, floor_hit.position + capsule.position + Vector3.UP * 0.015)
		if space.intersect_shape(query, 1).is_empty():
			_player.global_position = floor_hit.position + Vector3.UP * 0.002
			_player.rotation.y = pose.basis.get_euler().y
			_player.camera.rotation.x = clampf(data.pitch, -_player.PITCH_LIMIT, _player.PITCH_LIMIT)
	var d = _player.deliveries
	if data.jar != &"":
		_player._hold_jar(d.presses[data.jar])
	if data.deliveries.carrier != _player.HANDS:
		var unit: StringName = data.deliveries.carrier
		_player._equip(unit, data.deliveries.steering)
		if _player._carrier != unit:
			d.pack(unit)
	elif data.deliveries.preview:
		d.open_or_rotate()
		d.angle = data.deliveries.angle
