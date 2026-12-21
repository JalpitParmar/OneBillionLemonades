extends "res://tests/phase21_check.gd"
## godot --headless --fixed-fps 60 --script tests/phase22_check.gd
const PICKER := &"collector"


func install(id: StringName, z: float, turns: int):
	var d = p.deliveries
	carry(id)
	var center := Vector3(5.05,0,z)
	await aim_at(center+Vector3(2,0.01,0),center)
	p.camera.rotation.x = -atan(1.55/2.0)
	d.open_or_rotate()
	for turn in turns:
		d.open_or_rotate()
	await frames_for_preview()
	assert(d.valid)
	await use("PLACE",true)
	assert(not d.preview)
	d.dispose()
	await physics_frame
	return d.bodies[id]


func run():
	await boot()
	var pile = p.lemon_mountain
	pile.remaining = 14
	var item = shop.product(PICKER)
	assert(not research.begin(item) and shop.purchase(PICKER) == shop.Result.LOCKED)
	p.progression.level = 4
	p.lemonade_stand.total_sold = 10
	p.lemonade_stand.balance = 500
	p._check_unlocks()
	p.controls.open_shop()
	await frames_for_preview()
	await tap(ui.tabs[0])
	await tap(ui._grid.get_child(ui.items.find(item)))
	await tap(ui._buy)
	assert(research.active == item and shop.purchase(PICKER) == shop.Result.LOCKED)
	research._process(16)
	assert(not shop.owns(PICKER))
	await tap(ui.tabs[1])
	await tap(ui._grid.get_child(ui.items.find(item)))
	await tap(ui._buy)
	await tap(ui.close_button)
	assert(shop.owns(PICKER))
	var c = await install(PICKER,-5.2,3)
	assert(not c.enabled and not c.destination)
	await aim_at(Vector3(5.05,0,-3.95),c.position+Vector3.UP)
	await use("START PICKUP",true)
	assert(c.enabled)
	c._process(2)
	assert(not c.stored and c.progress > 0)
	for i in 5:
		c._process(6)
	assert(c.stored == 3 and pile.remaining == 11)
	await use("STOP PICKUP",true)
	assert(not c.enabled)
	await upgrade(PICKER,0)
	await upgrade(PICKER,1)
	assert(c.rate == 15 and c.capacity == 5)
	c._process(4)
	assert(c.stored == 3)
	print("PASS collector research, purchase, placement, touch toggle, timing, limits and upgrades")
	for id in [BELT,AUTO]:
		assert(research.begin(shop.product(id)))
		research._process(20)
		assert(shop.purchase(id) == shop.Result.SUCCESS)
	var belt = await install(BELT,-3.575,3)
	assert(c.destination == belt)
	c.enabled = true
	for level in [1,2,3]:
		if level > 1:
			await upgrade(BELT,0)
		for i in 4:
			c._process(0.1)
			belt._process(4)
		assert(belt.positions.size() == level and c.stored == 3-level)
	c._process(4)
	assert(c.stored == 1)
	belt.enabled = false
	var m = await install(AUTO,-1.65,2)
	assert(belt.destination == m)
	m.units = m.capacity*m.units_per_cup
	belt.enabled = true
	belt._process(3)
	assert(belt.positions.size() == 3 and not m.processing)
	m.restock(2)
	m.fill(p)
	p._set_drink(null)
	belt._process(3)
	assert(m.processing and belt.positions.size() == 2)
	belt._process(4)
	c._process(1)
	assert(belt.positions.size() == 3 and not c.stored)
	m._process(6)
	assert(m.units == m.capacity*m.units_per_cup and not m.processing)
	c._process(4)
	assert(c.stored == 1 and pile.remaining == 9)
	assert(p.saves.save_now())
	await boot()
	c = p.deliveries.bodies[PICKER]
	belt = p.deliveries.bodies[BELT]
	m = p.deliveries.bodies[AUTO]
	pile = p.lemon_mountain
	assert(c.enabled and c.capacity == 5 and c.rate == 15 and c.stored == 1)
	assert(c.destination == belt and belt.destination == m and belt.positions.size() == 3)
	assert(pile.remaining == 9)
	assert(pile.take(8) == 8)
	c._process(4)
	c._process(4)
	assert(c.stored == 2 and pile.remaining == 0 and pile.take(1) == 0)
	p.deliveries.pack(PICKER)
	assert(p.saves.save_now())
	await boot()
	c = p.deliveries.bodies[PICKER]
	assert(not c.visible and c.stored == 2 and p.lemon_mountain.remaining == 0)
	print("PASS all belt levels, full machine, delivery resume, reload, empty pile and packing")
	# Run the reconnected line on normal frame ticks, with the pile depleted.
	var d = p.deliveries
	await aim_at(Vector3(7.05,0.01,-5.12),Vector3(5.05,0,-5.12))
	p.camera.rotation.x = -atan(1.55/2.0)
	d.open_or_rotate()
	for i in 3:
		d.open_or_rotate()
	d.confirm()
	belt = d.bodies[BELT]
	m = d.bodies[AUTO]
	assert(c.destination == belt)
	d.dispose()
	await aim_at(m.position+Vector3(-1.3,0.01,0),m.position+Vector3.UP)
	await use("FILL GLASS",true)
	assert(p.carried_drink)
	for i in 340:
		await process_frame
	assert(not m.has_room() and not m.processing)
	assert(c.stored == 1 and belt.positions.size() == 3 and p.lemon_mountain.remaining == 0)
	print("PASS touch pour and real-time collector to belt to juicer refill")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".bak")
	quit()
