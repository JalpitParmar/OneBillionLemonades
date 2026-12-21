extends "res://tests/phase17_check.gd"
## Run with --headless --fixed-fps 60 --script tests/phase19_check.gd
const AUTO := &"automatic_juicer"
const BELT := &"conveyor"


func carry(id: StringName):
	for node in scene.get_children():
		if node is Box and node.unit == id and node.quantity:
			p.deliveries.carry(node)
			return
	assert(false,"Missing delivery")


func place(id: StringName, x: float, turns: int):
	carry(id)
	await aim_at(Vector3(x,0.01,8),Vector3(x,0,6))
	p.camera.rotation.x = -atan(1.55/2.0)
	var d = p.deliveries
	d.open_or_rotate()
	for i in turns:
		d.open_or_rotate()
	d.confirm()
	assert(not d.preview and d.bodies[id].visible)
	d.dispose()
	await physics_frame
	return d.bodies[id]


func upgrade(id: StringName, index: int):
	p.controls.open_shop()
	await process_frame
	await process_frame
	await tap(ui.tabs[2])
	await tap(ui._grid.get_child(shop.upgradeable_machines().find(id)))
	assert(ui.machine == id)
	await tap(ui._grid.get_child(index))
	var cost = shop.price(ui.items[index],id)
	var before = shop.balance()
	await tap(ui._buy)
	assert(shop.balance() == before-cost and cost > 0)
	await tap(ui.close_button)


func run():
	await boot()
	for id in [AUTO,BELT]:
		assert(not research.begin(shop.product(id)))
		assert(shop.purchase(id) == shop.Result.LOCKED)
	p.progression.level = 3
	p.lemonade_stand.balance = 500
	p.lemonade_stand.total_sold = 8
	p._check_unlocks()
	p.controls.open_shop()
	await process_frame
	await process_frame
	for id in [AUTO,BELT]:
		var item = shop.product(id)
		assert(shop.purchase(id) == shop.Result.LOCKED)
		await tap(ui.tabs[1])
		assert(item not in ui.items)
		await tap(ui.tabs[0])
		await tap(ui._grid.get_child(ui.items.find(item)))
		var coins = shop.balance()
		await tap(ui._buy)
		assert(research.active == item and shop.balance() == coins-item.research_cost)
		assert(shop.purchase(id) == shop.Result.LOCKED)
		research._process(item.research_seconds)
		assert(not shop.owns(id))
		await tap(ui.tabs[1])
		await tap(ui._grid.get_child(ui.items.find(item)))
		await tap(ui._buy)
		assert(shop.owns(id) and shop.balance() == coins-item.price-item.research_cost)
	await tap(ui._buy)
	assert(shop.owns(&"conveyor_2"))
	await tap(ui.close_button)
	print("PASS touch research, separate purchase, repeat belt and charges")
	var m = await place(AUTO,14,0)
	var b = await place(BELT,12.075,1)
	var a = await place(&"conveyor_2",10.05,1)
	assert(a.destination == b and b.destination == m)
	# Build a v4 slot with its old free unlock and one stopped lemon.
	var legacy = p.saves._snapshot()
	legacy.version = 4
	legacy.research.completed.erase(BELT)
	legacy.research.paid.erase(BELT)
	for id in legacy.deliveries.belts:
		var old = legacy.deliveries.belts[id]
		old.erase("positions")
		old.enabled = false
		old.loaded = id == BELT
		old.progress = 0.44 if old.loaded else 0.0
		legacy.shop.unit_tiers.erase(id)
	legacy.shop.owned.erase(AUTO)
	legacy.deliveries.placed.erase(AUTO)
	legacy.deliveries.erase("machines")
	legacy.research.completed.erase(AUTO)
	legacy.research.unlocked.erase(AUTO)
	legacy.research.paid.erase(AUTO)
	assert(m.capacity > p.preparation_table.jar_glasses)
	await aim_at(Vector3(14,0,7.28),m.global_position+Vector3.UP)
	await use("FILL GLASS",true)
	assert(not p.carried_drink)
	p._set_carried(1)
	await physics_frame
	await physics_frame
	await use("FEED LEMON",true)
	assert(m.processing and p.lemon_count == 0)
	m._process(6)
	assert(m.units == m.yield_units)
	await use("FILL GLASS",true)
	assert(not p.carried_drink and m.units == m.yield_units)
	assert(shop.purchase(&"glass_10") == shop.Result.SUCCESS)
	carry(&"glass_10")
	p.deliveries.open_or_rotate()
	await physics_frame
	await physics_frame
	await use("STOCK +1",true)
	assert(m.empty_count == 1 and p.deliveries.held.quantity == 9)
	p.rotation.y = PI/2
	p.deliveries.drop()
	await aim_at(Vector3(14,0,7.28),m.global_position+Vector3.UP)
	await use("FILL GLASS",true)
	assert(p.carried_drink and m.empty_count == 0 and m.units == 0)
	p._set_drink(null)
	print("PASS hand feed, whole lemon yield, box stock and manual glass")
	await upgrade(AUTO,0)
	await upgrade(AUTO,1)
	assert(m.capacity == 16 and m.rate == 20)
	for i in m.capacity:
		assert(m.receive(&"lemon"))
		m._process(3)
	assert(m.units == m.capacity*m.units_per_cup and not m.receive(&"lemon"))
	assert(a.capacity == 1 and b.capacity == 1)
	b.enabled = false
	assert(a.receive(&"lemon"))
	a._process(4)
	assert(not a.receive(&"lemon"))
	for size in [2,3]:
		await upgrade(&"conveyor_2",0)
		assert(a.capacity == size and b.capacity == 1)
		assert(a.receive(&"lemon"))
		a._process(4)
		assert(a.positions.size() == size and not a.receive(&"lemon"))
		for i in range(1,size):
			assert(a.positions[i-1]-a.positions[i] >= a.gap()-0.00001)
	assert(p.saves.save_now())
	await boot()
	var d = p.deliveries
	a = d.bodies[&"conveyor_2"]
	b = d.bodies[BELT]
	m = d.bodies[AUTO]
	assert(a.positions.size() == 3 and a.capacity == 3 and a.destination == b)
	assert(b.destination == m and not b.enabled and m.capacity == 16 and m.rate == 20)
	assert(research.is_unlocked(AUTO) and research.is_unlocked(BELT))
	b.enabled = true
	a._process(1)
	b._process(4)
	a._process(4)
	assert(a.positions.size() == 2 and b.loaded and not m.processing)
	m.restock(2)
	m.fill(p)
	b._process(0.1)
	assert(m.processing and not b.loaded)
	m._process(1)
	assert(p.saves.save_now())
	await boot()
	m = p.deliveries.bodies[AUTO]
	assert(m.processing and m.progress >= 0.33 and m.progress < 0.6)
	assert(m.empty_count == 1 and m.units == 15*m.units_per_cup and p.carried_drink)
	m._process(3)
	assert(not m.processing and m.units == 16*m.units_per_cup)
	print("PASS per-unit upgrades, queues, blocked transfer, full tank, resume, save and reload")
	p._set_drink(null)
	p.deliveries.pack(AUTO)
	assert(not m.visible and not p.deliveries.bodies[BELT].destination)
	assert(p.saves.save_now())
	await boot()
	m = p.deliveries.bodies[AUTO]
	assert(not m.visible and m.units == 16*m.units_per_cup and m.empty_count == 1)
	await aim_at(Vector3(14.2,0.01,8),Vector3(14.2,0,6))
	p.camera.rotation.x = -atan(1.55/2.0)
	p.deliveries.open_or_rotate()
	p.deliveries.confirm()
	assert(m.visible and p.deliveries.bodies[BELT].destination == m)
	print("PASS packed tank, stock and juicer placement against existing belt")
	var bytes := var_to_bytes(legacy)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_32(p.saves.MAGIC)
	file.store_buffer(p.saves._digest(bytes))
	file.store_buffer(bytes)
	file.close()
	await boot()
	assert(not p.saves.recovered and not p.saves.blocked)
	b = p.deliveries.bodies[BELT]
	assert(shop.owns(BELT) and b.loaded and b.progress == 0.44 and b.capacity == 1)
	assert(not research.is_unlocked(BELT) and shop.purchase(BELT,&"",true) == shop.Result.LOCKED)
	assert(BELT in shop.upgradeable_machines())
	assert(shop.purchase(&"belt_slots",BELT) == shop.Result.SUCCESS and b.capacity == 2)
	assert(shop.purchase(&"belt_slots",&"conveyor_99") == shop.Result.LOCKED)
	assert(p.saves.save_now())
	assert(research.begin(shop.product(BELT)))
	await boot()
	assert(research.active == shop.product(BELT) and not research.is_unlocked(BELT))
	research._process(16)
	assert(shop.purchase(BELT,&"",true) == shop.Result.SUCCESS)
	print("PASS Phase 18 cargo migration, paid research gate and research reload")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".bak")
	quit()
