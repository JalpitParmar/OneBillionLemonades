extends RefCounted
## Validate decoded values before touching the scene. Only optional fields get defaults.

const Collector := preload("res://scripts/environment/lemon_collector.gd")
const Automatic := preload("res://scripts/environment/automatic_juicer.gd")


static func _amount(value: Variant, limit: int) -> bool:
	return value is int and value >= 0 and value <= limit


static func _number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))


static func _pose(value: Variant) -> bool:
	# Small floating-point drift from repeated rotations also reached parked gear.
	if not value is Transform3D or not value.is_finite():
		return false
	var axes: Basis = value.basis
	if absf(axes.determinant()-1.0) > 0.001:
		return false
	var rigid := axes.orthonormalized()
	return axes.x.distance_to(rigid.x) < 0.001 and axes.y.distance_to(rigid.y) < 0.001 and axes.z.distance_to(rigid.z) < 0.001


static func valid(data: Dictionary, player) -> bool:
	data.merge({"ready": false, "squeezed": 0, "jar": &"", "pose": player.global_transform,
		"pitch": player.camera.rotation.x})
	for key in ["level", "xp", "lifetime", "sold", "balance", "squeezed"]:
		if not data.get(key) is int or data[key] < 0:
			return false
	if data.level < 1 or not _pose(data.pose) or not _number(data.pitch):
		return false
	for key in ["pad", "drink", "fresh", "half", "ready"]:
		if not data.get(key) is bool:
			return false
	var limits := {"stock": player.lemonade_stand.SLOTS, "empty": player.CupStation.MAX_STOCK,
		"whole": 1, "hands": 1}
	for key in limits:
		if not _amount(data.get(key), limits[key]):
			return false
	if (data.ready and (data.empty == 0 or data.pad)) or (data.fresh and not data.drink):
		return false
	for key in ["shop", "deliveries", "research"]:
		if not data.get(key) is Dictionary:
			return false
	if not data.get("dropped", []) is Array:
		return false
	for point in data.get("dropped", []):
		if not point is Vector3 or not point.is_finite() or absf(point.y - 0.106) > 0.09:
			return false
	if data.version >= 7 and not _amount(data.get("supply"),1000000000):
		return false
	var shop = player.equipment_shop
	var research: Dictionary = data.research
	if not research.get("completed") is Array or not research.get("active") is StringName:
		return false
	for key in ["eligible", "unlocked", "completed"]:
		if not research.get(key, []) is Array:
			return false
		for id in research.get(key, []):
			if not id is StringName:
				return false
	if not research.get("paid", {}) is Dictionary or not _number(research.get("seconds")):
		return false
	for cost in research.get("paid", {}).values():
		if not cost is int or cost < 0:
			return false
	if data.version <= 9 and not _retire_supplier(data):
		return false
	# Older saves unlocked belts at eight sales without paid research.
	for id in [&"conveyor",&"automatic_juicer",&"hopper"]:
		if id not in research.completed:
			research.get("unlocked",[]).erase(id)
	# The starting jar no longer needs its own research. Retire the old timer.
	if research.active == &"juice_jar":
		research.active = &""
		research.seconds = 0.0
		research.duration = 0
	if research.active != &"":
		var project = shop.product(research.active)
		if not project or project.research_seconds <= 0 or research.active in research.completed or research.active in research.get("unlocked", []):
			return false
		var duration: Variant = research.get("duration", project.research_seconds)
		if not duration is int or duration <= 0 or research.seconds <= 0 or research.seconds > duration:
			return false
	var inventory: Dictionary = data.shop
	if not inventory.get("owned") is Array or not inventory.get("tiers", {}) is Dictionary:
		return false
	if not inventory.get("unit_tiers", {}) is Dictionary:
		return false
	var owned := {}
	for id in inventory.owned:
		if not id is StringName:
			return false
		if id == &"table":
			continue
		var item = shop.product(id)
		if not item or item.supply:
			return false
		if not item.machine.is_empty():
			continue # Legacy saves also listed maxed upgrades.
		# Phase 18 ownership survives even before the player researches additional belts.
		if item.id in [&"left_bend",&"right_bend"] and &"conveyor" not in research.completed:
			return false
		if item.research_seconds and item.id not in research.completed and item.id != &"conveyor":
			return false
		owned[id] = true
	if not owned.has(&"hand"):
		return false
	var capacities := {}
	for unit in owned.keys() + [&"table"]:
		var levels: Variant = inventory.get("unit_tiers", {}).get(unit, inventory.get("tiers", {}))
		if not levels is Dictionary:
			return false
		for entry in shop.entries:
			if entry.machine != shop.unit_type(unit):
				continue
			var level: Variant = levels.get(entry.id, 0)
			if not _amount(level, entry.capacities.size() - 1):
				return false
			if level and entry.research_seconds and entry.id not in research.completed:
				return false
			if not capacities.has(unit):
				capacities[unit] = {}
			capacities[unit][entry.id] = entry.capacities[level]
	if not _amount(data.get("stored"), capacities.table.holding) or not _amount(data.get("halves"), capacities.table.halves):
		return false
	if not _amount(data.get("filled"), capacities.table.finished):
		return false
	return _physical(data, player, owned, capacities)


static func _physical(data: Dictionary, player, owned: Dictionary, capacities: Dictionary) -> bool:
	var d: Dictionary = data.deliveries
	d.merge({"carrier": player.HANDS, "preview": false, "angle": 0.0, "steering": 0.0})
	if not d.get("boxes") is Array or not d.preview is bool or not _number(d.angle) or not _number(d.steering):
		return false
	for key in ["placed", "contents", "jars"]:
		if not d.get(key) is Dictionary:
			return false
	var collector: Variant = d.get("collector",{})
	if not collector is Dictionary:
		return false
	if not collector.is_empty():
		if not owned.has(&"collector") or not collector.get("enabled") is bool:
			return false
		if not _amount(collector.get("stored"),capacities.collector.collector_store):
			return false
		if not _number(collector.get("progress")) or collector.progress < 0 or collector.progress >= 1:
			return false
	var machines: Variant = d.get("machines",{})
	if not machines is Dictionary:
		return false
	var attached := {}
	for id in machines:
		if id not in [&"automatic_juicer",&"hopper"] or not owned.has(id):
			return false
		var machine: Variant = machines[id]
		if not machine is Dictionary or not machine.get("processing") is bool:
			return false
		var bonus := 0
		var links: Variant = machine.get("attachments",{})
		if not links is Dictionary:
			return false
		for port in links:
			var tank: Variant = links[port]
			if not port is StringName or not Automatic.PORTS.has(port) or not tank is StringName:
				return false
			if attached.has(tank) or not owned.has(tank) or player.equipment_shop.unit_type(tank) != &"juice_tank":
				return false
			if not _pose(d.placed.get(id)) or not _pose(d.placed.get(tank)):
				return false
			var dock: Transform3D = d.placed[id] * Automatic.PORTS[port]
			var pose: Transform3D = d.placed[tank]
			if pose.origin.distance_to(dock.origin) > 0.01 or not pose.basis.is_equal_approx(dock.basis):
				return false
			attached[tank] = true
			bonus += capacities[tank].extra_size
		if id == &"hopper" and not _amount(machine.get("queued"),capacities[id].hopper_limit):
			return false
		var built_in: int = capacities[id].hopper_tank if id == &"hopper" else capacities[id].tank_size
		var maximum: int = (built_in + bonus) * player.preparation_table.units_per_cup
		if not _amount(machine.get("units"),maximum) or not _amount(machine.get("empty"),player.CupStation.MAX_STOCK):
			return false
		if not _number(machine.get("progress")) or machine.progress < 0 or machine.progress >= 1:
			return false
		if id == &"hopper" and machine.processing != (machine.queued > 0 and machine.units+2*player.preparation_table.units_per_half <= maximum):
			return false
		if not machine.processing and machine.progress != 0:
			return false
	var belts: Variant = d.get("belts",{})
	if not belts is Dictionary:
		return false
	for id in belts:
		if not owned.has(id) or player.equipment_shop.unit_type(id) != &"conveyor":
			return false
		var state: Variant = belts[id]
		if not state is Dictionary or not state.get("enabled") is bool:
			return false
		if not state.get("compatible") is Array or state.compatible not in [[],[&"lemon"],[&"glass"],[&"lemon",&"glass"]]:
			return false
		if data.version < 8 and state.compatible == [&"lemon"]:
			state.compatible = [&"lemon",&"glass"]
		if data.version >= 8 and not state.get("kind") is StringName:
			return false
		if state.get("kind",&"lemon") not in [&"lemon",&"glass"]:
			return false
		for key in ["length","speed"]:
			if not _number(state.get(key)):
				return false
		if state.length < 1 or state.length > 3 or state.speed < 0.05 or state.speed > 3:
			return false
		if data.version < 5 and not state.has("positions"):
			if not state.get("loaded") is bool or not _number(state.get("progress")):
				return false
			state.positions = [state.progress] if state.loaded else []
		if not state.get("positions") is Array or state.positions.size() > capacities[id].belt_slots:
			return false
		if data.version >= 8 and not state.positions.is_empty() and state.kind not in state.compatible:
			return false
		if player.equipment_shop.product_id(id) in [&"left_bend",&"right_bend"] and not is_equal_approx(state.length,Collector.Belt.RADIUS*PI/2):
			return false
		var limit := 1.0
		for position in state.positions:
			if not _number(position) or position < 0 or position > 1 or position > limit+0.00001:
				return false
			limit = position - 0.32/(state.length-0.32)
	var used := {}
	var holding: int = int(data.half) + data.hands + int(data.drink)
	var preview_ok := false
	for id in d.placed:
		if not owned.has(id) or not _pose(d.placed[id]):
			return false
		if id == &"collector" and (collector.is_empty() or not Collector.in_range(d.placed[id],player.lemon_mountain)):
			return false
		if player.equipment_shop.unit_type(id) == &"juice_tank" and not attached.has(id):
			return false
		if id in [&"automatic_juicer",&"hopper"] and not machines.has(id):
			return false
		if player.equipment_shop.unit_type(id) == &"conveyor" and not belts.has(id):
			return false
		used[id] = true
	for box in d.boxes:
		if not box is Dictionary or not box.get("id") is StringName or not box.get("opened") is bool or not box.has("pose"):
			return false
		var entry = player.equipment_shop.product(box.id)
		if not entry or not _amount(box.get("quantity"), entry.quantity):
			return false
		if not entry.supply:
			if not owned.has(box.id):
				return false
			if box.quantity:
				if used.has(box.id):
					return false
				used[box.id] = true
		if box.pose == null:
			holding += 1
			preview_ok = box.quantity > 0 and box.opened and not entry.supply
		elif not _pose(box.pose):
			return false
	if d.preview and not preview_ok:
		return false
	var carriers := {player.BUCKET_ID: player.bucket_capacity, player.CART_ID: player.cart_capacity}
	for id in d.contents:
		if not owned.has(id) or not carriers.has(id) or not _amount(d.contents[id], carriers[id]):
			return false
	if not d.carrier is StringName or not data.jar is StringName:
		return false
	if d.carrier != player.HANDS:
		if used.has(d.carrier) or not d.contents.has(d.carrier):
			return false
		holding += 1
		used[d.carrier] = true
	for id in owned:
		if id != &"hand" and not used.has(id):
			return false
	for id in d.jars:
		var jar: Variant = d.jars[id]
		if not owned.has(id) or not capacities.has(id) or not jar is Dictionary:
			return false
		if not _amount(jar.get("pending", 0), 12 * player.preparation_table.units_per_half):
			return false
		if jar.has("inventory"):
			var stock: Variant = jar.inventory
			if id == &"hand" or not stock is Dictionary:
				return false
			# Legacy tables could contain four lemons before tray upgrades existed.
			var tray := maxi(player.PreparationTable.DEFAULT_TRAY, capacities[id].press_holding)
			if not _amount(stock.get("stored"), tray) or not _amount(stock.get("filled"), capacities[id].press_finished):
				return false
			if not _amount(stock.get("empty"), player.CupStation.MAX_STOCK) or not _amount(stock.get("squeezed"), 9223372036854775807):
				return false
			if not stock.get("pad") is bool or not stock.get("ready") is bool or (stock.ready and (stock.pad or not stock.empty)):
				return false
		var glasses: int = capacities[id].juice_jar if id == &"hand" else capacities[id].press_jar
		if not jar.get("loaded") is bool or not _amount(jar.get("units"), glasses * player.preparation_table.units_per_cup):
			return false
	if data.jar != &"":
		if not d.jars.has(data.jar) or (used.has(data.jar) and not d.placed.has(data.jar)):
			return false
		holding += 1
	return holding <= 1


static func _retire_supplier(data: Dictionary) -> bool:
	const ID := &"glass_supply"
	var research: Dictionary = data.research
	var shop: Dictionary = data.shop
	var delivery: Dictionary = data.deliveries
	if not shop.get("owned") is Array or not shop.get("unit_tiers", {}) is Dictionary:
		return false
	var levels: Variant = shop.get("unit_tiers", {}).get(ID, {})
	var machine: Variant = delivery.get("supply_machine", {})
	if not levels is Dictionary or not machine is Dictionary or not _amount(machine.get("stored", 0), 100):
		return false
	if not delivery.get("boxes") is Array or not delivery.get("placed") is Dictionary:
		return false
	var refund: int = research.get("paid", {}).get(ID, 0)
	if ID in shop.owned:
		refund += 30
		for upgrade in [&"glass_store", &"glass_rate"]:
			var level: Variant = levels.get(upgrade, 0)
			if not _amount(level, 2):
				return false
			refund += [0, 10, 30][level]
	var pose: Variant = delivery.placed.get(ID)
	for box in delivery.boxes.duplicate():
		if not box is Dictionary or not box.get("id") is StringName:
			return false
		if box.id != ID:
			continue
		if box.get("pose") == null:
			delivery.preview = false
		if pose == null:
			pose = box.get("pose")
		delivery.boxes.erase(box)
	var stored: int = machine.get("stored", 0)
	while stored > 0:
		var count := mini(50, stored)
		delivery.boxes.append({"id": &"glass_50", "quantity": count, "opened": true, "pose": pose})
		stored -= count
		var origin: Transform3D = data.pose if pose == null else pose
		pose = origin.translated_local(Vector3(0.7, 0, 0))
	delivery.placed.erase(ID)
	delivery.erase("supply_machine")
	shop.get("unit_tiers", {}).erase(ID)
	for id in [ID, &"glass_store", &"glass_rate"]:
		shop.owned.erase(id)
		for key in ["eligible", "unlocked", "completed"]:
			research.get(key, []).erase(id)
		research.get("paid", {}).erase(id)
	if research.active == ID:
		research.active = &""
		research.seconds = 0.0
		research.duration = 0
	data.balance += refund
	return true
