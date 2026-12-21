extends "res://tests/upgrade_check.gd"
## --headless --fixed-fps 60 --script tests/phase16_check.gd


func jump_at(table, side: Vector3, walk: bool) -> void:
	var collision = table.get_node("Collision")
	var edge: Vector3 = collision.global_position + side * collision.shape.size * 0.5
	p.global_position = edge + side * 0.48
	p.global_position.y = 0.01
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(side.x, side.z)
	for i in 8:
		await physics_frame
	assert(p.is_on_floor())
	if walk:
		Input.action_press("move_forward")
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.physical_keycode = KEY_SPACE
	var high := 0.0
	for i in 115:
		key.pressed = i % 2 == 0
		root.push_input(key, true)
		await physics_frame
		high = maxf(high, p.global_position.y)
		assert((p.global_position - edge).dot(side) >= 0.33)
	key.pressed = false
	root.push_input(key, true)
	Input.action_release("move_forward")
	for i in 55:
		await physics_frame
	assert(high > 0.35 and high < 0.6)
	assert(p.is_on_floor() and absf(p.global_position.y) < 0.02)
	print("PASS ", table.unit, " side ", side, " moving ", walk, " peak ", high)


func run():
	await boot()
	p.lemonade_stand.balance = 100
	p.controls.open_shop()
	ui.select_tab(0)
	for entry in ui.items:
		assert(entry.machine.is_empty())
	ui.select_tab(2)
	assert(ui.items.size() == 1 and ui.items[0].id == &"hand")
	ui.handle_key(KEY_ENTER)
	ui.handle_key(KEY_DOWN)
	assert(ui.items[ui._selected].id == &"juice_jar")
	ui.handle_key(KEY_ENTER)
	assert(shop.balance() == 80 and p.preparation_table.jar_glasses == 10)
	p.controls.unlocks.show_panel(false)
	p.progression.level = 2
	p._check_unlocks()
	assert(research.begin(press))
	research._process(press.research_seconds)
	assert(shop.upgradeable_machines().size() == 1)
	assert(shop.purchase(&"press") == shop.Result.SUCCESS)
	await place(&"press", 7)
	await boot()
	assert(shop.upgradeable_machines().size() == 2)
	assert(p.preparation_table.jar_glasses == 10 and shop.press_capacity(&"press") == 5)
	assert(p.lemonade_stand.position.is_equal_approx(Vector3(-2.65, 0, -1.38)))
	for table in [p.preparation_table, p.deliveries.tables[&"press"]]:
		await jump_at(table, Vector3.LEFT, false)
		await jump_at(table, Vector3.BACK, true)
		await jump_at(table, Vector3.RIGHT, true)
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	quit()
