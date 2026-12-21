extends Resource
## One catalogue entry. Zero leaves a requirement unused.

@export var id: StringName
@export var title: String
## Optional replacement for the built-in illustration keyed by item ID.
@export var image: Texture2D
@export var description: String
@export var machine: StringName = &""
@export var supply := false
## Prototype research fee and duration. Zero seconds skips research.
@export_range(0, 1000, 1, "or_greater") var research_cost := 0
@export_range(0, 600) var research_seconds := 0
@export_range(1, 50) var quantity := 1
@export var capacities: Array[int] = []
@export var upgrade_prices: Array[int] = []
## Temporary equipment price in coins. Zero leaves the entry out of the shop.
@export_range(0, 1000, 1, "or_greater") var price := 0
@export_range(0, 1000, 1, "or_greater") var required_level := 0
@export_range(0, 1000000000, 1) var required_sales := 0


func qualifies(level: int, sold: int) -> bool:
	return level >= required_level and sold >= required_sales


func requirement_text() -> String:
	var requirements := PackedStringArray()
	if required_level > 0:
		requirements.append("Level %d" % required_level)
	if required_sales > 0:
		requirements.append("%d sales" % required_sales if required_sales != 1 else "1 sale")
	return " and ".join(requirements)
