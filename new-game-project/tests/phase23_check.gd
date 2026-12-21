extends "res://tests/phase21_check.gd"
## godot --headless --fixed-fps 60 --script tests/phase23_check.gd
const SUPPLY := &"glass_supply"
const LEFT := &"left_bend"
const RIGHT := &"right_bend"
const LAST := &"conveyor_2"


func install(id: StringName, x: float, z: float, from_right: bool, turns: int):
	carry(id)
	var center := Vector3(x,0,z)
	var d = p.deliveries
	await aim_at(center+Vector3(2 if from_right else -2,0.01,0),center)
	p.camera.rotation.x = -atan(1.55/2.0)
	d.open_or_rotate()
	for i in turns:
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
	assert(shop.product(SUPPLY) == null)
	assert(shop.product(LEFT) and shop.product(RIGHT))
	var legacy = p.saves._snapshot()
	legacy.version = 9
	legacy.shop.owned.append(SUPPLY)
	legacy.shop.unit_tiers[SUPPLY] = {&"glass_store": 2, &"glass_rate": 1}
	legacy.research.paid[SUPPLY] = 8
	legacy.research.completed.append(SUPPLY)
	legacy.deliveries.placed[SUPPLY] = Transform3D(Basis.IDENTITY, Vector3(4, 0, 3))
	legacy.deliveries.supply_machine = {"stored": 73, "enabled": true, "progress": 0.5}
	var balance: int = legacy.balance
	assert(p.saves.SaveCheck.valid(legacy, p))
	assert(legacy.balance == balance + 78 and SUPPLY not in legacy.shop.owned)
	var glasses := 0
	for box in legacy.deliveries.boxes:
		if box.id == &"glass_50":
			glasses += box.quantity
	assert(glasses == 73 and SUPPLY not in legacy.deliveries.placed)
	assert(p.saves.SaveCheck.valid(legacy, p) and legacy.balance == balance + 78)
	print("PASS supplier retirement, refund, stored glasses and conveyor corners")
	quit()
