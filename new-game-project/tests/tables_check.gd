extends "res://tests/gameplay_check.gd"
## --headless --fixed-fps 60 --script tests/tables_check.gd

func capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/" + label + ".png")


func run():
	await boot()
	var t = p.preparation_table
	var stall = p.lemonade_stand
	assert(stall.position.is_equal_approx(Vector3(-2.65, 0, -1.38)))
	assert(p.deliveries.clear_space(Transform3D(Basis.IDENTITY, Vector3(-4.55, 1.02, -6.85)), Vector3(2.48, 1.95, 1.22)))
	await aim_at(Vector3(0.5, 0, 2.8), stall.position + Vector3.UP * 1.2)
	await capture("stall16")
	var manual = "Manual Juice Table"
	var hand = "Hand Juice Table"
	assert(t.juicer.hand_model)
	assert(t.get_node("Sign").text == manual and press.title == hand)
	p.lemonade_stand.balance = 100
	assert(shop.purchase(&"holding", &"table") == shop.Result.SUCCESS)
	t.store_lemons(p.lemon_mountain.fruit_mesh, 6)
	t.juicer.jar_units = 4
	t.juicer.show_level(4)
	t.cups.rack(p.CupStation.FilledCup.new(t.cups._drinks.multimesh.mesh))
	await aim_at(t.global_position + Vector3(-0.12,0,2.18), t.global_position + Vector3.UP)
	await capture("manual15")
	# Approach from behind with empty hands, then relocate the reserved glass.
	await aim_at(t.to_global(Vector3(-0.75,0,-1.65)), t.cups._target.global_position)
	await use("TAKE GLASS", true)
	assert(t.cups.cup_ready and t.cups._cup.visible and t.cups.empty_count == 6)
	await aim_at(t.to_global(Vector3(1.7,0,-0.55)), t.cups.jar_target.global_position)
	assert(p.controls._action != "TAKE GLASS")
	await aim_at(t.global_position + Vector3(0,0,1.01), t.get_node("Sign").global_position)
	Input.action_press("interact")
	p._request_interaction()
	for i in 68:
		await physics_frame
	Input.action_release("interact")
	assert(p.deliveries.held and p.deliveries.held._title == manual and not t.visible)
	await boot()
	t = p.preparation_table
	assert(not t.visible and t.collision_layer == 0 and p.deliveries.held.unit == &"hand")
	await aim_at(Vector3(9,0,6), Vector3(9,0,3))
	p.deliveries.open_or_rotate()
	p.deliveries.confirm()
	assert(t.visible and p.deliveries.held.quantity == 0)
	p.deliveries.dispose()
	await boot()
	t = p.preparation_table
	assert(is_equal_approx(t.position.x, 9.0) and t.get_node("Sign").text == manual)
	assert(t.holding_capacity == 6 and t.stored_count == 6 and t.juicer.jar_units == 4)
	assert(t.cups.empty_count == 6 and t.cups.filled_count == 1)
	assert(t.cups.cup_ready and t.cups._cup.visible)
	print("PASS hold to pack Manual Juice Table, reload, placement and upgraded contents")
	p.progression.level = 2
	p._check_unlocks()
	assert(research.begin(press))
	research._process(press.research_seconds)
	assert(shop.purchase(&"press") == shop.Result.SUCCESS)
	assert(shop.purchase(&"glass_10") == shop.Result.SUCCESS)
	for node in scene.get_children():
		if node is Box and node.unit == &"press":
			assert(node._title == hand)
			p.deliveries.carry(node)
	await aim_at(Vector3(13,0,6), Vector3(13,0,3))
	p.deliveries.open_or_rotate()
	p.deliveries.confirm()
	p.deliveries.dispose()
	var other = p.deliveries.tables[&"press"]
	assert(not other.juicer.hand_model and not other.cut_target)
	assert(other.get_node("Sign").text == hand and not other.cups.empty_count)
	for node in scene.get_children():
		if node is Box and node.item.supply:
			p.deliveries.carry(node)
	p.deliveries.open_or_rotate()
	var front = other.position + Vector3(0,0,1.1)
	await aim_at(front, other.get_node("Sign").global_position)
	await use("STOCK +1")
	assert(other.cups.empty_count == 1 and t.cups.empty_count == 6)
	await aim_at(Vector3(16,0,7), Vector3(16,0,5))
	p.deliveries.drop()
	p._set_carried(1)
	await aim_at(front + Vector3.LEFT * 0.8, other.holding_target.global_position)
	await use("PLACE LEMON")
	await aim_at(other.position + Vector3(0,0,1.65), other.position + Vector3.UP)
	await capture("hand15")
	await aim_at(front, other.juicer.get_node("PressTarget").global_position)
	await use("SQUEEZE")
	while other.juicer.busy():
		await physics_frame
	assert(other.juicer.jar_units == 2 and t.juicer.jar_units == 4)
	await physics_frame
	await use("TAKE JAR")
	await aim_at(front + Vector3.LEFT, other.cups._target.global_position)
	await use("TAKE GLASS")
	assert(other.cups.cup_ready and other.cups.empty_count == 1)
	await aim_at(other.position + Vector3(1.7,0,-0.55), other.cups.jar_target.global_position)
	await use("POUR")
	while other.cups.pouring:
		await physics_frame
	assert(other.cups.filled_count == 1 and not other.cups.empty_count)
	p.saves.flush()
	await boot()
	other = p.deliveries.tables[&"press"]
	assert(other.cups.filled_count == 1 and not other.cups.empty_count and p.jar_owner == other.juicer)
	assert(p.preparation_table.stored_count == 6)
	print("PASS independent Hand Juice Table, delivery, glass supply, whole lemon and automatic racking")
	p._interact("RETURN JAR")
	# Build a version 2 slot with every kind of unfinished lemon from Phase 14.
	var legacy = p.saves._snapshot()
	legacy.version = 2
	legacy.research.active = &"juice_jar"
	legacy.research.seconds = 3.0
	legacy.research.duration = 6
	legacy.research.unlocked.erase(&"juice_jar")
	legacy.erase("dropped")
	legacy.deliveries.placed.erase(&"hand")
	legacy.halves = 1
	legacy.half = true
	legacy.whole = 1
	legacy.deliveries.jars[&"hand"] = {"loaded": true, "units": 4}
	var payload = var_to_bytes(legacy)
	var file = FileAccess.open(path, FileAccess.WRITE)
	file.store_32(p.saves.MAGIC)
	file.store_buffer(p.saves._digest(payload))
	file.store_buffer(payload)
	file.close()
	await boot()
	t = p.preparation_table
	assert(not research.active and shop.status(&"juice_jar") == shop.Status.AVAILABLE)
	assert(not p.saves.recovered and not p.saves.blocked and t.stored_count == 6 and t.pending_units == 2)
	assert(t.whole_count == 1 and t.half_count == 1)
	t.cut_lemon()
	assert(t.whole_count == 1 and t.half_count == 1)
	for i in 4:
		if i == 2:
			t.cut_lemon()
			assert(t.whole_count == 0 and t.half_count == 2)
		t.squeeze()
		while t.juicer.busy():
			await physics_frame
	assert(t.half_count == 0 and t.pending_units == 0 and t.juicer.jar_units == 9 and t.stored_count == 6)
	t.squeeze()
	assert(t.stored_count == 6 and t.juicer.jar_units == 9)
	print("PASS version 2 migration, exact unfinished yield and insufficient jar space")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	quit()
