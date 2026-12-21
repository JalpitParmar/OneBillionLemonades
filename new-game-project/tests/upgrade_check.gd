extends "res://tests/research_check.gd"
## Run with --headless --fixed-fps 60 --script res://tests/upgrade_check.gd

const SECOND := &"press_2"
const JAR := &"press_jar"


func place(unit: StringName, x: float) -> void:
	var d = p.deliveries
	if not d.held:
		for node in scene.get_children():
			if node is Box and node.unit == unit:
				d.carry(node)
				break
	assert(d.held and d.held.unit == unit)
	p.global_position = Vector3(x, 0.05, 5)
	p.rotation.y = 0
	for i in 12:
		await physics_frame
	d.open_or_rotate()
	assert(d.preview == d.bodies[unit])
	d.confirm()
	assert(not d.preview and d.held.quantity == 0)
	d.dispose()


func check_units() -> void:
	assert(shop.tier(JAR, &"press") == 0 and shop.tier(JAR, SECOND) == 1)
	var presses = p.deliveries.presses
	var units = p.preparation_table.units_per_cup
	assert(presses[&"press"].capacity_units == 5 * units)
	assert(presses[SECOND].capacity_units == 10 * units)
	assert(presses[&"hand"].capacity_units == 5 * units)


func run():
	await boot()
	p.lemonade_stand.balance = 90
	p.progression.level = 2
	p._check_unlocks()
	assert(research.begin(press))
	while research.active:
		await physics_frame
	p.controls.open_shop()
	ui.select_tab(2)
	assert(ui.items.size() == 1)
	ui.handle_key(KEY_ENTER)
	assert(ui.machine == &"hand" and ui.items.size() == 3)
	for item in ui.items:
		assert(item.machine in [&"table", &"hand"] and item.id != &"halves")
	ui.handle_key(KEY_ENTER)
	assert(p.preparation_table.holding_capacity == 6)
	assert(ui._buy.text.contains("20") and ui._feedback.text.contains("1 to 2"))
	ui.handle_key(KEY_DOWN)
	assert(ui.items[ui._selected].id == &"juice_jar" and ui._buy.text == "Upgrade for 20 coins")
	ui.select_tab(1)
	ui._selected = ui.items.find(press)
	ui.handle_key(KEY_ENTER)
	await physics_frame
	assert(ui._buy.text.contains("another"))
	ui.handle_key(KEY_ENTER)
	assert(shop.owns(SECOND) and shop.balance() == 45)
	await boot()
	await place(&"press", 7)
	await place(SECOND, 10)
	p.controls.open_shop()
	ui.select_tab(2)
	assert(ui.items.size() == 3 and ui.items[2].id == SECOND)
	for i in 4:
		await process_frame
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = ui._grid.get_child(2).get_global_rect().get_center()
	assert(p.controls.unlocks.handle_input(click))
	assert(ui.machine == SECOND and ui.items.size() == 3 and ui.items[2].id == JAR)
	assert(ui.items[0].id == &"press_holding" and ui.items[1].id == &"press_finished")
	ui.handle_key(KEY_DOWN)
	assert(shop.purchase(JAR, &"hand") == shop.Result.LOCKED)
	assert(shop.purchase(JAR, &"press_3") == shop.Result.LOCKED)
	assert(shop.balance() == 45)
	for i in 4:
		await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/phase13.png")
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.position = ui._buy.get_global_rect().get_center()
	assert(p.controls.unlocks.handle_input(tap))
	assert(ui._buy.text == "Maximum level")
	assert(shop.purchase(JAR, SECOND) == shop.Result.ALREADY_OWNED)
	assert(shop.balance() == 25)
	check_units()
	var station = p.deliveries.tables[SECOND]
	var fruit = p.lemon_mountain.fruit_mesh
	assert(station.store_lemons(fruit, 8) == 1)
	for i in 2:
		assert(station.cups.rack(p.CupStation.FilledCup.new(station.cups._drinks.multimesh.mesh)))
	station.cups.finish_pour()
	assert(station.cups.on_pad)
	p.lemonade_stand.balance = 90
	ui.handle_key(KEY_UP)
	ui.handle_key(KEY_ENTER)
	assert(station.holding_capacity == 6 and station.stored_count == 1)
	assert(station.store_lemons(fruit, 8) == 5)
	ui.handle_key(KEY_ENTER)
	assert(station.store_lemons(fruit, 8) == 2 and station.stored_count == 8)
	assert(station._stored.multimesh.visible_instance_count == 8)
	ui.handle_key(KEY_RIGHT)
	ui.handle_key(KEY_ENTER)
	assert(station.cups.filled_count == 3 and not station.cups.on_pad)
	ui.handle_key(KEY_ENTER)
	ui.handle_key(KEY_ENTER)
	assert(shop.balance() == 0 and ui._buy.text == "Maximum level")
	for i in 5:
		assert(station.cups.rack(p.CupStation.FilledCup.new(station.cups._drinks.multimesh.mesh)))
	assert(station.cups.is_full())
	p.lemonade_stand.balance = 1
	assert(ui.handle_press(ui.tabs[3].get_global_rect().get_center()))
	assert(ui.machine.is_empty() and ui.items.size() == 3)
	ui.handle_key(KEY_RIGHT)
	ui.handle_key(KEY_ENTER)
	assert(ui.machine == &"press")
	ui.handle_key(KEY_DOWN)
	ui.handle_key(KEY_ENTER)
	assert(ui._feedback.text.contains("Not enough") and shop.balance() == 1)
	p.controls.unlocks.show_panel(false)
	p.deliveries.presses[SECOND].jar_units = 3
	p.deliveries.pack(SECOND)
	await boot()
	assert(p.deliveries.held.unit == SECOND)
	check_units()
	await place(SECOND, 13)
	await boot()
	check_units()
	assert(p.deliveries.presses[SECOND].jar_units == 3)
	station = p.deliveries.tables[SECOND]
	assert(station.holding_capacity == 8 and station.stored_count == 8)
	assert(station.cups.finished_capacity == 8 and station.cups.filled_count == 8)
	assert(p.deliveries.tables[&"press"].holding_capacity == 1)
	assert(p.deliveries.tables[&"press"].cups.finished_capacity == 2)
	station.squeeze()
	while station.juicer.busy():
		await physics_frame
	assert(station.holding_capacity == 8 and station.stored_count == 7)
	print("PASS Hand tray, Ready rack and jar tiers, full inventory, independent relocation and reload")
	assert(is_equal_approx(p.deliveries.bodies[SECOND].position.x, 13.0))
	assert(is_equal_approx(p.deliveries.bodies[&"press"].position.x, 7.0))
	assert(shop.balance() == 1 and p.preparation_table.holding_capacity == 6)
	# Verify a legacy slot with a flat tier map and a maxed upgrade in owned.
	var legacy = p.saves._snapshot()
	legacy.version = 1
	legacy.shop = {"owned": [&"table", &"hand", &"press", JAR], "tiers": {JAR: 1, &"holding": 1}}
	legacy.deliveries.placed.erase(SECOND)
	legacy.deliveries.jars.erase(SECOND)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	await boot()
	assert(shop.machines().size() == 3 and shop.tier(JAR, &"press") == 1)
	assert(p.deliveries.presses[&"press"].capacity_units == 10 * p.preparation_table.units_per_cup)
	assert(p.preparation_table.holding_capacity == 6)
	print("PASS filters, prices, ownership, maximum, mouse, touch, independent presses, relocation, legacy reload")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	quit()
