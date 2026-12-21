extends PanelContainer

const Shop := preload("res://scripts/player/equipment_shop.gd")
const INK := Color("#123e40")
const MINT := Color("#86f5bd")
const GOLD := Color("#ffdc45")
const PALE := Color("#bed7d8")

var _shop: Shop
var _selected := 0

@onready var close_button: Label = $Rows/Header/Close
@onready var _wallet: Label = $Rows/Header/Wallet
@onready var _grid: GridContainer = $Rows/Body/Grid
@onready var _icon := $Rows/Body/Detail/Info/Icon
@onready var _title: Label = $Rows/Body/Detail/Info/Name
@onready var _description: Label = $Rows/Body/Detail/Info/Description
@onready var _feedback: Label = $Rows/Body/Detail/Info/Feedback
@onready var _buy: Label = $Rows/Body/Detail/Info/Buy
@onready var _inactive := _buy.get_theme_stylebox("normal")


var tab := 1
var page := 0
var machine := &""
var items: Array = []
var tabs: Array[Label] = []
var _tick := 0.0


func setup(shop: Shop) -> void:
	_shop = shop
	$Rows/Header/Title.hide()
	for caption in ["RESEARCH", "BUY", "UPGRADES", "BACK"]:
		var button := Label.new()
		button.text = caption
		button.custom_minimum_size = Vector2(146, 54)
		button.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		button.add_theme_font_size_override("font_size", 21)
		$Rows/Header.add_child(button)
		$Rows/Header.move_child(button, tabs.size())
		tabs.append(button)
	$Rows/Footer/Keys.visible = not OS.has_feature("mobile")
	$Rows/Footer/Keys.text = "Tab   Switch     Arrows   Browse     Enter   Select"
	$Rows/Footer/Disclaimer.text = "Prototype prices and research times"
	select_tab(1)


func select_tab(index: int, owner_id := &"") -> void:
	tab = index
	machine = owner_id
	_selected = 0
	items.clear()
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for i in tabs.size():
		tabs[i].add_theme_stylebox_override("normal", close_button.get_theme_stylebox("normal") if i == tab else _inactive)
		tabs[i].add_theme_color_override("font_color", INK)
	var browsing := tab == 2 and machine.is_empty()
	var units := _shop.upgradeable_machines()
	var footer := $Rows/Footer/Disclaimer as Label
	footer.text = "Prototype prices and research times"
	if browsing:
		var pages := ceili(units.size() / 8.0)
		page = wrapi(page, 0, pages)
		if pages > 1:
			footer.text = "Page %d/%d   Next >   [PgDn]" % [page + 1, pages]
		for unit in units.slice(page * 8, page * 8 + 8):
			var card := Shop.Entry.new()
			card.id = unit
			card.title = _shop.machine_name(unit)
			card.description = _shop.product(unit).description
			items.append(card)
	elif tab == 2:
		footer.text = "Prototype upgrades"
		items.assign(_shop.upgrades_for(machine))
	for entry in _shop.entries:
		if tab == 0 and entry.machine.is_empty() and entry.research_seconds > 0:
			if _shop._unlocks.eligible.has(entry.id):
				items.push_front(entry)
			else:
				items.append(entry)
		elif tab == 1 and entry.machine.is_empty() and _shop._unlocks.is_unlocked(entry.id):
			items.append(entry)
	_grid.columns = 1 if items.size() == 1 else 2
	for entry in items:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(16)
		style.set_border_width_all(3)
		style.content_margin_left = 16
		style.content_margin_right = 16
		card.add_theme_stylebox_override("panel", style)
		var rows := VBoxContainer.new()
		rows.name = "Rows"
		rows.add_theme_constant_override("separation", 0)
		rows.alignment = BoxContainer.ALIGNMENT_CENTER
		rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title := Label.new()
		title.text = entry.title
		title.add_theme_font_size_override("font_size", 18)
		var line := HBoxContainer.new()
		line.name = "Summary"
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var status := Label.new()
		status.name = "Status"
		status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		status.add_theme_font_size_override("font_size", 18)
		var price := Label.new()
		price.name = "Price"
		price.add_theme_font_size_override("font_size", 18)
		price.add_theme_color_override("font_color", GOLD)
		line.add_child(status)
		line.add_child(price)
		rows.add_child(title)
		rows.add_child(line)
		card.add_child(rows)
		_grid.add_child(card)
	refresh()


func on_unlock(entry: Shop.Entry) -> void:
	if visible and tab == 1 and entry.research_seconds > 0 and entry.machine.is_empty():
		var selected: Shop.Entry = items[_selected] if not items.is_empty() else null
		select_tab(1)
		_selected = maxi(0, items.find(selected))
	refresh()


func _coins(amount: int) -> String:
	return "%d coins" % amount if amount != 1 else "1 coin"


func _process(delta: float) -> void:
	if visible and tab == 0 and _shop and _shop._unlocks.active:
		_tick -= delta
		if _tick <= 0:
			_tick = 0.2
			refresh()


func _owner(entry: Shop.Entry) -> StringName:
	# Old saves split the starting table and its press into two upgrade records.
	return &"table" if machine == &"hand" and entry.machine == &"table" else machine


func refresh() -> void:
	if not visible or not _shop or items.is_empty():
		return
	_wallet.text = _coins(_shop.balance())
	var research := _shop._unlocks
	var browsing := tab == 2 and machine.is_empty()
	for i in items.size():
		var entry: Shop.Entry = items[i]
		var card := _grid.get_child(i) as PanelContainer
		var style := card.get_theme_stylebox("panel") as StyleBoxFlat
		var state := _shop.status(entry.id, _owner(entry))
		style.bg_color = Color("#146056") if state == Shop.Status.AVAILABLE else Color("#193f44")
		style.border_color = GOLD if i == _selected else style.bg_color
		var status := card.get_node("Rows/Summary/Status") as Label
		var price := card.get_node("Rows/Summary/Price") as Label
		status.text = ["Locked", "Available", "Purchased" if entry.research_seconds else "Owned"][state]
		status.add_theme_color_override("font_color", PALE)
		price.text = _coins(_shop.price(entry, _owner(entry))) if _shop.price(entry, _owner(entry)) else ""
		if tab == 1 and entry.research_seconds and state == Shop.Status.AVAILABLE:
			status.text = "Researched"
		if browsing or state == Shop.Status.PURCHASED:
			price.text = ""
		if tab == 0:
			if research.is_unlocked(entry.id):
				status.text = "Complete"
			elif not research.eligible.has(entry.id):
				status.text = "Locked"
			elif research.active:
				status.text = "Busy"
			else:
				status.text = "Available"
			price.text = "%ds" % entry.research_seconds
			if research.active == entry:
				status.text = "Researching"
				price.text = "%ds left" % ceili(research.seconds_left)
		elif tab == 2 and not browsing:
			var display_level := _shop.tier(entry.id, _owner(entry)) + int(entry.id in [&"belt_slots",&"tank_size",&"motor",&"extra_size",&"collector_store",&"collector_rate",&"hopper_rate",&"hopper_limit",&"hopper_tank"])
			status.text = "Level %d" % display_level
			if state == Shop.Status.PURCHASED:
				price.text = "MAX"
			elif state == Shop.Status.LOCKED:
				status.text = "Level %d   |   Locked" % display_level

	var item: Shop.Entry = items[_selected]
	_title.text = item.title
	_description.text = item.description
	_icon.show_item(_shop.product_id(item.id) if browsing else item.id, item.image)
	_feedback.add_theme_color_override("font_color", INK)
	_buy.add_theme_stylebox_override("normal", _inactive)
	_buy.text = "Locked"
	_feedback.text = "Requires " + (item.requirement_text() if not research.eligible.has(item.id) else "research")
	if browsing:
		_buy.text = "View upgrades"
		_feedback.text = "Owned"
	elif tab == 0:
		_description.text += "\nLevel %d   |   %s   |   %ds" % [maxi(1, item.required_level), _coins(research.paid.get(item.id, item.research_cost)), research.duration if research.active == item else item.research_seconds]
		if research.is_unlocked(item.id):
			_buy.text = "Research complete"
			_feedback.text = "Available in " + ("Buy" if item.machine.is_empty() else "Upgrades")
			if _shop.owns(item.id):
				_feedback.text = "Purchased"
			return
		if not research.eligible.has(item.id):
			return
		if research.active == item:
			_buy.text = "Researching"
			_feedback.text = "%d%% complete" % int(100 * (1 - research.seconds_left / research.duration))
			return
		if research.active:
			_feedback.text = "Researching " + research.active.title
			_buy.text = "Busy"
			return
		if _shop.balance() < item.research_cost:
			_feedback.text = "Need %s more" % _coins(item.research_cost - _shop.balance())
			_buy.text = "Insufficient funds"
			return
		_feedback.text = "Ready to research"
		_buy.text = "Start research"
	elif tab == 2:
		var state := _shop.status(item.id, _owner(item))
		_description.text = _shop.machine_name(machine) + "\n" + item.description
		if _shop.juicers.has(machine):
			_description.text = item.description + "\n" + _shop.juicers[machine].storage_text()
		if state == Shop.Status.LOCKED:
			_feedback.text += "\n" + _shop.details(item, _owner(item))
			return
		_feedback.text = _shop.details(item, _owner(item))
		if state == Shop.Status.PURCHASED:
			_buy.text = "Maximum level"
			return
		var cost := _shop.price(item, _owner(item))
		if cost <= 0:
			_buy.text = "Unavailable"
			return
		if _shop.balance() < cost:
			_buy.text = "Need %s more" % _coins(cost - _shop.balance())
			return
		_buy.text = "Upgrade for " + _coins(cost)
	elif item.id in [&"press", &"conveyor", &"juice_tank", &"left_bend", &"right_bend"] and _shop.owns(item.id):
		_feedback.text = "Delivered in a separate box"
		_buy.text = "Buy another for " + _coins(item.price)
	elif _shop.owns(item.id):
		_buy.text = "Owned"
		_feedback.text = "Already owned"
		return
	elif _shop.status(item.id) == Shop.Status.AVAILABLE:
		_feedback.text = "Delivery at the rear of the garage"
		_buy.text = "Buy for " + _coins(_shop.price(item))
	else:
		return
	_buy.add_theme_stylebox_override("normal", close_button.get_theme_stylebox("normal"))


func _purchase() -> void:
	if items.is_empty():
		return
	var item: Shop.Entry = items[_selected]
	if tab == 2 and machine.is_empty():
		select_tab(2, item.id)
		return
	if tab == 0:
		_shop._unlocks.begin(item)
		refresh()
		return
	var repeat_purchase := tab == 1 and item.id in [&"press", &"conveyor", &"juice_tank", &"left_bend", &"right_bend"] and _shop.owns(item.id)
	var result := _shop.purchase(item.id, _owner(item), repeat_purchase)
	refresh()
	match result:
		Shop.Result.SUCCESS:
			if tab == 2 and item.id in [&"belt_slots",&"extra_size",&"collector_store",&"collector_rate",&"hopper_rate",&"hopper_limit",&"hopper_tank"]:
				_description.text = "Equipment upgraded • " + _shop.machine_name(machine)
			elif tab == 1:
				_feedback.text = "Box delivered at the back of the garage"
		Shop.Result.NO_SPACE:
			_feedback.text = "Clear the delivery area first"
		Shop.Result.INSUFFICIENT_FUNDS:
			_feedback.text = "Not enough coins"


func back() -> void:
	select_tab(2 if not machine.is_empty() else 1)


func _next_page() -> bool:
	if tab != 2 or not machine.is_empty() or _shop.upgradeable_machines().size() <= 8:
		return false
	page += 1
	select_tab(2)
	return true


func handle_key(code: Key) -> bool:
	if code == KEY_PAGEDOWN:
		return _next_page()
	if code == KEY_TAB:
		select_tab((tab + 1) % 3)
		return true
	if code == KEY_BACKSPACE:
		back()
		return true
	var next := _selected
	match code:
		KEY_LEFT:
			next -= 1
		KEY_RIGHT:
			next += 1
		KEY_UP:
			next -= _grid.columns
		KEY_DOWN:
			next += _grid.columns
		KEY_ENTER, KEY_KP_ENTER:
			_purchase()
			return true
		_:
			return false
	_selected = clampi(next, 0, items.size() - 1)
	refresh()
	return true


func handle_press(point: Vector2) -> bool:
	if $Rows/Footer/Disclaimer.get_global_rect().has_point(point) and _next_page():
		return true
	for i in tabs.size():
		if tabs[i].get_global_rect().has_point(point):
			if i == 3:
				back()
			else:
				select_tab(i)
			return true
	if items.is_empty():
		return false
	if _buy.get_global_rect().has_point(point):
		_purchase()
		return true
	for i in _grid.get_child_count():
		if _grid.get_child(i).get_global_rect().has_point(point):
			_selected = i
			if tab == 2 and machine.is_empty():
				select_tab(2, items[i].id)
			else:
				refresh()
			return true
	return false
