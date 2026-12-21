extends RefCounted
## One player's session inventory. The shared catalogue only describes the items.

const UnlockManager := preload("res://scripts/player/unlock_manager.gd")
const Table := preload("res://scripts/environment/preparation_table.gd")
const Entry := preload("res://scripts/player/unlock_entry.gd")
const LemonadeStand := preload("res://scripts/environment/lemonade_stand.gd")

signal purchased(id: StringName, unit: StringName)

enum Status { LOCKED, AVAILABLE, PURCHASED }
enum Result { SUCCESS, LOCKED, ALREADY_OWNED, INSUFFICIENT_FUNDS, INVALID_ITEM, NO_SPACE }

var entries: Array[Entry] = []
var _unlocks: UnlockManager
var _table: Table
# Unit IDs stay with boxes and placed bodies. The first unit keeps its legacy ID.
var _tiers: Dictionary[StringName, Dictionary] = {}
var _stand: LemonadeStand
var _owned: Dictionary[StringName, bool] = {&"hand": true, &"table": true}
var delivery_space: Callable
var juicers: Dictionary[StringName,Node] = {}
var _catalogue: Dictionary[StringName, Entry] = {}
const EFFECTS := {&"hopper_rate": &"hopper", &"hopper_tank": &"hopper", &"hopper_limit": &"hopper",
	&"extra_size": &"juice_tank", &"collector_rate": &"collector", &"collector_store": &"collector",
	&"belt_slots": &"conveyor", &"tank_size": &"automatic_juicer", &"motor": &"automatic_juicer",
	&"holding": &"table", &"halves": &"table", &"finished": &"table",
	&"juice_jar": &"hand", &"press_jar": &"press", &"press_holding": &"press", &"press_finished": &"press"}


func _init(unlocks: UnlockManager, stand: LemonadeStand, table: Table) -> void:
	_table = table
	_unlocks = unlocks
	_stand = stand
	for entry in unlocks.entries:
		if entry and not entry.id.is_empty() and (entry.id == &"hand" or entry.price > 0 or not entry.capacities.is_empty()):
			if not entry.capacities.is_empty():
				if EFFECTS.get(entry.id) != entry.machine or entry.upgrade_prices.size() != entry.capacities.size() - 1:
					continue
				var limit := 10 if entry.id in [&"juice_jar", &"press_jar"] else Table.MAX_STORAGE
				if entry.id in [&"tank_size", &"motor", &"extra_size", &"collector_rate", &"collector_store", &"hopper_rate", &"hopper_limit", &"hopper_tank"]:
					limit = 100
				var previous := 0
				for capacity in entry.capacities:
					if capacity <= previous or capacity > limit:
						previous = -1
						break
					previous = capacity
				if previous < 0:
					continue
				if owns(entry.machine):
					_apply_capacity(entry, entry.machine, 0)
			entries.append(entry)
			_catalogue[entry.id] = entry


func product_id(unit: StringName) -> StringName:
	for bend in [&"left_bend",&"right_bend"]:
		var prefix := String(bend)+"_"
		if unit == bend or (String(unit).begins_with(prefix) and String(unit).trim_prefix(prefix).is_valid_int()):
			return bend
	return unit_type(unit)


func unit_type(unit: StringName) -> StringName:
	if unit in [&"left_bend",&"right_bend"] or String(unit).begins_with("left_bend_") or String(unit).begins_with("right_bend_"):
		return &"conveyor"
	if String(unit).begins_with("juice_tank_") and String(unit).trim_prefix("juice_tank_").is_valid_int():
		return &"juice_tank"
	if String(unit).begins_with("conveyor_") and String(unit).trim_prefix("conveyor_").is_valid_int():
		return &"conveyor"
	if String(unit).begins_with("press_") and String(unit).trim_prefix("press_").is_valid_int():
		return &"press"
	return unit


func product(unit: StringName) -> Entry:
	return _catalogue.get(product_id(unit))


func machine_name(unit: StringName) -> String:
	if unit == &"table":
		return _catalogue[&"hand"].title
	var item := product(unit)
	if not item:
		return ""
	if item.id in [&"left_bend",&"right_bend"]:
		return item.title if unit == item.id else item.title+" #"+String(unit).get_slice("_",2)
	if item.id == &"juice_tank":
		return "Juice tank #" + ("1" if unit == item.id else String(unit).trim_prefix("juice_tank_"))
	if item.id == &"conveyor":
		return item.title if unit == item.id else "Conveyor #%s" % String(unit).trim_prefix("conveyor_")
	if item.id == &"press":
		return item.title if unit == item.id else "%s #%s" % [item.title, String(unit).trim_prefix("press_")]
	return item.title


func machines() -> Array[StringName]:
	var list: Array[StringName] = [&"table", &"hand"]
	for unit in _owned:
		if unit_type(unit) in [&"press", &"conveyor", &"automatic_juicer", &"juice_tank", &"collector", &"hopper"]:
			list.append(unit)
	return list


func upgrades_for(unit: StringName) -> Array[Entry]:
	var result: Array[Entry] = []
	var kind := unit_type(unit)
	if not owns(unit) or (kind != &"conveyor" and not _unlocks.is_unlocked(kind)):
		return result
	for entry in entries:
		# The original table stores tray and rack levels under a legacy ID.
		if entry.id != &"halves" and (entry.machine == kind or (kind == &"hand" and entry.machine == &"table")):
			result.append(entry)
	return result


func upgradeable_machines() -> Array[StringName]:
	var result: Array[StringName] = []
	for unit in machines():
		if unit != &"table" and not upgrades_for(unit).is_empty():
			result.append(unit)
	return result


func _apply_capacity(entry: Entry, unit: StringName, level: int) -> void:
	if not _tiers.has(unit):
		_tiers[unit] = {}
	_tiers[unit][entry.id] = level
	var amount := entry.capacities[level]
	match entry.id:
		&"holding":
			_table.holding_capacity = amount
		&"halves":
			_table.half_capacity = amount
		&"juice_jar":
			_table.jar_glasses = amount
		&"finished":
			var cups := _table.get_node("CupStation") as Table.CupStation
			cups.finished_capacity = amount
			cups.move_to_ready()
		# Press bodies read their own tier on placement and on purchase.


func press_capacity(unit: StringName, upgrade := &"press_jar") -> int:
	return _catalogue[upgrade].capacities[tier(upgrade, unit)]


func apply_press_upgrades(table: Table) -> void:
	table.jar_glasses = press_capacity(table.unit)
	table.set_press_tray(press_capacity(table.unit, &"press_holding"))
	table.cups.finished_capacity = press_capacity(table.unit, &"press_finished")
	table.cups.move_to_ready()


func tier(id: StringName, unit := &"") -> int:
	if unit.is_empty():
		unit = _catalogue[id].machine
	return _tiers.get(unit, {}).get(id, 0)


func price(entry: Entry, unit := &"") -> int:
	if entry.capacities.is_empty():
		return entry.price
	var level := tier(entry.id, unit)
	return entry.upgrade_prices[level] if level < entry.upgrade_prices.size() else 0


func apply_automation(body, unit: StringName) -> void:
	if unit_type(unit) == &"conveyor":
		body.capacity = _catalogue[&"belt_slots"].capacities[tier(&"belt_slots",unit)]
	elif unit_type(unit) == &"juice_tank":
		body.capacity = _catalogue[&"extra_size"].capacities[tier(&"extra_size",unit)]
		for host in juicers.values():
			if body in host.tanks.values():
				host.refresh()
				return
		body.show_level(0,1)
	elif unit == &"collector":
		body.capacity = _catalogue[&"collector_store"].capacities[tier(&"collector_store",unit)]
		body.rate = _catalogue[&"collector_rate"].capacities[tier(&"collector_rate",unit)]
		body.refresh()
	elif unit == &"hopper":
		juicers[unit] = body
		body.integrated_capacity = _catalogue[&"hopper_tank"].capacities[tier(&"hopper_tank",unit)]
		body.input_limit = _catalogue[&"hopper_limit"].capacities[tier(&"hopper_limit",unit)]
		body.rate = _catalogue[&"hopper_rate"].capacities[tier(&"hopper_rate",unit)]
		body.refresh()
	elif unit == &"automatic_juicer":
		juicers[unit] = body
		body.integrated_capacity = _catalogue[&"tank_size"].capacities[tier(&"tank_size",unit)]
		body.rate = _catalogue[&"motor"].capacities[tier(&"motor",unit)]
		body.refresh()


func details(entry: Entry, unit: StringName) -> String:
	var level := tier(entry.id, unit)
	if entry.id == &"belt_slots":
		var current := "Level %d • %d item%s" % [level+1,entry.capacities[level],"" if level == 0 else "s"]
		if level+1 == entry.capacities.size():
			return current
		return current + "\nNext level %d • %d items" % [level+2,entry.capacities[level+1]]
	if entry.id in [&"tank_size", &"motor", &"extra_size", &"collector_rate", &"collector_store", &"hopper_rate", &"hopper_limit", &"hopper_tank"]:
		var suffix := "glasses" if entry.id in [&"tank_size",&"extra_size",&"hopper_tank"] else "lemons/min"
		if entry.id in [&"collector_store",&"hopper_limit"]:
			suffix = "lemons"
		var label := "Level %d   |   %d %s" % [level+1,entry.capacities[level],suffix]
		if level+1 < entry.capacities.size():
			label += "\nNext level %d • %d %s" % [level+2,entry.capacities[level+1],suffix]
		return label
	if level == entry.capacities.size() - 1:
		return "Level %d   |   Capacity %d" % [level, entry.capacities[level]]
	return "Level %d to %d   |   Capacity %d to %d" % [
		level, level + 1, entry.capacities[level], entry.capacities[level + 1]]


func balance() -> int:
	return _stand.balance if _stand else 0


func owns(id: StringName) -> bool:
	return _owned.has(id)


func status(id: StringName, unit := &"") -> Status:
	if id == &"conveyor" and not _unlocks.is_unlocked(id):
		return Status.LOCKED
	if owns(id):
		return Status.PURCHASED
	if not _unlocks.is_unlocked(id):
		return Status.LOCKED
	var entry: Entry = _catalogue.get(id)
	if entry and not entry.machine.is_empty():
		if unit.is_empty():
			unit = entry.machine
		var equipment := &"hand" if entry.machine == &"table" else entry.machine
		if not owns(unit) or unit_type(unit) != entry.machine or (equipment != &"conveyor" and not _unlocks.is_unlocked(equipment)):
			return Status.LOCKED
		if tier(id, unit) >= entry.upgrade_prices.size():
			return Status.PURCHASED
	return Status.AVAILABLE


func purchase(id: StringName, unit := &"", another := false) -> Result:
	var entry: Entry = _catalogue.get(id)
	if not entry:
		return Result.INVALID_ITEM
	var upgrade := not entry.machine.is_empty()
	if upgrade and unit.is_empty():
		unit = entry.machine
	match status(id, unit):
		Status.LOCKED:
			return Result.LOCKED
		Status.PURCHASED:
			if not another or id not in [&"press", &"conveyor", &"juice_tank", &"left_bend", &"right_bend"]:
				return Result.ALREADY_OWNED
	if not upgrade:
		unit = id
		if id in [&"press", &"conveyor", &"juice_tank", &"left_bend", &"right_bend"] and owns(id):
			var number := 2
			while owns(StringName("%s_%d" % [id, number])):
				number += 1
			unit = StringName("%s_%d" % [id, number])
		if not delivery_space.call():
			return Result.NO_SPACE
	var cost := price(entry, unit)
	if cost <= 0:
		return Result.INVALID_ITEM
	if not _stand or not _stand.try_spend(cost):
		return Result.INSUFFICIENT_FUNDS
	if upgrade:
		_apply_capacity(entry, unit, tier(id, unit) + 1)
	elif not entry.supply:
		_owned[unit] = true
	purchased.emit(id, unit)
	return Result.SUCCESS


func snapshot() -> Dictionary:
	return {"owned": _owned.keys(), "unit_tiers": _tiers.duplicate(true)}


func restore(data: Dictionary) -> void:
	for unit in data.owned:
		var item := product(unit)
		if item and item.machine.is_empty() and not item.supply and (_unlocks.is_unlocked(item.id) or item.id == &"conveyor"):
			_owned[unit] = true
	for unit in machines():
		# Phase 12 stored one flat dictionary and allowed only one of each machine.
		var levels: Dictionary = data.get("unit_tiers", {}).get(unit, data.get("tiers", {}))
		for entry in entries:
			if entry.machine == unit_type(unit) and _unlocks.is_unlocked(entry.id):
				var last := entry.capacities.size() - 1
				_apply_capacity(entry, unit, clampi(levels.get(entry.id, 0), 0, last))
