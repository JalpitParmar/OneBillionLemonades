extends CanvasLayer

const World := preload("res://scenes/main/main.tscn")
const DEFAULTS := {"Master":85, "Effects":80, "Graphics":1, "Shadows":1, "Mouse":100, "Swipe":100}
var settings := {}
var config_path := "user://preferences.cfg"
var slot := "user://lemonades_v1.save"
var world
var player
var home := true
var start_failed := false
var page := ""
var panel := ColorRect.new()
var list := VBoxContainer.new()
var pause_button := Button.new()
var click := AudioStreamPlayer.new()
var camera := Camera3D.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	layer = 20
	get_tree().quit_on_go_back = false
	_audio()
	var config := ConfigFile.new()
	config.load(config_path)
	for key in DEFAULTS:
		var value = config.get_value("settings",key,DEFAULTS[key])
		settings[key] = value if value is int and value >= _minimum(key) and value <= _maximum(key) else DEFAULTS[key]
	add_child(camera)
	camera.position = Vector3(1.5,2.4,2.9)
	camera.look_at(Vector3(-1.25,1.05,-2.5))
	add_child(pause_button)
	pause_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_button.offset_left = -150
	pause_button.offset_right = -44
	pause_button.offset_top = 138
	pause_button.offset_bottom = 200
	pause_button.text = "Pause"
	var pause_style := StyleBoxFlat.new()
	pause_style.bg_color = Color("#103a3c")
	pause_style.set_corner_radius_all(16)
	pause_button.add_theme_stylebox_override("normal",pause_style)
	pause_button.add_theme_font_size_override("font_size",21)
	pause_button.pressed.connect(pause_game)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.color = Color(0.025,0.10,0.13,0.55)
	var center := CenterContainer.new()
	panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	var surface := StyleBoxFlat.new()
	surface.bg_color = Color(0.025,0.105,0.13,0.92)
	surface.set_corner_radius_all(24)
	surface.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel",surface)
	center.add_child(card)
	card.add_child(list)
	list.custom_minimum_size.x = 490
	list.add_theme_constant_override("separation",12)
	_boot(false)


func _audio() -> void:
	if AudioServer.get_bus_index("Effects") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,"Effects")
	var tone := AudioStreamWAV.new()
	tone.mix_rate = 22050
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	samples.resize(2400)
	for i in 1200:
		samples.encode_s16(i*2,int(6800*sin(i*0.185)*pow(1-i/1200.0,3)))
	tone.data = samples
	click.stream = tone
	click.bus = &"Effects"
	add_child(click)


func _boot(fresh: bool) -> void:
	get_tree().paused = true
	page = "loading"
	panel.show()
	pause_button.hide()
	if world:
		world.queue_free()
		remove_child(world)
	world = World.instantiate()
	world.process_mode = PROCESS_MODE_PAUSABLE
	player = world.get_node("Player")
	player.saves.path = slot
	player.saves.fresh_start = fresh
	add_child(world)
	player.get_node("HUD").hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	camera.make_current()
	_finish_boot.call_deferred(fresh)


func _finish_boot(fresh: bool) -> void:
	_apply()
	if fresh:
		if player.saves.save_now():
			resume()
		else:
			start_failed = true
			_boot(false)
		return
	home = true
	menu()
	if start_failed:
		_label("Could not start a new save.",20)
		start_failed = false


func _apply() -> void:
	for key in ["Master","Effects"]:
		var bus := AudioServer.get_bus_index(key)
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(settings[key]/100.0,0.001)))
		AudioServer.set_bus_mute(bus,settings[key] == 0)
	get_viewport().scaling_3d_scale = [0.7,0.85,1.0][settings.Graphics]
	world.get_node("Sun").shadow_enabled = settings.Shadows > 0
	world.get_node("Sun").directional_shadow_max_distance = [10,16,23][settings.Shadows]
	player.mouse_scale = settings.Mouse/100.0
	player.touch_scale = settings.Swipe/100.0


func _change(value: float, key: String) -> void:
	settings[key] = int(value)
	_apply()
	var config := ConfigFile.new()
	for name_key in settings:
		config.set_value("settings",name_key,settings[name_key])
	if config.save(config_path) != OK:
		list.get_child(0).text = "Settings could not be saved"


func _minimum(key: String) -> int:
	return 25 if key in ["Mouse","Swipe"] else 0


func _maximum(key: String) -> int:
	if key in ["Graphics","Shadows"]:
		return 2
	return 250 if _minimum(key) else 100


func _label(title: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Color("#ffe376"))
	label.add_theme_constant_override("outline_size",5)
	list.add_child(label)
	return label


func _open(id: String, title: String) -> void:
	page = id
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	_label(title,42)


func _button(title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 62
	button.add_theme_font_size_override("font_size",24)
	for state in ["normal","hover","pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#113c44") if state == "normal" else Color("#186560")
		style.set_corner_radius_all(14)
		button.add_theme_stylebox_override(state,style)
	button.pressed.connect(func(): click.play())
	button.pressed.connect(action)
	list.add_child(button)


func preferences() -> void:
	_open("settings","Settings")
	var names := ["Master volume","Sound effects","Graphics quality","Shadows","Mouse sensitivity","Touch sensitivity"]
	for key in settings:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 59
		list.add_child(row)
		var label := Label.new()
		label.text = names[settings.keys().find(key)]
		label.custom_minimum_size.x = 226
		label.add_theme_font_size_override("font_size",21)
		row.add_child(label)
		if key in ["Graphics","Shadows"]:
			var choice := OptionButton.new()
			choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for option in (["Low","Balanced","High"] if key == "Graphics" else ["Off","Near","Far"]):
				choice.add_item(option)
			choice.selected = settings[key]
			choice.item_selected.connect(_change.bind(key))
			row.add_child(choice)
		else:
			var slider := HSlider.new()
			slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slider.custom_minimum_size.y = 44
			slider.min_value = _minimum(key)
			slider.max_value = _maximum(key)
			slider.value = settings[key]
			slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slider.value_changed.connect(_change.bind(key))
			slider.drag_ended.connect(func(_changed): click.play())
			row.add_child(slider)
	_button("Back",menu)


func menu() -> void:
	_open("menu","One Billion Lemonades" if home else "Paused")
	if home:
		if player.saves.blocked:
			_label("Unreadable or newer save protected",20)
		else:
			if player.saves._primary_valid or player.saves.recovered:
				_button("Continue",resume)
				_button("Play",confirm_new)
				if player.saves.recovered:
					_label("Recovered progress • %d sales" % player.lemonade_stand.total_sold,20)
			else:
				_button("Play",resume)
				_label("No saved game found",20)
		_button("Settings",preferences)
		if not OS.has_feature("mobile") and not OS.has_feature("web"):
			_button("Exit",get_tree().quit)
	else:
		_button("Resume",resume)
		_button("Settings",preferences)
		_button("Save Game",save_game)
		_button("Main Menu",confirm_leave)


func confirm_new() -> void:
	_open("confirm","Start a new game?")
	_label("Your current save will be archived.",21)
	_button("Start new game",start_new)
	_button("Cancel",menu)


func start_new() -> void:
	var source: String = player.saves.recovery_path if player.saves.recovered else slot
	var archive := slot + ".archive-" + str(Time.get_unix_time_from_system())
	var checksum := FileAccess.get_sha256(source)
	if checksum.is_empty() or FileAccess.file_exists(archive) or DirAccess.copy_absolute(source,archive) != OK or FileAccess.get_sha256(archive) != checksum:
		menu()
		_label("Backup failed. Progress unchanged.",20)
		return
	_boot(true)


func save_game() -> void:
	_open("saving","Saving…")
	await get_tree().process_frame
	await get_tree().process_frame
	var saved: bool = player.saves.save_now()
	menu()
	_label("Game saved" if saved else player.saves.last_error,21)


func confirm_leave() -> void:
	_open("confirm","Return to main menu?")
	_button("Save and return",leave)
	_button("Cancel",menu)


func leave() -> void:
	if player.saves.save_now():
		_boot(false)
	else:
		menu()
		_label(player.saves.last_error,21)


func pause_game() -> void:
	if page != "" or player.controls.unlocks.is_open():
		return
	get_tree().paused = true
	player.controls._reset_touches()
	player._cancel_interaction()
	player._jump_pending = false
	player._drop_pending = false
	player._aux_pending = false
	player.get_node("HUD").hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pause_button.hide()
	panel.show()
	menu()


func resume() -> void:
	home = false
	page = ""
	panel.hide()
	pause_button.show()
	player.get_node("HUD").show()
	player.camera.make_current()
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_tree().paused = false


func _process(_delta: float) -> void:
	if page == "":
		pause_button.visible = not player.controls.unlocks.is_open()


func _back() -> void:
	if page == "":
		pause_game()
	elif page in ["settings","confirm"]:
		menu()
	elif page == "menu" and not home:
		resume()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if not player.controls.unlocks.is_open():
			get_viewport().set_input_as_handled()
			_back()
	elif event is InputEventScreenTouch and event.pressed and pause_button.visible and pause_button.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		pause_game()
