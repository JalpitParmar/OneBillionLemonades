extends "res://tests/tables_check.gd"
## godot --headless --fixed-fps 60 --script tests/phase17_check.gd

func touch(point: Vector2, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.index = 2
	event.pressed = down
	event.canceled = canceled
	root.push_input(event, true)


func tap(control: Control) -> void:
	var point := control.get_global_rect().get_center()
	touch(point, true)
	touch(point, false)
	for i in 3:
		await process_frame


func run():
	await boot()
	var start = p.rotation.y
	var look = p.controls.size * Vector2(0.65, 0.52)
	touch(look, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.relative = Vector2(60, 20)
	drag.position = look + drag.relative
	root.push_input(drag, true)
	touch(drag.position, false)
	assert(p.rotation.y != start and p.camera.rotation.x < 0)
	var buttons := ["Jump", "Aux", "Switch", "Interact"]
	for a in buttons:
		for b in buttons:
			if a != b:
				assert(not p.controls.get_node(a).get_rect().intersects(p.controls.get_node(b).get_rect()))
	p.lemonade_stand.balance = 100
	p.progression.level = 2
	p._check_unlocks()
	var bench = p._shop_sign
	await aim_at(bench.to_global(Vector3(0,0,1.1)), bench.get_node("Back").global_position)
	await use("SHOP", true)
	await tap(ui.tabs[0])
	assert(ui.tab == 0)
	await tap(ui._grid.get_child(ui.items.find(press)))
	await tap(ui._buy)
	assert(research.active == press)
	research._process(press.research_seconds)
	await tap(ui.tabs[1])
	assert(ui.tab == 1)
	await tap(ui._grid.get_child(ui.items.find(press)))
	await tap(ui._buy)
	assert(shop.owns(&"press"))
	await tap(ui.tabs[2])
	await tap(ui._grid.get_child(1))
	assert(ui.machine == &"press" and ui.items.size() == 3)
	await tap(ui._grid.get_child(2))
	await tap(ui._buy)
	assert(shop.press_capacity(&"press") == 10)
	await tap(ui.close_button)
	assert(not p.controls.unlocks.is_open())
	print("PASS touch look, button bounds, research, buy and upgrade")
	for node in scene.get_children():
		if node is Box and node.unit == &"press":
			p.deliveries.carry(node)
	await aim_at(Vector3(13,0,6), Vector3(13,0,3))
	await tap(p.controls.get_node("Aux"))
	await use("PLACE", true)
	p.deliveries.dispose()
	var table = p.deliveries.tables[&"press"]
	assert(table.cups._drinks.multimesh.mesh == p.preparation_table.cups._drinks.multimesh.mesh)
	assert(table.juicer.jar_units == 0 and table.jar_glasses == 10)
	table.cups.restock(3)
	var pile = p.lemon_mountain.global_position
	await aim_at(pile + Vector3(0,0,3.7), pile + Vector3.UP)
	await use("COLLECT", true)
	await tap(p.controls.get_node("Switch"))
	await physics_frame
	assert(p.dropped.size() == 1)
	await aim_at(p.position, p.dropped[0].position)
	await use("PICK UP LEMON", true)
	var front = table.position + Vector3(0,0,1.1)
	await aim_at(front + Vector3.LEFT * 0.8, table.holding_target.global_position)
	await use("PLACE LEMON", true)
	assert(table.stored_count == 1 and table.store_lemons(p.lemon_mountain.fruit_mesh, 1) == 0)
	p.saves.flush()
	await boot()
	table = p.deliveries.tables[&"press"]
	assert(table.stored_count == 1 and table.holding_capacity == 1 and table.jar_glasses == 10)
	var jar = table.juicer.jar
	var rest = jar.transform
	await aim_at(front, table.juicer.get_node("PressTarget").global_position)
	var point = p.controls._interact.get_global_rect().get_center()
	touch(point, true)
	for i in 8:
		await physics_frame
	touch(point, false, true)
	for i in 3:
		await physics_frame
	assert(table.stored_count == 1 and table.juicer.jar_units == 0)
	for i in 3:
		if i:
			assert(table.store_lemons(p.lemon_mountain.fruit_mesh, 1) == 1)
			await aim_at(front, table.juicer.get_node("PressTarget").global_position)
		await use("SQUEEZE", true)
		while table.juicer.busy():
			await physics_frame
		assert(table.stored_count == 0 and table.juicer.jar_units == table.units_per_cup)
		await physics_frame
		await use("TAKE JAR", true)
		if i == 1:
			await aim_at(table.position + Vector3(1.7,0,-0.55), table.cups.jar_target.global_position)
		else:
			await aim_at(front + Vector3.LEFT, table.cups._target.global_position)
		await use("TAKE GLASS", true)
		assert(table.cups.cup_ready and table.cups._cup.visible)
		await aim_at(table.position + Vector3(1.7,0,-0.55), table.cups.jar_target.global_position)
		await use("POUR", true)
		while table.cups.pouring:
			await physics_frame
		assert(table.cups.filled_count == mini(i + 1, 2))
		assert(table.cups._drinks.multimesh.visible_instance_count == table.cups.filled_count)
		assert(table.cups.on_pad == (i == 2) and table.juicer.jar_units == 0)
		if i == 2:
			assert(p.controls._message.text.contains("full") and table.cups._cup.visible)
		await aim_at(front, table.juicer.get_node("PressTarget").global_position)
		await use("RETURN JAR", true)
		assert(jar == table.juicer.jar and jar.transform == rest and jar.get_parent() == table.juicer)
	assert(table.cups.empty_count == 0)
	table.store_lemons(p.lemon_mountain.fruit_mesh, 1)
	await aim_at(table.position + Vector3(0,0,1.95), table.position + Vector3.UP)
	await capture("hand17")
	print("PASS cancel, one lemon, original jar, full rack and overflow")
	p.saves.flush()
	await boot()
	table = p.deliveries.tables[&"press"]
	assert(table.cups.filled_count == 2 and table.cups.on_pad and table.stored_count == 1)
	var stall = p.lemonade_stand
	while not stall._customer.at_counter():
		await physics_frame
	for i in 45:
		await physics_frame
	assert(stall._customer.at_counter() and stall.total_sold == 0)
	var coins = stall.balance
	var xp = p.progression.lifetime_xp
	await aim_at(front + Vector3.RIGHT * 0.9, table.cups.drink_target.global_position)
	await use("CARRY", true)
	assert(not table.cups.on_pad and table.cups.filled_count == 2)
	await aim_at(stall.to_global(Vector3(0,0,-1.3)), stall.sales_target.global_position)
	await use("STOCK", true)
	assert(stall.available_cups == 1 and stall.total_sold == 0)
	while stall.total_sold == 0:
		await physics_frame
	while not stall._customer.at_counter():
		await physics_frame
	assert(stall.balance == coins + stall.selling_price and stall.total_sold == 1)
	assert(p.progression.lifetime_xp == xp + p.progression.xp_per_sale)
	await boot()
	assert(p.lemonade_stand.total_sold == 1 and shop.balance() == coins + p.lemonade_stand.selling_price)
	assert(p.progression.lifetime_xp == xp + p.progression.xp_per_sale)
	table = p.deliveries.tables[&"press"]
	assert(table.cups.filled_count == 2 and not table.cups.on_pad)
	print("PASS waiting customer, paid once, next visit, save and reload")
	# Simulate a Phase 16 save that used every slot on the old shelf.
	var old = p.saves._snapshot()
	old.deliveries.jars[&"press"].inventory.stored = 4
	var payload = var_to_bytes(old)
	var file = FileAccess.open(path, FileAccess.WRITE)
	file.store_32(p.saves.MAGIC)
	file.store_buffer(p.saves._digest(payload))
	file.store_buffer(payload)
	file.close()
	await boot()
	assert(not p.saves.blocked and not p.saves.recovered)
	table = p.deliveries.tables[&"press"]
	for remaining in [4, 3, 2, 1]:
		assert(table.stored_count == remaining)
		assert(table.store_lemons(p.lemon_mountain.fruit_mesh, 1) == 0)
		table.squeeze()
		while table.juicer.busy():
			await physics_frame
	assert(table.stored_count == 0 and table.juicer.jar_units == 4 * table.units_per_cup)
	assert(table.store_lemons(p.lemon_mountain.fruit_mesh, 4) == 1)
	p.saves.flush()
	await boot()
	table = p.deliveries.tables[&"press"]
	assert(table.stored_count == 1 and table.juicer.jar_units == 4 * table.units_per_cup)
	print("PASS older four-lemon tray, saved juice and one-lemon refill")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	quit()
