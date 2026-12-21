extends "res://tests/upgrade_check.gd"
## Run with --headless --fixed-fps 60 --script res://tests/save_check.gd

func _write_raw(slot: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(slot, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func run():
	await boot()
	assert(not FileAccess.file_exists(path) and not p.saves.blocked)
	p.global_position = Vector3(7, 0.05, 5)
	p.rotation.y = 0.85
	p.camera.rotation.x = -0.42
	var table = p.preparation_table
	var fruit = p.lemon_mountain.fruit_mesh
	table.store_lemons(fruit, 3)
	table.cups.take_cup()
	table.cups.rack(p.CupStation.FilledCup.new(table.cups._drinks.multimesh.mesh))
	p.saves.request_save()
	for i in 40:
		await physics_frame
	await boot()
	assert(p.global_position.distance_to(Vector3(7, 0, 5)) < 0.08)
	assert(is_equal_approx(p.rotation.y, 0.85) and is_equal_approx(p.camera.rotation.x, -0.42))
	table = p.preparation_table
	assert(table.stored_count == 3 and table.cups.cup_ready and table.cups.filled_count == 1)
	table.juicer.jar_units = 5
	p._hold_jar(table.juicer)
	table.cups.fill(table.juicer, table.units_per_cup)
	p.saves.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await boot()
	table = p.preparation_table
	assert(table.juicer.jar_units == 3 and p.jar_owner == table.juicer)
	assert(not table.cups.on_pad and not table.cups.cup_ready and table.cups.empty_count == 5)
	assert(table.cups.filled_count == 2)
	p._interact("RETURN JAR")
	table.cups.take_cup()
	table.cups.fill(table.juicer, table.units_per_cup)
	while table.cups.pouring:
		await physics_frame
	assert(table.cups.on_pad and table.cups.filled_count == 2)
	p.saves.flush()
	await boot()
	table = p.preparation_table
	assert(table.cups.on_pad and table.cups.filled_count == 2)
	p._set_drink(table.cups.take_drink())
	p.saves.flush()
	await boot()
	assert(p.carried_drink and not p.preparation_table.cups.on_pad)
	assert(p.preparation_table.cups.filled_count == 2)
	assert(p.lemonade_stand.stock_drink(p.carried_drink))
	p._set_drink(null)
	while p.lemonade_stand.available_cups:
		await physics_frame
	print("PASS full rack holds glass and transfers it after space opens")
	p.lemonade_stand.balance = 100
	p.lemonade_stand.total_sold = 3
	p.progression.level = 2
	p._check_unlocks()
	for item in shop.entries:
		if item.id in [p.BUCKET_ID, p.CART_ID]:
			assert(research.begin(item))
			research._process(item.research_seconds)
			assert(shop.purchase(item.id) == shop.Result.SUCCESS)
			await physics_frame
	await place(p.BUCKET_ID, 7)
	p._take_equipment(p.BUCKET_ID)
	p._set_carried(6)
	p.saves.flush()
	await boot()
	assert(p._carrier == p.BUCKET_ID and p.lemon_count == 6)
	p._drop_equipment()
	assert(p._stored[p.BUCKET_ID] == 6)
	await place(p.CART_ID, 11)
	p._take_equipment(p.CART_ID)
	p._set_carried(17)
	p.saves.flush()
	await boot()
	assert(p._carrier == p.CART_ID and p.lemon_count == 17 and p._stored[p.BUCKET_ID] == 6)
	p._drop_equipment()
	assert(p._stored[p.CART_ID] == 17)
	p.deliveries.pack(p.BUCKET_ID)
	p.deliveries.open_or_rotate()
	p.deliveries.open_or_rotate()
	var angle = p.deliveries.angle
	p.saves.flush()
	await boot()
	assert(p.deliveries.preview and is_equal_approx(p.deliveries.angle, angle))
	p.deliveries.cancel()
	assert(p.deliveries.held.unit == p.BUCKET_ID)
	await place(p.BUCKET_ID, 15)
	p.saves.flush()
	await boot()
	assert(p._stored[p.BUCKET_ID] == 6 and p._stored[p.CART_ID] == 17)
	assert(p.preparation_table.cups.filled_count == 2 and p.lemonade_stand.total_sold == 3)
	print("PASS pose, transfers, pad, jar, inventory, carriers and preview")
	# A stocked drink is pending until a visitor actually pays, even across a restart.
	var stand = p.lemonade_stand
	stand.total_sold = 999999999
	var before = stand.balance
	var previous_xp = p.progression.lifetime_xp
	assert(stand.stock_drink(p.preparation_table.cups.take_drink()))
	p.saves.flush()
	await boot()
	stand = p.lemonade_stand
	assert(stand.available_cups == 1 and stand.total_sold == 999999999)
	assert(stand.balance == before and p.progression.lifetime_xp == previous_xp)
	while stand.available_cups:
		await physics_frame
	await boot()
	stand = p.lemonade_stand
	assert(stand.total_sold == 1000000000 and stand.available_cups == 0)
	assert(stand.balance == before + stand.selling_price)
	assert(p.progression.lifetime_xp == previous_xp + p.progression.xp_per_sale)
	print("PASS counter stock, billionth sale and no repeated payment")
	p.lemonade_stand.balance = 41
	p.saves.flush()
	p.lemonade_stand.balance = 42
	p.saves.flush()
	var damaged := FileAccess.get_file_as_bytes(path)
	damaged[damaged.size()-1] ^= 1
	_write_raw(path, damaged)
	await boot()
	assert(p.saves.recovered and shop.balance() == 41)
	p.lemonade_stand.balance = 43
	p.saves.flush()
	await boot()
	assert(shop.balance() == 43 and not p.saves.recovered)
	var old = p.saves._snapshot()
	old.version = 1
	old.erase("pose")
	old.erase("pitch")
	old.erase("jar")
	old.erase("ready")
	old.deliveries.erase("carrier")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var(old)
	file.close()
	await boot()
	assert(not p.saves.blocked and not p.saves.recovered and shop.balance() == 43)
	old.deliveries.boxes = [{"id": 123}]
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_var(old)
	file.close()
	_write_raw(path + ".bak", PackedByteArray([0,1,2]))
	var original := FileAccess.get_file_as_bytes(path)
	await boot()
	assert(p.saves.blocked)
	p.saves.flush()
	assert(FileAccess.get_file_as_bytes(path) == original)
	print("PASS checksum recovery, missing fields, malformed nested data, corrupt backup and write protection")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	quit()
