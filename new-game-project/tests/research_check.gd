extends SceneTree
## Run in a debug build with --headless --fixed-fps 60 --script res://tests/research_check.gd
## Uses a separate, disposable slot and real customer visits.

const Box := preload("res://scripts/environment/delivery_box.gd")

var path := "user://research_test_%d.save" % Time.get_ticks_usec()
var scene
var p
var ui
var shop
var research
var press

func _initialize():
	create_timer(120).timeout.connect(func(): quit(1))
	run.call_deferred()

func boot():
	if scene:
		scene.queue_free()
		await process_frame
		await process_frame
	scene = load("res://scenes/main/main.tscn").instantiate()
	p = scene.get_node("Player")
	p.saves.path = path
	root.add_child(scene)
	for i in 20:
		await physics_frame
	ui = p.controls.unlocks._shop
	shop = p.equipment_shop
	research = p.unlock_manager
	for item in shop.entries:
		if item.id == &"press":
			press = item

func run():
	await boot()
	assert(shop.owns(&"hand") and shop.status(&"glass_10") == shop.Status.AVAILABLE)
	p.lemonade_stand.balance = 20
	assert(not research.begin(press) and shop.purchase(&"press") == shop.Result.LOCKED)
	p.lemonade_stand.balance = 0
	p.controls.open_shop()
	ui.select_tab(0)
	assert(ui.items.has(press))
	assert(not research.begin(ui.items[0]))
	ui.handle_key(KEY_TAB)
	assert(ui.tab == 1 and not ui.items.has(press))
	ui.handle_key(KEY_TAB)
	assert(ui.tab == 2)
	p.controls.unlocks.show_panel(false)
	for i in 5:
		while not p.lemonade_stand.has_space():
			await physics_frame
		assert(p.lemonade_stand.stock_drink(p.CupStation.FilledCup.new(p.preparation_table.cups._drinks.multimesh.mesh)))
	while p.lemonade_stand.total_sold < 5:
		await physics_frame
		if p.lemonade_stand.total_sold == 2:
			assert(p.progression.level == 2 and research.eligible.has(press.id))
			assert(shop.purchase(press.id) == shop.Result.LOCKED)
	print("sales ",shop.balance(), " level ",p.progression.level)
	assert(p.progression.level >= 2)
	p.controls.open_shop()
	ui.select_tab(0)
	ui._selected = ui.items.find(press)
	ui.refresh()
	var coins = shop.balance()
	for i in 3:
		await process_frame
	var event = InputEventScreenTouch.new()
	event.pressed = true
	event.position = ui._buy.get_global_rect().get_center()
	assert(p.controls.unlocks.handle_input(event))
	assert(research.active == press and shop.balance() == coins - press.research_cost)
	for item in ui.items:
		assert(not research.begin(item))
	p.controls.unlocks.show_panel(false)
	for i in 195:
		await physics_frame
	var left = research.seconds_left
	assert(left < 10 and left > 0)
	p.saves.flush()
	await boot()
	print("resumed ",research.seconds_left)
	assert(research.active == press and abs(research.seconds_left-left) < 1)
	assert(shop.balance() == coins - press.research_cost)
	assert(p.progression.lifetime_xp == 50 and not p.progression.reward_sale(5))
	p.controls.open_shop()
	ui.select_tab(1)
	while research.active:
		await physics_frame
	assert(ui.items.has(press) and not shop.owns(&"press"))
	assert(not research.begin(press))
	ui._selected = ui.items.find(press)
	ui._purchase()
	assert(shop.owns(&"press") and shop.balance() == coins - press.price - press.research_cost)
	assert(not p.deliveries.presses.has(&"press"))
	await boot()
	assert(shop.owns(&"press") and research.is_unlocked(&"press"))
	assert(shop.purchase(&"press") == shop.Result.ALREADY_OWNED)
	var d = p.deliveries
	for node in scene.get_children():
		if node is Box:
			assert(not d.held)
			d.carry(node)
	assert(d.held and d.held.item == press)
	p.global_position = Vector3(7,0.05,5)
	p.rotation.y = 0
	for i in 12:
		await physics_frame
	d.open_or_rotate()
	assert(d.preview)
	d.confirm()
	assert(not d.preview and d.held.quantity == 0)
	var pose = d.bodies[&"press"].global_transform
	await boot()
	assert(p.deliveries.bodies[&"press"].global_transform.is_equal_approx(pose))
	assert(p.deliveries.presses.size() == 2)
	for node in scene.get_children():
		assert(not node is Box or node.quantity == 0)
	assert(p.deliveries.held and p.deliveries.held.quantity == 0)
	p.deliveries.dispose()
	p.lemonade_stand.balance = 25
	assert(shop.purchase(&"press_jar") == shop.Result.SUCCESS)
	assert(shop.purchase(&"glass_10") == shop.Result.SUCCESS)
	for node in scene.get_children():
		if node is Box and node.quantity:
			p.deliveries.carry(node)
	p.deliveries.open_or_rotate()
	p.deliveries.stock()
	var count = p.preparation_table.cups.empty_count
	p.saves.flush()
	await boot()
	assert(shop.balance() == 0 and shop.tier(&"press_jar") == 1)
	assert(p.deliveries.presses[&"press"].capacity_units == 10 * p.preparation_table.units_per_cup)
	assert(p.deliveries.held.quantity == 9 and p.preparation_table.cups.empty_count == count)
	var table = p.preparation_table
	table.store_lemons(p.lemon_mountain.fruit_mesh, 1)
	table.move_to_board()
	table.cut_lemon()
	table.squeeze()
	while table.juicer.busy():
		await physics_frame
	table.squeeze()
	p.saves.flush()
	await boot()
	assert(p.preparation_table.stored_count == 0)
	assert(p.preparation_table.juicer.jar_units == p.preparation_table.units_per_cup)
	print("PASS upgrades, supplies, touch and manual cutting")
	print("PASS research, sales, tabs, reload, delivery, blueprint")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	quit()
