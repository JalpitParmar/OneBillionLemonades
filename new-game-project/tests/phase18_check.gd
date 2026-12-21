extends SceneTree

const Session := preload("res://ui/session.tscn")
const Box := preload("res://scripts/environment/delivery_box.gd")
var session
var path := "user://phase18_%d" % int(Time.get_unix_time_from_system()*1000000)


func _initialize():
	create_timer(35).timeout.connect(func(): quit(1))
	run.call_deferred()


func boot():
	session = Session.instantiate()
	session.slot = path
	session.config_path = path + ".cfg"
	root.add_child(session)
	for i in 4:
		await process_frame


func press(title: String):
	for button in session.list.get_children():
		if button is Button and button.text == title:
			button.pressed.emit()
			return
	assert(false,title)


func run():
	await boot()
	assert(paused and session.home)
	press("Settings")
	for key in ["Master","Effects","Swipe","Mouse"]:
		session._change(57,key)
	session._change(2,"Graphics")
	session._change(0,"Shadows")
	assert(not FileAccess.file_exists(path))
	press("Back")
	var play: Button = session.list.get_child(1)
	await process_frame
	await process_frame
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = play.get_global_rect().get_center()
		mouse.pressed = down
		root.push_input(mouse,true)
	assert(not paused)
	var p = session.player
	for i in 20:
		await physics_frame
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_ESCAPE
	root.push_input(key,true)
	assert(paused)
	press("Resume")
	assert(not paused)
	var touch := InputEventScreenTouch.new()
	touch.position = session.pause_button.get_global_rect().get_center()
	touch.pressed = true
	root.push_input(touch,true)
	assert(paused)
	press("Save Game")
	for i in 3:
		await process_frame
	assert(FileAccess.file_exists(path))
	var before := FileAccess.get_sha256(path)
	press("Settings")
	session._change(42,"Master")
	assert(FileAccess.get_sha256(path) == before)
	session._change(57,"Master")
	press("Back")
	press("Resume")
	print("PASS menu, settings, Escape, touch pause, manual save")
	p.lemonade_stand.total_sold = 8
	p.lemonade_stand.balance = 200
	p._check_unlocks()
	assert(p.unlock_manager.begin(p.equipment_shop.product(&"conveyor")))
	p.unlock_manager._process(16)
	var d = p.deliveries
	for i in 2:
		assert(p.equipment_shop.purchase(&"conveyor",&"",true) == 0)
		for box in session.world.get_children():
			if box is Box and box.quantity > 0:
				d.carry(box)
				break
		p.global_position = Vector3(10,0.01,6 - i*2.025)
		p.rotation.y = -PI/2
		p.camera.rotation.x = -atan(1.55/2.0)
		for frame in 6:
			await physics_frame
		d.open_or_rotate()
		for turn in 3:
			if i == 1 and turn == 1:
				d.update_preview()
				assert(d.preview.arrows.modulate == Color.RED)
			d.open_or_rotate()
		d.update_preview()
		assert(d.valid)
		d.confirm()
		d.dispose()
		await physics_frame
	var a = d.bodies[&"conveyor"]
	var b = d.bodies[&"conveyor_2"]
	assert(a.destination == b)
	assert(not d.clear_space(a.global_transform,Vector3(0.76,1,2)))
	p.global_position = Vector3(10.9,0.01,6)
	p.camera.rotation.x = -atan(0.6/1.1)
	p._set_carried(1)
	for i in 5:
		await physics_frame
	assert(p.controls._action == "LOAD LEMON")
	p._request_interaction()
	for i in 3:
		await physics_frame
	assert(a.loaded and not p.lemon_count and not a.receive(&"lemon"))
	for i in 20:
		await process_frame
	assert(a.progress > 0)
	session.pause_game()
	var frozen = a.progress
	var position = p.global_position
	var customer = p.lemonade_stand._customer.position
	Input.action_press("move_forward")
	for i in 12:
		await process_frame
	Input.action_release("move_forward")
	assert(a.progress == frozen and p.global_position == position and p.lemonade_stand._customer.position == customer)
	press("Resume")
	b.enabled = false
	for i in 220:
		await process_frame
	assert(a.loaded and a.progress == 1 and not b.loaded)
	b.enabled = true
	for i in 10:
		await process_frame
	assert(not a.loaded and b.loaded and b.progress > 0)
	b.enabled = false
	assert(b.drive.material_override.albedo_color == Color("#fa5242"))
	frozen = b.progress
	# Move away from the machine before saving.
	p.global_position = Vector3(9,0.01,5)
	session.pause_game()
	press("Main Menu")
	press("Save and return")
	for i in 5:
		await process_frame
	press("Continue")
	p = session.player
	d = p.deliveries
	a = d.bodies[&"conveyor"]
	b = d.bodies[&"conveyor_2"]
	assert(a.destination == b and not a.loaded and b.loaded and not b.enabled and b.progress == frozen)
	print("PASS placement, rotation, handoff, pause, disabled, continue")
	d.pack(&"conveyor_2")
	assert(not a.destination and d.held)
	assert(p.saves.save_now())
	session.queue_free()
	await process_frame
	await process_frame
	await boot()
	press("Continue")
	p = session.player
	assert(p.mouse_scale == 0.57 and p.touch_scale == 0.57 and not session.world.get_node("Sun").shadow_enabled)
	assert(session.settings.Master == 57 and session.settings.Effects == 57 and session.settings.Graphics == 2)
	d = p.deliveries
	b = d.bodies[&"conveyor_2"]
	assert(b.loaded and not b.visible and d.held)
	var table = p.preparation_table
	p.global_position = table.global_position + Vector3(-2.775,0.01,1.89)
	p.camera.rotation.x = -atan(1.55/2.0)
	p.rotation.y = 0
	for i in 8:
		await physics_frame
	d.open_or_rotate()
	d.open_or_rotate()
	d.confirm()
	assert(b.destination == table)
	d.dispose()
	b.enabled = true
	table.store_lemons(b.cargo.mesh,table.holding_capacity)
	for i in 210:
		await process_frame
	assert(b.loaded and b.progress == 1)
	table.move_to_board()
	await process_frame
	await process_frame
	assert(not b.loaded and table.stored_count == table.holding_capacity)
	print("PASS packed inventory, settings restart, relocation, blocked table, manual tray")
	session.pause_game()
	press("Main Menu")
	press("Save and return")
	for i in 5:
		await process_frame
	var original := FileAccess.get_sha256(path)
	press("Play")
	press("Cancel")
	assert(FileAccess.get_sha256(path) == original)
	press("Play")
	press("Start new game")
	for i in 5:
		await process_frame
	assert(not paused and session.player.lemonade_stand.total_sold == 0)
	var archive := ""
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with(path.get_file()+".archive-"):
			archive = "user://" + file
	assert(not archive.is_empty() and FileAccess.get_sha256(archive) == original)
	print("PASS cancellation, confirmed new game and archive integrity")
	session.queue_free()
	await process_frame
	await process_frame
	for file in [path,path+".bak",path+".cfg",archive]:
		DirAccess.remove_absolute(file)
	quit()
