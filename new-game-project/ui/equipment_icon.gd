extends Control
## Flat catalogue illustrations. Only the currently selected item is drawn.

const INK := Color("#123e40")
const TEAL := Color("#19a398")
const SUN := Color("#ffce29")
const WHITE := Color("#fffdf2")
const RED := Color("#ed5c40")

var _item: StringName
var _image: Texture2D


func show_item(id: StringName, picture: Texture2D = null) -> void:
	if _item != id or picture != _image:
		_image = picture
		_item = id
		queue_redraw()


func _box(x: float, y: float, w: float, h: float, tint: Color) -> void:
	var area := Rect2(x, y, w, h)
	draw_rect(area, tint)
	draw_rect(area, INK, false, 3, true)


func _disc(x: float, y: float, radius: float, tint: Color) -> void:
	var at := Vector2(x, y)
	draw_circle(at, radius, tint, true, -1, true)
	draw_arc(at, radius, 0, TAU, 32, INK, 3, true)


func _fruit(x: float, y: float) -> void:
	_disc(x, y, 13, SUN)
	draw_line(Vector2(x, y - 12), Vector2(x + 7, y - 18), TEAL, 5, true)
	draw_circle(Vector2(x - 5, y - 4), 3, WHITE, true, -1, true)


func _cup(x: float) -> void:
	draw_line(Vector2(x + 4, 9), Vector2(x + 10, -9), RED, 4, true)
	_box(x - 12, 8, 24, 26, SUN)
	_box(x - 15, 4, 30, 6, WHITE)


func _draw() -> void:
	if _image:
		var dimensions := _image.get_size()
		dimensions *= minf(size.x / dimensions.x, size.y / dimensions.y)
		draw_texture_rect(_image, Rect2((size - dimensions) / 2, dimensions), false)
		return
	draw_set_transform(size * 0.5)
	draw_circle(Vector2.ZERO, 54, Color("#f6e399"), true, -1, true)
	match _item:
		&"halves":
			_box(-45, 6, 90, 17, TEAL)
			for x in [-20, 20]:
				_disc(x, -6, 19, WHITE)
				_disc(x, -6, 15, SUN)
		&"juice_jar", &"press_jar":
			_box(-28, -28, 56, 63, WHITE)
			_box(-25, -10, 50, 42, SUN)
			_box(-30, -36, 60, 9, TEAL)
			for y in [-18, -6, 6, 18]:
				draw_line(Vector2(-24, y), Vector2(-9, y), INK, 3)
		&"holding", &"press_holding", &"table":
			_box(-43, 8, 86, 20, TEAL)
			for x in [-28, 0, 28]:
				_fruit(x, -4)
		&"glass_10", &"glass_30", &"glass_50", &"finished", &"press_finished":
			for x in [-34, 0, 34]:
				_cup(x)
		&"lemon_bucket":
			draw_arc(Vector2(0, -8), 33, PI, TAU, 24, INK, 4, true)
			_fruit(-15, -11)
			_fruit(11, -17)
			_box(-30, -6, 60, 43, TEAL)
			_box(-35, -9, 70, 8, WHITE)
			_fruit(0, 17)
		&"shopping_cart":
			_fruit(-10, -20)
			_fruit(17, -17)
			draw_polyline(PackedVector2Array([Vector2(-59,-35), Vector2(-44,-35), Vector2(-34,25), Vector2(43,25)]), INK, 5, true)
			_box(-36, -11, 80, 28, TEAL)
			for x in [-23, 31]:
				_disc(x, 34, 8, WHITE)
		&"lemon_cutter":
			_box(-44, -34, 15, 68, TEAL)
			_box(-30, -33, 69, 12, TEAL)
			_box(3, -21, 9, 25, WHITE)
			_fruit(8, 17)
			_box(-13, -7, 44, 12, WHITE)
			_box(-48, 30, 96, 9, RED)
		&"hand", &"press":
			var finish := Color("#be7943") if _item == &"hand" else TEAL
			for x in [-40, 34]:
				_box(x, 21, 7, 21, finish)
			_box(-52, 14, 104, 9, finish)
			_fruit(-35, 1)
			_box(-13, -24, 6, 36, WHITE)
			draw_line(Vector2(-10, -21), Vector2(24, -39), INK, 6, true)
			draw_line(Vector2(16, -35), Vector2(25, -40), RED, 5, true)
			_box(-16, 4, 34, 8, RED)
			_box(-5, -10, 20, 14, WHITE)
			_box(-8, -14, 26, 6, RED)
			_box(26, -4, 16, 17, WHITE)
			_box(26, 4, 16, 9, SUN)
		&"automatic_juicer", &"motor", &"tank_size":
			_box(-31, -20, 54, 58, TEAL)
			_fruit(-4, -28)
			_box(-37, -19, 66, 9, WHITE)
			_box(20, -5, 23, 9, INK)
			_disc(-5, 12, 11, SUN)
			_cup(42)
		&"collector", &"collector_store", &"collector_rate":
			_box(-40, -10, 80, 47, TEAL)
			_box(-47, -15, 94, 9, SUN)
			_box(-35, -42, 10, 34, TEAL)
			_box(-35, -44, 54, 9, TEAL)
			_fruit(12,-24)
			_box(-23, 7, 46, 15, WHITE)
		&"juice_tank", &"extra_size":
			_box(-26, -35, 52, 72, WHITE)
			_box(-26, -8, 52, 42, SUN)
			for y in [-40, 32]:
				_box(-32, y, 64, 9, TEAL)
			for y in [-21, -10, 1, 12, 23]:
				draw_line(Vector2(-22,y), Vector2(-8,y), INK, 3)
		&"cup_filler":
			_box(-38, -31, 14, 69, TEAL)
			_box(-40, -39, 73, 22, TEAL)
			_box(7, -17, 10, 9, INK)
			_cup(12)
			_box(-40, 34, 81, 7, RED)
		&"hopper", &"hopper_rate", &"hopper_limit", &"hopper_tank":
			_box(-39,-10,78,42,TEAL)
			_box(-31,0,35,22,SUN)
			_box(12,1,16,5,WHITE)
			for x in [-32,24]:
				_box(x,30,8,16,WHITE)
			draw_colored_polygon(PackedVector2Array([Vector2(-49,-39),Vector2(49,-39),Vector2(25,-10),Vector2(-25,-10)]),WHITE)
			_fruit(-12,-39)
			_fruit(14,-42)
		&"left_bend", &"right_bend":
			_box(-14,-36,28,70,TEAL)
			_box(-51 if _item == &"left_bend" else 0,6,51,28,TEAL)
			for y in [-27,-5,17]:
				_disc(0,y,7,WHITE)
			_disc(-32 if _item == &"left_bend" else 32,20,7,SUN)
		&"conveyor", &"belt_slots":
			_box(-61, 10, 122, 26, TEAL)
			for x in [-43, -15, 15, 43]:
				_disc(x, 23, 8, WHITE)
			_fruit(-22, -5)
			_fruit(21, -5)
		&"delivery_robot":
			_disc(0, -42, 5, RED)
			_box(-29, -33, 58, 31, TEAL)
			for x in [-13, 13]:
				_disc(x, -18, 5, WHITE)
				_disc(x, 34, 8, INK)
			_box(-24, -2, 48, 33, WHITE)
			_box(24, 27, 40, 8, TEAL)
			_cup(46)
		_:
			_fruit(0, 0)
