extends "res://tests/research_check.gd"
## --headless --fixed-fps 60 --script tests/gameplay_check.gd
## Stand at known spots but acquire every interaction through the player's aim ray.

func aim_at(from: Vector3, target: Vector3) -> void:
	p.global_position = from
	p.velocity = Vector3.ZERO
	var direction = (target - p.camera.global_position).normalized()
	p.rotation.y = atan2(-direction.x, -direction.z)
	p.camera.rotation.x = asin(direction.y)
	for i in 4:
		await physics_frame


func use(expected: String, touch := false) -> void:
	if p.controls._action != expected:
		printerr("Expected ", expected, " got ", p.controls._action, " on ", p.aim.get_collider())
		quit(1)
		return
	for down in [true, false]:
		if touch:
			var tap := InputEventScreenTouch.new()
			tap.pressed = down
			tap.position = p.controls._interact.get_global_rect().get_center()
			root.push_input(tap, true)
		else:
			var key := InputEventKey.new()
			key.physical_keycode = KEY_E
			key.keycode = KEY_E
			key.pressed = down
			root.push_input(key, true)
		await physics_frame
	for i in 3:
		await physics_frame


func run():
	await boot()
	var start = p.global_position
	var tap := InputEventScreenTouch.new()
	tap.position = p.controls._center + Vector2.UP * p.controls._radius
	tap.pressed = true
	root.push_input(tap, true)
	var jump := InputEventScreenTouch.new()
	jump.index = 1
	jump.position = p.controls.get_node("Jump").get_global_rect().get_center()
	jump.pressed = true
	root.push_input(jump, true)
	for i in 12:
		await physics_frame
	assert(p.global_position.y > start.y + 0.25 and p.global_position.z < start.z - 0.3)
	tap.pressed = false
	jump.pressed = false
	root.push_input(tap, true)
	root.push_input(jump, true)
	for i in 60:
		await physics_frame
	assert(p.is_on_floor() and p.controls.movement == Vector2.ZERO)
	print("PASS simultaneous touch movement, jump, release and landing")
	var pile = p.lemon_mountain.global_position
	await aim_at(pile + Vector3(0, 0, 3.7), pile + Vector3.UP)
	await use("COLLECT", true)
	assert(p.lemon_count == 1 and p.controls._action == "HANDS FULL")
	for mobile in [false, true]:
		if mobile:
			tap.position = p.controls.get_node("Switch").get_global_rect().get_center()
			tap.pressed = true
			root.push_input(tap, true)
			tap.pressed = false
			root.push_input(tap, true)
		else:
			var key := InputEventKey.new()
			key.keycode = KEY_Q
			key.pressed = true
			root.push_input(key, true)
		for i in 5:
			await physics_frame
		assert(p.dropped.size() == 1 and not p.lemon_count)
		p.saves.flush()
		await boot()
		assert(p.dropped.size() == 1 and not p.lemon_count)
		var fruit = p.dropped[0].get_child(1)
		assert(fruit.material_override == p.held_lemon.material_override and fruit.material_override.albedo_texture)
		assert(fruit.mesh == p.lemon_mountain.fruit_mesh)
		await aim_at(p.global_position, p.dropped[0].global_position)
		if mobile and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/drop16.png")
		await use("PICK UP LEMON", mobile)
		assert(p.dropped.is_empty() and p.lemon_count == 1)
	print("PASS keyboard and touch lemon drop, reload and pickup")
	var t = p.preparation_table
	var front = t.global_position + Vector3(0, 0, 1.01)
	await aim_at(front + Vector3.LEFT * 1.29, t.holding_target.global_position)
	await use("PLACE LEMON")
	t.squeeze()
	assert(t.stored_count == 1 and t.juicer.jar_units == 0)
	await use("TO BOARD", true)
	assert(t.whole_count == 1 and t.stored_count == 0)
	p.saves.flush()
	await boot()
	t = p.preparation_table
	assert(t.whole_count == 1 and t._whole.mesh)
	await aim_at(front, t.cut_target.global_position)
	await use("CUT")
	assert(t.whole_count == 0 and t.half_count == 2 and t._halves.multimesh.visible_instance_count == 2)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/cutting.png")
	await aim_at(front, t.juicer.get_node("PressTarget").global_position)
	await use("SQUEEZE", true)
	p.deliveries.pack(&"hand")
	assert(not p.deliveries.held)
	while t.juicer.busy():
		await physics_frame
	assert(t.juicer.jar_units == 1 and t.half_count == 1)
	p.saves.flush()
	await boot()
	t = p.preparation_table
	assert(t.juicer.jar_units == 1 and t.half_count == 1)
	await aim_at(front, t.juicer.get_node("PressTarget").global_position)
	await use("SQUEEZE")
	while t.juicer.busy():
		await physics_frame
	assert(t.juicer.jar_units == 2 and t.half_count == 0)
	print("PASS manual cutting, board reload and two independent half squeezes")
	await aim_at(front, t.juicer.get_node("PressTarget").global_position)
	await use("TAKE JAR")
	await aim_at(front + Vector3.LEFT * 0.75, t.cups._target.global_position)
	var before_glasses = t.cups.empty_count
	await use("TAKE GLASS")
	assert(t.cups.cup_ready and t.cups._cup.visible and t.cups.empty_count == before_glasses)
	var side = t.global_position + Vector3(1.92, 0, -0.55)
	await aim_at(side, t.cups.jar_target.global_position)
	await use("POUR")
	while t.cups.pouring:
		await physics_frame
	await aim_at(front, t.juicer.get_node("PressTarget").global_position)
	await use("RETURN JAR")
	assert(t.cups.filled_count == 1 and not t.cups.on_pad)
	assert(t.cups._drinks.multimesh.visible_instance_count == 1 and not t.cups._cup.visible)
	await aim_at(front + Vector3.RIGHT, t.cups.drink_target.global_position)
	await use("CARRY")
	var stand = p.lemonade_stand
	await aim_at(stand.to_global(Vector3(0,0,-1.3)), stand.sales_target.global_position)
	await use("STOCK")
	assert(stand.available_cups == 1 and stand.total_sold == 0)
	while stand.total_sold == 0:
		await physics_frame
	assert(shop.balance() == stand.selling_price and p.progression.current_xp == p.progression.xp_per_sale)
	await aim_at(pile + Vector3(0, 0, 3.7), pile + Vector3.UP)
	await use("COLLECT")
	await aim_at(front, t.cut_target.global_position)
	await use("PLACE ON BOARD", true)
	assert(t.whole_count == 1 and not p.lemon_count)
	await use("CUT", true)
	assert(t.half_count == 2 and t.whole_count == 0)
	print("PASS direct hand placement and touch cutting")
	var bench = p._shop_sign
	await aim_at(bench.to_global(Vector3(0,0,1.1)), bench.get_node("Back").global_position)
	await use("SHOP", true)
	assert(p.controls.unlocks.is_open())
	print("PASS first-person collection, preparation, sale and garage access")
	p.controls.unlocks.show_panel(false)
	p.lemonade_stand.balance = 60
	for i in 3:
		assert(shop.purchase(&"glass_10") == shop.Result.SUCCESS)
	var spots := []
	for node in scene.get_children():
		if node is Box:
			assert(not spots.has(node.position), "Two deliveries occupy the same spot")
			spots.append(node.position)
	assert(spots.size() == 3)
	p.lemonade_stand.total_sold = 3
	p._check_unlocks()
	for item in shop.entries:
		if item.id == p.CART_ID:
			assert(research.begin(item))
			research._process(item.research_seconds)
			assert(shop.purchase(item.id) == shop.Result.SUCCESS)
	var d = p.deliveries
	for node in scene.get_children():
		if node is Box and node.unit == p.CART_ID:
			d.carry(node)
	await aim_at(front + Vector3.LEFT * 1.29, t.holding_target.global_position)
	d.open_or_rotate()
	assert(not d.valid, "Cart placement should be blocked by table")
	d.confirm()
	assert(d.held.quantity == 1 and d.preview)
	await aim_at(Vector3(10,0,4), Vector3(10,0,2))
	d.confirm()
	assert(d.held.quantity == 0)
	d.dispose()
	await aim_at(Vector3(10,0,3), d.bodies[p.CART_ID].global_position + Vector3.UP * 0.5)
	await use("PUSH CART")
	assert(p._carrier == p.CART_ID)
	await aim_at(pile + Vector3(0,0,5), pile + Vector3.UP)
	Input.action_press("move_forward")
	for i in 40:
		await physics_frame
	Input.action_release("move_forward")
	assert(p.global_position.z < pile.z + 4.6 and p.cart.global_position.z > pile.z + p.lemon_mountain.base_radius)
	p._pending_presses = p.cart_capacity + 3
	for i in 3:
		await physics_frame
	assert(p.lemon_count == p.cart_capacity and p.controls._action == "CART FULL")
	await aim_at(t.global_position + Vector3(-1.29,0,1.82), t.holding_target.global_position)
	await use("UNLOAD", true)
	assert(t.stored_count == t.holding_capacity and p.lemon_count + t.stored_count == p.cart_capacity)
	print("PASS simultaneous deliveries, blocked placement, cart movement, capacity and partial unloading")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	quit()
