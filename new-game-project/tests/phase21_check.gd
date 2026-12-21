extends "res://tests/phase19_check.gd"
## godot --headless --fixed-fps 60 --script tests/phase21_check.gd
const TANK := &"juice_tank"
const SECOND_TANK := &"juice_tank_2"


func dock(id: StringName, rear: bool):
	var d = p.deliveries
	if not d.held:
		carry(id)
	var point := Vector3(14.42,0,5) if rear else Vector3(15.4,0,6)
	await aim_at(point+Vector3(0,0.01,-2 if rear else 2),point)
	p.camera.rotation.x = -atan(1.55/2.0)
	d.open_or_rotate()
	if rear:
		assert(not d.valid)
		for i in 3:
			d.open_or_rotate()
	d.update_preview()
	assert(d.valid)
	await frames_for_preview()
	await use("ATTACH",true)
	assert(not d.preview and d.bodies[id].visible)
	d.dispose()
	await physics_frame


func frames_for_preview():
	for i in 3:
		await physics_frame


func run():
	await boot()
	var tank = shop.product(TANK)
	assert(not research.begin(tank) and shop.purchase(TANK) == shop.Result.LOCKED)
	p.progression.level = 3
	p.lemonade_stand.total_sold = 8
	p.lemonade_stand.balance = 300
	p._check_unlocks()
	assert(research.begin(shop.product(AUTO)))
	research._process(20)
	assert(shop.purchase(AUTO) == shop.Result.SUCCESS)
	var m = await place(AUTO,14,0)
	# Simulate a pre-attachment version 5 save with a juicer.
	var legacy = p.saves._snapshot()
	legacy.version = 5
	legacy.deliveries.machines[AUTO].erase("attachments")
	legacy.research.eligible.erase(TANK)
	var bytes := var_to_bytes(legacy)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_32(p.saves.MAGIC)
	file.store_buffer(p.saves._digest(bytes))
	file.store_buffer(bytes)
	file.close()
	await boot()
	m = p.deliveries.bodies[AUTO]
	assert(not p.saves.recovered and m.capacity == 12 and m.tanks.is_empty())
	tank = shop.product(TANK)
	print("PASS version 5 juicer migration")
	p.controls.open_shop()
	await frames_for_preview()
	await tap(ui.tabs[0])
	await tap(ui._grid.get_child(ui.items.find(tank)))
	await tap(ui._buy)
	assert(research.active == tank and shop.purchase(TANK) == shop.Result.LOCKED)
	research._process(12)
	assert(not shop.owns(TANK))
	await tap(ui.tabs[1])
	await tap(ui._grid.get_child(ui.items.find(tank)))
	var balance = shop.balance()
	await tap(ui._buy)
	await tap(ui._buy)
	assert(shop.balance() == balance-50 and shop.owns(SECOND_TANK))
	await tap(ui.close_button)
	print("PASS tank research, separate purchase and repeat touch purchase")
	var d = p.deliveries
	carry(TANK)
	await aim_at(Vector3(10,0,8),Vector3(10,0,6))
	d.open_or_rotate()
	d.confirm()
	assert(not d.valid and d.preview and m.capacity == 12)
	d.cancel()
	for i in 12:
		assert(m.receive(&"lemon"))
		m._process(6)
	assert(not m.has_room())
	var total = m.units
	await dock(TANK,false)
	assert(m.units == total and m.capacity == 20 and m.has_room())
	await dock(SECOND_TANK,true)
	assert(m.capacity == 28 and m.tanks.size() == 2)
	assert(m.receive(&"lemon"))
	d.pack(TANK)
	assert(not d.held)
	m._process(6)
	while m.has_room():
		assert(m.receive(&"lemon"))
		m._process(6)
	assert(m.units == 28*m.units_per_cup and not m.receive(&"lemon"))
	d.pack(SECOND_TANK)
	d.pack(AUTO)
	assert(not d.held and m.tanks.size() == 2)
	m.restock(12)
	m.fill(p)
	assert(p.carried_drink and m.units == 27*m.units_per_cup)
	p._set_drink(null)
	assert(m.receive(&"lemon"))
	m._process(6)
	assert(m.units == 28*m.units_per_cup)
	assert(p.saves.save_now())
	print("PASS invalid placement, two ports, overflow, full stop, manual fill and resume")
	await boot()
	d = p.deliveries
	m = d.bodies[AUTO]
	assert(not p.saves.recovered and m.tanks.size() == 2 and m.capacity == 28)
	assert(m.tanks.right == d.bodies[TANK] and m.tanks.rear == d.bodies[SECOND_TANK])
	assert(m.units == 28*m.units_per_cup and m.amount_in(m.tanks.right) == 8*m.units_per_cup)
	var bad = p.saves._snapshot()
	bad.deliveries.machines[AUTO].attachments.rear = TANK
	assert(not p.saves.SaveCheck.valid(bad,p))
	await upgrade(AUTO,0)
	assert(m.capacity == 32 and m.units == 28*m.units_per_cup)
	for i in 4:
		m.fill(p)
		p._set_drink(null)
	assert(m.amount_in(m.tanks.rear) == 0)
	var rear = m.tanks.rear
	await aim_at(rear.position+Vector3(0,0.01,-1.25),rear.position+Vector3.UP)
	assert(p.controls._action == "HOLD TO PACK" and p.controls._interact.visible)
	var button = p.controls._interact.get_global_rect().get_center()
	touch(button,true)
	for i in 66:
		await physics_frame
	touch(button,false)
	assert(d.held and m.capacity == 24 and m.units == 24*m.units_per_cup)
	assert(p.saves.save_now())
	await boot()
	m = p.deliveries.bodies[AUTO]
	assert(p.deliveries.held.unit == SECOND_TANK and m.capacity == 24 and m.tanks.size() == 1)
	await dock(SECOND_TANK,true)
	assert(m.capacity == 32 and m.units == 24*m.units_per_cup)
	print("PASS attachment reload, invalid link rejection, upgrade, safe packing and reattachment")
	await upgrade(TANK,0)
	assert(m.tanks.right.capacity == 10 and m.tanks.rear.capacity == 8)
	assert(m.units == 24*m.units_per_cup and m.capacity == 34)
	await upgrade(TANK,0)
	await upgrade(SECOND_TANK,0)
	assert(m.capacity == 38 and m.units == 24*m.units_per_cup)
	assert(shop.purchase(&"extra_size",TANK) == shop.Result.ALREADY_OWNED)
	for i in 14:
		assert(m.receive(&"lemon"))
		m._process(6)
	assert(not m.has_room() and p.saves.save_now())
	await boot()
	m = p.deliveries.bodies[AUTO]
	assert(m.capacity == 38 and m.units == 38*m.units_per_cup)
	assert(m.tanks.right.capacity == 12 and m.tanks.rear.capacity == 10)
	m.fill(p)
	assert(m.units == 37*m.units_per_cup and m.amount_in(m.tanks.rear) == 9*m.units_per_cup)
	print("PASS independent 8/10/12 tank upgrades, full reload and deduction")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".bak")
	quit()
