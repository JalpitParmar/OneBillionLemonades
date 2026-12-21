extends Node
## Research state belongs to the player, never to the shared catalogue.
const Entry := preload("res://scripts/player/unlock_entry.gd")

signal started(entry: Entry)
signal unlocked(entry: Entry)

@export_group("Temporary example milestones")
@export var entries: Array[Entry] = []

var eligible: Dictionary[StringName, bool] = {}
var _unlocked: Dictionary[StringName, bool] = {}
var spend: Callable
var active: Entry
var seconds_left := 0.0
var paid: Dictionary[StringName, int] = {}
var duration := 0


func _ready() -> void:
	set_process(false)


func begin(entry: Entry) -> bool:
	if active or not entry or not entries.has(entry) or not entry.machine.is_empty() or entry.research_seconds <= 0:
		return false
	if not eligible.has(entry.id) or is_unlocked(entry.id):
		return false
	if entry.research_cost > 0 and (not spend.is_valid() or not spend.call(entry.research_cost)):
		return false
	active = entry
	paid[entry.id] = entry.research_cost
	duration = entry.research_seconds
	seconds_left = duration
	set_process(true)
	started.emit(entry)
	return true


func _process(delta: float) -> void:
	seconds_left = maxf(0, seconds_left - delta)
	if seconds_left > 0:
		return
	var finished := active
	active = null
	set_process(false)
	_unlocked[finished.id] = true
	unlocked.emit(finished)


func snapshot() -> Dictionary:
	var completed: Array[StringName] = []
	for entry in entries:
		if entry.research_seconds > 0 and is_unlocked(entry.id):
			completed.append(entry.id)
	return {"paid": paid.duplicate(), "eligible": eligible.keys(), "unlocked": _unlocked.keys(),
		"duration": duration if active else 0, "completed": completed, "active": active.id if active else &"", "seconds": seconds_left}


func restore(data: Dictionary) -> void:
	# Resume a paid project without calling begin or emitting a second purchase.
	for entry in entries:
		if entry.id in data.get("eligible", []) or entry.id in data.completed or entry.id == data.active:
			eligible[entry.id] = true
		if entry.id in data.get("unlocked", []):
			_unlocked[entry.id] = true
		if entry.research_seconds <= 0 or not eligible.has(entry.id):
			continue
		if entry.id in data.completed or entry.id == data.active:
			paid[entry.id] = data.get("paid", {}).get(entry.id, entry.research_cost)
		if entry.id in data.completed:
			_unlocked[entry.id] = true
		elif entry.id == data.active:
			active = entry
			duration = data.get("duration", entry.research_seconds)
			seconds_left = clampf(data.seconds, 0, duration)
	set_process(active != null)


func is_unlocked(id: StringName) -> bool:
	return _unlocked.has(&"conveyor" if id in [&"left_bend",&"right_bend"] else id)


func update_progress(level: int, sold: int) -> void:
	for entry in entries:
		if not entry or entry.id.is_empty() or entry.id in [&"left_bend",&"right_bend"] or is_unlocked(entry.id):
			continue
		if entry.qualifies(level, sold):
			eligible[entry.id] = true
			if entry.research_seconds > 0:
				continue
			_unlocked[entry.id] = true
			unlocked.emit(entry)
