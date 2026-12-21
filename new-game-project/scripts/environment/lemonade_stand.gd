@tool
extends StaticBody3D

signal sales_changed(available: int, sold: int, coins: int, payment: int)

const CupStation := preload("res://scripts/environment/cup_station.gd")
const SLOTS := 6
const TIMBER := Color("#885539")
const EDGE := Color("#6c3624")
const HONEY := Color("#dfad72")
const CREAM := Color("#fff9dc")
const GOLD := Color("#e8aa34")
const TEAL := Color("#12615d")

@export_group("Prototype balance - pending approval")
@export_range(1, 1000, 1, "or_greater") var selling_price := 5:
	set(value):
		selling_price = maxi(value, 1)
		if is_node_ready():
			_update_price()

var available_cups := 0
var total_sold := 0:
	set(value):
		total_sold = value
		if is_node_ready():
			_update_inventory()
var balance := 0

@onready var sales_target: Area3D = $SalesTarget
@onready var _stock: MultiMeshInstance3D = $Stock
@onready var _customer := $Customer

var _batch := SurfaceTool.new()


func _ready() -> void:
	_batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	_counter()
	_roof()
	_sign()
	_sales_mat()

	# Bake the colored primitives once so the stall uses one opaque surface.
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.63
	material.albedo_texture = preload("res://assets/surfaces/oak.png")
	_batch.set_material(material)
	_batch.index()
	var model := MeshInstance3D.new()
	model.mesh = _batch.commit()
	add_child(model, false, Node.INTERNAL_MODE_BACK)
	_batch.clear()

	_update_price()
	_update_inventory()
	if Engine.is_editor_hint():
		return
	_customer.arrived.connect(_sell_to_customer)
	_customer.departed.connect(_invite_customer)
	_invite_customer()


func _update_price() -> void:
	$Price.text = "%d\nCOINS" % selling_price if selling_price != 1 else "1\nCOIN"
	$PriceBack.text = $Price.text


# Spending is separate from customer receipts and never emits a sale.
func try_spend(amount: int) -> bool:
	if amount <= 0 or amount > balance:
		return false
	balance -= amount
	return true


func has_space() -> bool:
	return available_cups < SLOTS


func stock_drink(drink: CupStation.FilledCup) -> bool:
	if not drink or drink.stocked or not has_space():
		return false
	if not _stock.multimesh:
		# Reuse the same finished drink from the preparation tray and player's hand.
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = drink.mesh
		batch.instance_count = SLOTS
		for i in SLOTS:
			batch.set_instance_transform(i, Transform3D(Basis.IDENTITY, _slot(i)))
		_stock.multimesh = batch
	drink.stocked = true
	available_cups += 1
	_publish_sales(0)
	# A waiting visitor resumes once on the empty-to-stocked transition.
	if available_cups == 1 and _customer.at_counter():
		var checkout := create_tween()
		checkout.tween_interval(0.35)
		checkout.tween_callback(_sell_to_customer)
	return true


func _invite_customer() -> void:
	_customer.visit()


func _sell_to_customer() -> void:
	# A visitor can check out once. Leaving closes the visit before any notification.
	if not _customer.at_counter():
		return
	if available_cups <= 0:
		return # Stay at the counter without polling.
	_customer.leave(_stock.multimesh.mesh)
	available_cups -= 1
	total_sold += 1
	balance += selling_price
	_publish_sales(selling_price)


func _publish_sales(payment: int) -> void:
	_stock.multimesh.visible_instance_count = available_cups
	_update_inventory()
	sales_changed.emit(available_cups, total_sold, balance, payment)


func _update_inventory() -> void:
	$Inventory.font_size = 49
	$Inventory.text = "FOR SALE   %d / %d\n%d / 1,000,000,000 SOLD" % [available_cups,SLOTS,total_sold]


func _counter() -> void:
	_box(Vector3(0, 0.52, 0), Vector3(3.12, 1.02, 1.22), EDGE)
	for i in 12:
		var wood: Color = [Color("#b78254"), Color("#c79364"), Color("#ac734b")][i % 3]
		_box(Vector3((i - 5.5) * 0.26, 0.54, 0), Vector3(0.25, 0.88, 1.26), wood)
	for side in [-1, 1]:
		var x: float = side * 1.52
		for z in [-0.6, 0.6]:
			_box(Vector3(x, 0.54, z), Vector3(0.15, 1.0, 0.15), TIMBER)
		_box(Vector3(x, 1.92, 0), Vector3(0.15, 1.8, 0.15), TIMBER)
		for y in [1.36, 2.5]:
			_box(Vector3(x, y, 0), Vector3(0.166, 0.07, 0.166), EDGE)
			_disc(Vector3(x, y, 0.087), 0.019, 0.014, GOLD)
		_box(Vector3(x, 1.23, 0), Vector3(0.2, 0.15, 0.2), HONEY)
		_box(Vector3(x * 0.86, 2.38, 0), Vector3(0.11, 0.71, 0.13), TIMBER, Vector3(0, 0, side * 0.78))
	_box(Vector3(0, 0.1, 0), Vector3(3.25, 0.19, 1.36), TIMBER)
	_box(Vector3(0, 0.98, 0), Vector3(3.27, 0.13, 1.39), EDGE)
	for i in 4:
		_box(Vector3(0, 1.09, (i - 1.5) * 0.38), Vector3(3.52, 0.14, 0.373), HONEY)


func _roof() -> void:
	_box(Vector3(0, 2.64, 0), Vector3(3.52, 0.15, 0.16), TIMBER)
	for side in [-1, 1]:
		_box(Vector3(side * 1.52, 2.73, 0), Vector3(0.15, 0.14, 2.0), TIMBER)
		_box(Vector3(side * 1.52, 2.96, 0), Vector3(0.12, 0.48, 0.12), TIMBER)
		for i in 9:
			var x := (i - 4) * 0.42
			var cloth := GOLD if i % 2 == 0 else CREAM
			_box(Vector3(x, 3.02, side * 0.51), Vector3(0.42, 0.084, 1.14), cloth, Vector3(side * 0.42, 0, 0))
			# Round hems hang from both eaves.
			_box(Vector3(x, 2.7, side * 1.024), Vector3(0.42, 0.19, 0.07), cloth)
			_disc(Vector3(x, 2.6, side * 1.024), 0.21, 0.07, cloth)


func _sign() -> void:
	_box(Vector3(0, 0.565, 0.666), Vector3(2.91, 0.625, 0.09), HONEY)
	_box(Vector3(0, 0.565, 0.72), Vector3(2.83, 0.55, 0.045), TEAL)
	for side in [-1, 1]:
		var center := Vector3(1.16 * side, 0.565, 0.75)
		_disc(center, 0.205, 0.024, GOLD)
		_disc(center + Vector3(0, 0, 0.015), 0.177, 0.016, CREAM)
		_disc(center + Vector3(0, 0, 0.025), 0.151, 0.014, GOLD)
		for i in 4:
			_box(center + Vector3(0, 0, 0.034), Vector3(0.309, 0.013, 0.008), CREAM, Vector3(0, 0, i * PI / 4))


func _slot(index: int) -> Vector3:
	# Fill from the middle outward, keeping each cup visible from either side.
	var offset := (floorf(index / 2.0) + 0.5) * 0.34
	var side := -1.0 if index % 2 == 0 else 1.0
	return Vector3(0.16 + side * offset, 1.199, 0.0)


func _sales_mat() -> void:
	_box(Vector3(0.16, 1.17, 0), Vector3(2.18, 0.02, 1.04), CREAM)
	_box(Vector3(0.16, 1.185, 0), Vector3(2.14, 0.018, 1.0), TEAL)
	for i in SLOTS:
		var point := _slot(i) - Vector3.UP * 0.004
		var ring := CylinderMesh.new()
		ring.radial_segments = 16
		ring.rings = 0
		ring.top_radius = 0.141
		ring.bottom_radius = 0.141
		ring.height = 0.003
		_append(ring, point, GOLD)
		ring.top_radius = 0.125
		ring.bottom_radius = 0.125
		_append(ring, point + Vector3.UP * 0.002, TEAL)
	# The price board faces both sides. The stock sign faces the yard.
	_box(Vector3(-1.168, 1.192, 0.1), Vector3(0.47, 0.064, 0.33), EDGE)
	_box(Vector3(-1.168, 1.434, 0.1), Vector3(0.47, 0.45, 0.08), TIMBER)
	for z in [0.056, 0.144]:
		_box(Vector3(-1.168, 1.434, z), Vector3(0.429, 0.407, 0.015), TEAL)
	_box(Vector3(0, 0.565, -0.666), Vector3(2.91, 0.625, 0.09), HONEY)
	_box(Vector3(0, 0.565, -0.72), Vector3(2.83, 0.55, 0.045), TEAL)


func _box(at: Vector3, dimensions: Vector3, color: Color, angles := Vector3.ZERO) -> void:
	var box := BoxMesh.new()
	box.size = dimensions
	_append(box, at, color, angles)


func _disc(at: Vector3, radius: float, depth: float, color: Color) -> void:
	var disc := CylinderMesh.new()
	disc.radial_segments = 16
	disc.rings = 0
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = depth
	_append(disc, at, color, Vector3(PI / 2, 0, 0))


func _append(part: PrimitiveMesh, at: Vector3, color: Color, angles := Vector3.ZERO) -> void:
	var arrays := part.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var rotation_basis := Basis.from_euler(angles)
	for index in arrays[Mesh.ARRAY_INDEX]:
		var point := at + rotation_basis * vertices[index]
		var normal := rotation_basis * normals[index]
		var uv := Vector2(point.x if absf(normal.x) < 0.7 else point.z, point.z if absf(normal.y) > 0.7 else point.y)
		if color in [GOLD, CREAM, TEAL]:
			uv *= 0.035
		elif part is BoxMesh and part.size.y > part.size.x:
			uv = Vector2(uv.y, uv.x)
		_batch.set_uv(uv)
		_batch.set_color(color)
		_batch.set_normal(normal)
		_batch.add_vertex(point)
