extends Node
## Session progression. The stand's completed sale number identifies each reward.

signal leveled_up(previous_level: int, new_level: int)

@export_group("Prototype balance - pending approval")
@export_range(1, 10000, 1) var xp_per_sale := 10
@export_range(1, 10000, 1) var first_level_xp := 20
@export_range(0, 10000, 1) var xp_increase_per_level := 10

var level := 1
var current_xp := 0
var lifetime_xp := 0
var required_xp: int:
	get:
		return maxi(1, first_level_xp + (level - 1) * xp_increase_per_level)

var _last_rewarded_sale := 0


func reward_sale(sale_number: int) -> bool:
	if sale_number <= _last_rewarded_sale:
		return false
	_last_rewarded_sale = sale_number
	lifetime_xp += xp_per_sale
	current_xp += xp_per_sale

	var previous_level := level
	while current_xp >= required_xp:
		current_xp -= required_xp
		level += 1
	# Notify once, including every level crossed by this purchase.
	if level != previous_level:
		leveled_up.emit(previous_level, level)
	return true
