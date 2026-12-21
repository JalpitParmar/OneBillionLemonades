extends SceneTree
## Run --headless --fixed-fps 60 --script tests/phase20_check.gd
const Box := preload("res://scripts/environment/delivery_box.gd")
const Session := preload("res://ui/session.tscn")
var slot := "user://phase20_%d.save" % int(Time.get_unix_time_from_system()*1000000)
var session


func _initialize():
	create_timer(20).timeout.connect(func(): quit(1))
	run.call_deferred()


func frames():
	for i in 5:
		await process_frame


func boot():
	if session:
		session.click.stop()
		await frames()
		session.queue_free()
		await frames()
	session = Session.instantiate()
	session.slot = slot
	session.config_path = slot+".cfg"
	root.add_child(session)
	await frames()


func click(title: String):
	for button in session.list.get_children():
		if button is Button and button.text == title:
			for down in [true,false]:
				var event := InputEventMouseButton.new()
				event.position = button.get_global_rect().get_center()
				event.pressed = down
				event.button_index = MOUSE_BUTTON_LEFT
				root.push_input(event,true)
			await frames()
			return
	assert(false,title)


func upgrade(p):
	var shop = p.equipment_shop
	var ui = p.controls.unlocks._shop
	p.controls.open_shop()
	ui.select_tab(2)
	var index = shop.upgradeable_machines().find(&"conveyor")
	assert(index >= 0)
	await frames()
	ui.handle_press(ui._grid.get_child(index).get_global_rect().get_center())
	await frames()
	assert(ui.machine == &"conveyor" and ui.items[0].id == &"belt_slots")
	for level in [2,3]:
		assert(ui._feedback.text.contains("Next level %d" % level))
		var balance = shop.balance()
		ui.handle_press(ui._buy.get_global_rect().get_center())
		assert(shop.balance() == balance-10*(level-1))
		assert(ui._description.text.contains("upgraded"))
		assert(p.deliveries.bodies[&"conveyor"].capacity == level)
	var final_balance = shop.balance()
	ui.handle_press(ui._buy.get_global_rect().get_center())
	assert(shop.balance() == final_balance and ui._buy.text == "Maximum level")
	p.controls.unlocks.show_panel(false)


func run():
	await boot()
	assert(session.list.get_child(2).text == "No saved game found")
	await click("Play")
	session.pause_game()
	await frames()
	await click("Save Game")
	assert(session.list.get_child(-1).text == "Game saved")
	var p = session.player
	var hash_before := FileAccess.get_sha256(slot)
	p.saves.path = slot+"/invalid"
	await click("Save Game")
	assert(session.list.get_child(-1).text.contains("Cannot open"))
	assert(FileAccess.get_sha256(slot) == hash_before)
	p.saves.path = slot
	await click("Resume")
	p.lemonade_stand.balance = 120
	p.lemonade_stand.total_sold = 8
	p._check_unlocks()
	var shop = p.equipment_shop
	assert(p.unlock_manager.begin(shop.product(&"conveyor")))
	p.unlock_manager._process(16)
	assert(shop.purchase(&"conveyor") == shop.Result.SUCCESS)
	for box in session.world.get_children():
		if box is Box and box.quantity:
			p.deliveries.carry(box)
			break
	p.global_position = Vector3(12,0.01,8)
	p.camera.rotation.x = -atan(1.55/2.0)
	await frames()
	p.deliveries.open_or_rotate()
	p.deliveries.confirm()
	p.deliveries.dispose()
	await upgrade(p)
	var belt = p.deliveries.bodies[&"conveyor"]
	for i in 3:
		assert(belt.receive(&"lemon"))
		belt._process(4)
	assert(not belt.receive(&"lemon"))
	belt.enabled = false
	session.pause_game()
	await frames()
	p.basis = p.basis.scaled(Vector3(1.00002,1,1.00002))
	await click("Save Game")
	assert(session.list.get_child(-1).text == "Game saved")
	await boot()
	await click("Continue")
	var restored = session.player.deliveries.bodies[&"conveyor"]
	assert(restored.capacity == 3 and restored.positions.size() == 3)
	restored.unload()
	assert(restored.receive(&"lemon"))
	print("PASS real Play, Save Game, failed write, upgrades, Continue and three-slot refill")
	# Reproduce the legacy validator failure with drift in two different poses.
	var snapshot = session.player.saves._snapshot()
	snapshot.pose.basis = snapshot.pose.basis.scaled(Vector3(1.00002,1,1.00002))
	var poses = snapshot.deliveries.placed
	poses.conveyor.basis = poses.conveyor.basis.scaled(Vector3(1.000018,1,1.000018))
	var bytes := var_to_bytes(snapshot)
	var file := FileAccess.open(slot+".tmp",FileAccess.WRITE)
	file.store_32(session.player.saves.MAGIC)
	file.store_buffer(session.player.saves._digest(bytes))
	file.store_buffer(bytes)
	file.close()
	for suffix in ["",".bak"]:
		file = FileAccess.open(slot+suffix,FileAccess.WRITE)
		file.store_8(0)
		file.close()
	await boot()
	assert(session.player.saves.recovered)
	await click("Continue")
	assert(session.player.deliveries.bodies[&"conveyor"].positions.size() == 3)
	DirAccess.remove_absolute(slot+".tmp")
	await boot()
	assert(session.player.saves.blocked)
	assert(session.list.get_child(1).text.contains("protected"))
	print("PASS missing save, drift recovery and corrupt slot protection")
	for filename in [slot,slot+".bak"]:
		DirAccess.remove_absolute(filename)
	quit()
