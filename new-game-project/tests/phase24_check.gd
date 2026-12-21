extends "res://tests/phase23_check.gd"
## godot --headless --fixed-fps 60 --script tests/phase24_check.gd
const HOP := &"hopper"
const PICK := &"collector"


func run():
	await boot()
	var legacy = p.saves._snapshot()
	legacy.version = 8
	for key in ["eligible","unlocked"]:
		for id in [HOP,&"hopper_rate",&"hopper_tank",&"hopper_limit"]:
			legacy.research[key].erase(id)
	var bytes := var_to_bytes(legacy)
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_32(p.saves.MAGIC)
	file.store_buffer(p.saves._digest(bytes))
	file.store_buffer(bytes)
	file.close()
	await boot()
	assert(not p.saves.blocked and not p.saves.recovered)
	var item = shop.product(HOP)
	assert(not research.begin(item) and shop.purchase(HOP) == shop.Result.LOCKED)
	var stand = p.lemonade_stand
	stand.balance = 600
	stand.total_sold = 12
	p.progression.level = 4
	p._check_unlocks()
	p.controls.open_shop()
	await frames_for_preview()
	await tap(ui.tabs[0])
	await tap(ui._grid.get_child(ui.items.find(item)))
	await tap(ui._buy)
	assert(research.active == item and shop.purchase(HOP) == shop.Result.LOCKED)
	research._process(20)
	assert(not shop.owns(HOP))
	await tap(ui.tabs[1])
	await tap(ui._grid.get_child(ui.items.find(item)))
	await tap(ui._buy)
	await tap(ui.close_button)
	assert(shop.owns(HOP) and stand.balance == 600-item.price-item.research_cost)
	for id in [PICK,BELT,TANK]:
		assert(research.begin(shop.product(id)))
		research._process(20)
	for id in [PICK,BELT,LEFT,RIGHT,TANK,&"glass_10"]:
		assert(shop.purchase(id) == shop.Result.SUCCESS)
	var c = await install(PICK,5.05,-5.2,true,3)
	var a = await install(BELT,5.05,-3.575,true,3)
	var l = await install(LEFT,5.05,-1.75,false,1)
	var r = await install(RIGHT,6.675,-1.75,true,0)
	var h = await install(HOP,6.675,-0.025,true,2)
	assert(c.destination == a and a.destination == l and l.destination == r and r.destination == h)
	assert(not h.accepts_glass_line() and not h.receive(&"glass"))
	carry(TANK)
	await aim_at(Vector3(4.675,0.01,1.375),Vector3(6.675,0,1.375))
	p.camera.rotation.x = -atan(1.55/2.0)
	p.deliveries.open_or_rotate()
	await frames_for_preview()
	await use("ATTACH",true)
	p.deliveries.dispose()
	assert(h.capacity == 24 and h.tanks.size() == 1)
	for i in 3:
		await upgrade(HOP,i)
	await upgrade(TANK,0)
	assert(h.input_limit == 5 and h.rate == 24 and h.capacity == 30)
	print("PASS research, placement, straight and both turns, attached tank and four upgrades")
	var front = h.position+Vector3(-1.3,0,0)
	var tap_at = h.to_global(Vector3(0.43,0.6,0.4))
	await aim_at(front,tap_at)
	await use("FILL GLASS",true)
	assert(h.units == 0 and not p.carried_drink)
	var pile = p.lemon_mountain
	await aim_at(pile.position+Vector3(-3.75,0,0),pile.position+Vector3.UP)
	await use("COLLECT",true)
	await aim_at(front,h.global_position+Vector3.UP*1.48)
	await use("FEED LEMON",true)
	assert(h.queued == 1 and h.processing and h.units == 0 and not p.lemon_count)
	for i in 165:
		await physics_frame
	assert(h.units == h.units_per_cup and not h.processing)
	await aim_at(front,tap_at)
	await use("FILL GLASS",true)
	assert(h.units == h.units_per_cup and not h.empty_count)
	carry(&"glass_10")
	p.deliveries.open_or_rotate()
	await frames_for_preview()
	for i in 10:
		await use("STOCK +1",true)
	p.deliveries.dispose()
	assert(h.empty_count == 10)
	print("PASS hand collection, timed pressing, insufficient juice, missing glass and box stock")
	var before = pile.remaining
	var coins = shop.balance()
	await aim_at(c.position+Vector3(-1.3,0,0),c.position+Vector3.UP)
	await use("START PICKUP",true)
	for i in 1200:
		await physics_frame
		if h.processing and h.progress > 0.3:
			break
	assert(h.processing and h.queued == 1 and h.units == h.units_per_cup)
	assert(p.saves.save_now())
	await boot()
	var d = p.deliveries
	h = d.bodies[HOP]
	stand = p.lemonade_stand
	assert(not p.saves.recovered and not p.saves.blocked)
	assert(h.processing and h.progress > 0.3 and h.queued == 1 and h.capacity == 30)
	assert(d.bodies[RIGHT].destination == h and d.bodies[LEFT].destination == d.bodies[RIGHT])
	assert(h.tanks.right == d.bodies[TANK] and h.empty_count == 10)
	for i in 600:
		await physics_frame
		if h.units >= 3*h.units_per_cup:
			break
	assert(h.units == 3*h.units_per_cup and p.lemon_mountain.remaining <= before-2)
	assert(stand.total_sold == 12 and shop.balance() == coins and not p.progression.lifetime_xp)
	var rack = p.preparation_table.cups
	await aim_at(front,tap_at)
	for i in 2:
		await use("FILL GLASS",true)
	assert(rack.filled_count == 2 and h.empty_count == 8 and h.units == h.units_per_cup and not p.carried_drink)
	assert(p.saves.save_now())
	await boot()
	d = p.deliveries
	h = d.bodies[HOP]
	stand = p.lemonade_stand
	var table = p.preparation_table
	assert(table.cups.filled_count == 2 and h.empty_count == 8)
	await aim_at(front,tap_at)
	await use("TAKE GLASS",true)
	await aim_at(stand.to_global(Vector3(0,0,-1.3)),stand.sales_target.global_position)
	await use("STOCK",true)
	assert(stand.available_cups == 1 and stand.total_sold == 12 and shop.balance() == coins)
	for i in 1200:
		await physics_frame
		if stand.total_sold == 13:
			break
	assert(stand.total_sold == 13 and shop.balance() == coins+stand.selling_price)
	assert(p.progression.lifetime_xp == p.progression.xp_per_sale and stand.get_node("Inventory").text.contains("13 / 1,000,000,000"))
	print("PASS timed collection through both corners, mid-cycle restore, full rack, sale, XP and board")
	d.bodies[PICK].enabled = false
	while h.has_room():
		if not h.queued:
			assert(h.receive(&"lemon"))
		h._process(3)
	for i in h.input_limit-h.queued:
		assert(h.receive(&"lemon"))
	assert(not h.receive(&"lemon") and not h.processing)
	var full = h.units
	h._process(10)
	assert(h.units == full and h.queued == 5)
	assert(p.saves.save_now())
	await boot()
	h = p.deliveries.bodies[HOP]
	assert(h.units == full and h.queued == 5 and not h.processing)
	assert(h.amount_in(h.tanks.right) == 10*h.units_per_cup)
	await aim_at(front,tap_at)
	await use("FILL GLASS",true)
	assert(h.processing and h.units == full-h.units_per_cup)
	h._process(3)
	assert(h.units == full and h.queued == 4)
	print("PASS full integrated and attached tanks, blocked input and resumed production")
	assert(p.lemonade_stand.total_sold == 13 and p.progression.lifetime_xp == p.progression.xp_per_sale)
	assert(research.begin(shop.product(AUTO)))
	research._process(20)
	assert(shop.purchase(AUTO) == shop.Result.SUCCESS)
	var small = await install(AUTO,13,5,true,3)
	assert(small.capacity == 12 and small.accepts_glass_line() and not h.accepts_glass_line())
	await upgrade(TANK,0)
	assert(h.capacity == 32 and h.units == full and small.capacity == 12)
	assert(p.saves.save_now())
	await boot()
	h = p.deliveries.bodies[HOP]
	small = p.deliveries.bodies[AUTO]
	assert(h.capacity == 32 and h.tanks.right.capacity == 12 and small.tanks.is_empty())
	assert(p.lemonade_stand.total_sold == 13 and p.progression.lifetime_xp == p.progression.xp_per_sale)
	print("PASS version 8 migration, paid progress reload and independent juicer models")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".bak")
	quit()
