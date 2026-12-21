@tool
extends StaticBody3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const SIDING := Color("#d5c7ab")
const GABLE := Color("#e4d9c4")
const WHITE := Color("#f2eee2")
const TIMBER := Color("#684333")
const TRIM := Color("#c58a62")
const BRICK := Color("#955e47")
const SLATE := Color("#49505a")
const EDGE := Color("#263148")
const GLASS := Color("#344853")
const TEAL := Color("#345752")

var _mesh: Geometry
var _walls: Geometry
var _roof: Geometry
var _glass: Geometry


func _ready() -> void:
	_mesh = Geometry.new(Geometry.STONE, 1.6)
	_walls = Geometry.new(Geometry.SIDING, 1.36)
	_roof = Geometry.new(Geometry.SLATE, 1.65)
	_glass = Geometry.new(null, 1.0, 0.16, 0.32)
	_main_house()
	_garage()
	_porch()
	_mesh.build(self, "Cottage")
	_walls.build(self, "Clapboards")
	_roof.build(self, "Shingles")
	_glass.build(self, "Glazing")
	_mesh = null
	_walls = null
	_roof = null
	_glass = null


func _main_house() -> void:
	_walls.box(Vector3(2.65, 1.75, -3.2), Vector3(6.8, 3.5, 6.4), SIDING)
	_mesh.box(Vector3(2.65, 0.34, -3.2), Vector3(6.9, 0.68, 6.45), BRICK)
	# The long ridge sits behind the forward-facing gables.
	for side: float in [-1.0, 1.0]:
		var pitch: float = side * atan2(3.12, 3.63)
		_roof.box(Vector3(2.65, 5.02, -3.2 + side * 1.815), Vector3(7.36, 0.22, 4.81), SLATE, Vector3(pitch, 0, 0))
		_mesh.box(Vector3(2.65, 3.4, -3.2 + side * 3.63), Vector3(7.4, 0.22, 0.16), WHITE)
		var wall_x: float = 2.65 + side * 3.4
		var peak := Vector3(wall_x, 6.58, -3.2)
		_walls.triangle(peak, Vector3(wall_x, 3.5, -3.2 + side * 3.2), Vector3(wall_x, 3.5, -3.2 - side * 3.2), GABLE)
	_mesh.box(Vector3(2.65, 6.58, -3.2), Vector3(7.45, 0.15, 0.26), EDGE)
	_mesh.box(Vector3(5.02, 5.82, -3.94), Vector3(0.73, 2.65, 0.83), BRICK)
	_mesh.box(Vector3(5.02, 7.17, -3.94), Vector3(0.9, 0.21, 1), WHITE)
	_mesh.box(Vector3(5.02, 7.32, -3.94), Vector3(0.78, 0.1, 0.87), EDGE)

	# Projecting right bay and central dormer.
	_walls.box(Vector3(4.43, 1.71, 0.38), Vector3(3.54, 3.42, 0.85), GABLE)
	_mesh.box(Vector3(4.43, 0.35, 0.43), Vector3(3.6, 0.7, 0.85), BRICK)
	_gable(4.43, 0.82, 3.4, 1.77, 1.75, 4.1)
	_window(4.43, 1.93, 0.84, 1.93, 1.76)
	_window(4.43, 4.0, 0.84, 0.53, 0.51)
	_walls.box(Vector3(0.94, 4.13, -1.65), Vector3(3.1, 1.79, 3.3), SIDING)
	_gable(0.94, 0.01, 5.01, 1.55, 1.91, 3.5)
	_window(0.94, 4.76, 0.03, 1.34, 1.54)
	_window_box(Vector3(0.94, 3.81, 0.33), 1.64)
	_window_box(Vector3(-3.55, 3.65, 0.93), 1.4)
	for x in [-6.24, 6.05]:
		_mesh.box(Vector3(x, 1.61, 0.99), Vector3(0.085, 3.18, 0.085), EDGE)
		for h in [0.4, 1.8, 3.1]:
			_mesh.box(Vector3(x, h, 0.94), Vector3(0.105, 0.045, 0.22), WHITE)
	for x in [-0.58, 2.47, 2.76, 6.1]:
		_mesh.box(Vector3(x, 1.78, 0.85 if x > 2.6 else 0.05), Vector3(0.15, 3.29, 0.13), WHITE)


func _gable(x: float, z: float, eave: float, half: float, rise: float, depth: float) -> void:
	var front := Vector3(x, eave, z)
	var back := front + Vector3.FORWARD * depth
	var span := Vector3.RIGHT * half
	var peak := Vector3.UP * rise
	_walls.triangle(front - span, front + span, front + peak, GABLE)
	_walls.triangle(back + span, back - span, back + peak, GABLE)
	var run := half + 0.31
	var length := Vector2(run, rise).length()
	for side: float in [-1.0, 1.0]:
		var rot := Vector3(0, 0, -side * atan2(rise, run))
		var mid := front + Vector3(side * run * 0.5, rise * 0.5, 0)
		_roof.box(mid + Vector3(0, 0.07, -depth * 0.5), Vector3(length + 0.13, 0.22, depth + 0.82), SLATE, rot)
		_mesh.box(mid + Vector3(0, -0.1, 0.16), Vector3(length, 0.19, 0.4), TRIM, rot)
		_mesh.box(mid + Vector3(0, 0.01, 0.42), Vector3(length + 0.15, 0.27, 0.17), WHITE, rot)
		_mesh.box(mid + Vector3(0, 0.205, 0.44), Vector3(length + 0.24, 0.12, 0.21), EDGE, rot)
		_mesh.box(front + Vector3(side * run, -0.08, -depth * 0.5), Vector3(0.15, 0.24, depth + 0.82), WHITE)
	_mesh.box(front + Vector3(0, rise + 0.15, -depth * 0.5), Vector3(0.23, 0.14, depth + 0.99), EDGE)


func _window(x: float, y: float, z: float, width: float, height: float) -> void:
	var p := Vector3(x, y, z)
	_mesh.box(p, Vector3(width + 0.22, height + 0.22, 0.14), WHITE)
	_glass.box(p + Vector3(0, 0, 0.08), Vector3(width, height, 0.06), GLASS)
	_glass.box(p + Vector3(0, -height * 0.25, 0.115), Vector3(width, height * 0.5, 0.02), Color("#576963"))
	_mesh.box(p + Vector3(0, 0, 0.14), Vector3(0.07, height, 0.05), WHITE)
	_mesh.box(p + Vector3(0, 0, 0.14), Vector3(width, 0.07, 0.05), WHITE)
	# Recessed sash and angled shutter slats.
	for side: float in [-1.0, 1.0]:
		_mesh.box(p + Vector3(side * (width * 0.5 + 0.026), 0, 0.115), Vector3(0.055, height, 0.09), WHITE)
		_mesh.box(p + Vector3(0, side * (height * 0.5 + 0.024), 0.115), Vector3(width + 0.1, 0.05, 0.09), WHITE)
	if width > 1.0:
		for side: float in [-1.0, 1.0]:
			for i in floori(height / 0.1):
				var slat := Vector3(side * (width * 0.5 + 0.26), i * 0.1 - height * 0.5 + 0.07, 0.09)
				_mesh.box(p + slat, Vector3(0.205, 0.078, 0.028), TEAL.lightened(0.09), Vector3(-0.35, 0, 0))
			_mesh.box(p + Vector3(side * (width * 0.5 + 0.26), 0, 0.03), Vector3(0.26, height + 0.14, 0.1), TEAL)
		_mesh.box(p + Vector3(0, -height * 0.5 - 0.1, 0.09), Vector3(width + 0.43, 0.14, 0.38), WHITE)


func _garage() -> void:
	# An open bay with actual depth, separate wall colliders and a flush threshold.
	_mesh.box(Vector3(-3.55, 1.72, -6.22), Vector3(5.7, 3.44, 0.28), Color("#976246"))
	_mesh.box(Vector3(-3.55, 0, -2.8), Vector3(5.7, 0.036, 6.8), Color("#a59a91"))
	_mesh.box(Vector3(-3.55, 3.33, -2.8), Vector3(5.7, 0.22, 6.8), TIMBER)
	for side: float in [-1.0, 1.0]:
		var x: float = -3.55 + side * 2.61
		_walls.box(Vector3(x, 1.71, -2.86), Vector3(0.48, 3.42, 6.94), SIDING)
		_mesh.box(Vector3(x, 0.38, 0.41), Vector3(0.55, 0.76, 0.53), BRICK)
		_mesh.box(Vector3(x - side * 0.2, 1.44, 0.64), Vector3(0.18, 2.88, 0.14), WHITE)
		_mesh.box(Vector3(x - side * 0.25, 0.15, -2.85), Vector3(0.09, 0.3, 6.6), TIMBER)
		# Door tracks and wall trim keep the bay clear for future equipment.
		_mesh.box(Vector3(x - side * 0.33, 2.7, -1.45), Vector3(0.09, 0.11, 3.74), EDGE)
		_mesh.box(Vector3(x - side * 0.25, 1.08, -2.85), Vector3(0.08, 0.095, 6.6), TRIM)
	_walls.box(Vector3(-3.55, 3.13, 0.31), Vector3(5.7, 0.62, 0.6), SIDING)
	_mesh.box(Vector3(-3.55, 2.86, 0.65), Vector3(4.98, 0.18, 0.15), WHITE)
	_mesh.box(Vector3(-3.55, 2.69, 0.31), Vector3(4.74, 0.16, 0.2), EDGE)
	for z in [-1.1, -3.2, -5.3]:
		_mesh.box(Vector3(-3.55, 3.08, z), Vector3(4.8, 0.21, 0.18), TIMBER)
		_mesh.box(Vector3(-3.55, 2.951, z), Vector3(1.42, 0.055, 0.14), WHITE)
	_window(-3.55, 1.88, -6.06, 1.76, 0.91)
	_gable(-3.55, 0.61, 3.42, 2.85, 2.72, 6.96)
	_window(-3.55, 4.34, 0.64, 1.07, 1.07)


func _porch() -> void:
	_mesh.box(Vector3(0.94, 1.32, 0.1), Vector3(1.64, 2.64, 0.22), WHITE)
	_mesh.box(Vector3(0.94, 1.24, 0.23), Vector3(1.34, 2.48, 0.09), TEAL)
	_window(0.94, 1.84, 0.29, 0.83, 0.67)
	_mesh.box(Vector3(0.94, 0.74, 0.29), Vector3(1.02, 0.91, 0.04), Color("#254542"))
	for x in [0.69, 1.19]:
		_mesh.box(Vector3(x, 0.74, 0.32), Vector3(0.435, 0.83, 0.034), TEAL)
		_mesh.box(Vector3(x, 0.74, 0.342), Vector3(0.366, 0.75, 0.018), Color("#294744"))
	_mesh.box(Vector3(1.43, 1.07, 0.351), Vector3(0.115, 0.27, 0.026), EDGE)
	_mesh.blob(Vector3(1.43, 1.11, 0.39), Vector3.ONE * 0.085, Color("#ffc043"))
	_mesh.box(Vector3(0.94, 0.035, 0.8), Vector3(3.11, 0.07, 1.65), Color("#d7c2a3"))
	for x in [-0.4, 2.28]:
		_mesh.box(Vector3(x, 1.49, 1.14), Vector3(0.19, 2.98, 0.19), WHITE)
		_mesh.box(Vector3(x, 0.37, 1.14), Vector3(0.39, 0.74, 0.39), BRICK)
		_mesh.box(Vector3(x, 0.78, 1.14), Vector3(0.46, 0.1, 0.46), WHITE)
		var lamp := Vector3(0.94 + (x - 0.94) * 0.76, 1.91, 0.28)
		_mesh.box(lamp, Vector3(0.16, 0.29, 0.17), Color("#ffdb70"))
		for dy in [-0.17, 0.17]:
			_mesh.box(lamp + Vector3.UP * dy, Vector3(0.22, 0.065, 0.24), EDGE)
	_roof.box(Vector3(0.94, 3.17, 0.81), Vector3(3.4, 0.18, 1.79), SLATE, Vector3(0.26, 0, 0))
	_mesh.box(Vector3(0.94, 2.88, 1.65), Vector3(3.45, 0.19, 0.17), WHITE)


func _window_box(at: Vector3, width: float) -> void:
	_mesh.box(at, Vector3(width, 0.19, 0.31), TIMBER)
	_mesh.box(at + Vector3.UP * 0.08, Vector3(width + 0.08, 0.06, 0.36), TRIM)
	for i in 8:
		var plant := at + Vector3((i - 3.5) * width / 8.0, 0.13, 0)
		_mesh.blob(plant, Vector3(0.17, 0.12, 0.16), Color("#598633"), 5, 2)
		_mesh.blob(plant + Vector3(0, 0.11, 0.07), Vector3.ONE * 0.079, Color("#ff674d") if i % 2 else WHITE, 5, 2)
