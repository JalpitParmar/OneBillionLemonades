@tool
extends StaticBody3D

const Geometry := preload("res://scripts/environment/scenery_mesh.gd")
const BLUE := Color("#254e94")
const STEEL := Color("#a9b3b8")
const DARK := Color("#343d47")


func _ready() -> void:
	var wood := Geometry.new(Geometry.OAK, 1.3)
	wood.box(Vector3(0, 0.93, 0), Vector3(2.48, 0.09, 0.8), Color("#dfa563"))
	wood.build(self, "OakTop")
	var g := Geometry.new(null, 1.0, 0.46, 0.48)
	for x in [-0.85, 0.85]:
		g.box(Vector3(x, 0.45, 0), Vector3(0.66, 0.89, 0.69), DARK)
		g.box(Vector3(x, 0.45, 0.345), Vector3(0.61, 0.8, 0.034), STEEL)
	g.box(Vector3(0, 0.17, 0), Vector3(1.08, 0.06, 0.6), STEEL)
	g.box(Vector3(-0.61, 0.58, 0.38), Vector3(0.038, 0.16, 0.05), DARK)
	for i in 5:
		g.box(Vector3(0.85, 0.13 + i * 0.16, 0.374), Vector3(0.6, 0.147, 0.04), BLUE)
		g.box(Vector3(0.85, 0.17 + i * 0.16, 0.405), Vector3(0.47, 0.023, 0.04), STEEL)
	g.box(Vector3(0, 1.57, -0.345), Vector3(2.4, 1.2, 0.08), BLUE)
	# Dark punched recesses share the metal batch.
	for row in 12:
		for col in 24:
			var hole := Vector3(-1.15 + col * 0.1, 1.06 + row * 0.095, -0.304)
			var w := Vector3.RIGHT * 0.011
			var h := Vector3.UP * 0.011
			g.quad(hole - w - h, hole + w - h, hole + w + h, hole - w + h, DARK.darkened(0.7))
	for y in [1.04, 1.57, 2.13]:
		g.box(Vector3(0, y, -0.298), Vector3(2.39, 0.025, 0.02), DARK)
	for i in 8:
		var x := -0.86 + i * 0.15
		var length := 0.21 + i * 0.026
		g.box(Vector3(x, 1.98, -0.27), Vector3(0.055, 0.05, 0.09), DARK)
		g.box(Vector3(x, 1.97 - length / 2, -0.235), Vector3(0.027, length, 0.025), STEEL)
		for side: float in [-1.0, 1.0]:
			g.box(Vector3(x + side * 0.025, 1.97 - length, -0.235), Vector3(0.026, 0.08, 0.03), STEEL, Vector3(0, 0, side * 0.48))
	for i in 3:
		var x := -0.81 + i * 0.77
		g.box(Vector3(x, 1.24, -0.205), Vector3(0.58, 0.055, 0.24), STEEL)
		for j in 4:
			g.box(Vector3(x - 0.18 + j * 0.12, 1.36, -0.2), Vector3(0.07, 0.19, 0.07), Color("#e99b36") if j % 2 else DARK)
	g.build(self, "ToolsAndCabinets")
