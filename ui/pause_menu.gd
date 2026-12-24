class_name PauseMenu
extends CanvasLayer
## The in-night pause menu. Esc, P or a gamepad's Start opens and closes it.
## Choose with the mouse, the arrow keys/Enter, a gamepad's d-pad/A, or by
## pointing the phone and pulling the trigger. Left/Right steps a setting
## back; pulling the trigger on it steps it forward (same as the title screen).
##
## The ReelDirector makes one of these in _ready().

const TITLE_SCENE := "res://scenes/title.tscn"
const INK := Color(0.96, 0.94, 0.86)
const TEAL := Color(0.3, 1.0, 0.9)
const AIM_STEPS := [0.6, 0.8, 1.0, 1.25, 1.5, 2.0]  # same as ui/title.gd

signal resumed

var is_open := false
var _screen := "main"
var _items: Array = []
var _labels: Array[Label] = []
var _focus := 0
var _box: VBoxContainer
var _title: Label
var _hint: Label
var _shade: ColorRect
var _mouse_before := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0.72)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.gui_input.connect(_on_gui_input)
	add_child(_shade)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 26)
	_shade.add_child(col)
	_title = _label(72)
	_title.text = "- INTERMISSION -"
	col.add_child(_title)
	_box = VBoxContainer.new()
	_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 6)
	col.add_child(_box)
	_hint = _label(22)
	_hint.modulate.a = 0.6
	col.add_child(_hint)
	visible = false
	GunInput.paused_click.connect(_on_trigger)


func open() -> void:
	if is_open or get_tree().paused:
		return  # a lost phone or the free-fly camera already has the pause
	is_open = true
	visible = true
	get_tree().paused = true
	_mouse_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_last_aim = GunInput.get_aim_uv(0)  # hover follows the aim only once it moves
	_show("main")


func close() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	var jammed: bool = has_node("/root/PhoneHost") and int(PhoneHost.get("_jammed_player")) >= 0
	if not jammed:
		get_tree().paused = false  # a phone that dropped meanwhile keeps its pause
	Input.mouse_mode = _mouse_before
	resumed.emit()


func toggle() -> void:
	if is_open:
		if _screen == "settings":
			_show("main")
		else:
			close()
	else:
		open()


static func is_pause_event(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		return event.physical_keycode in [KEY_ESCAPE, KEY_P]
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_START
	return false


func _input(event: InputEvent) -> void:
	if is_pause_event(event):
		if not is_open and get_tree().paused:
			return  # someone else's pause (lost phone, DevTools fly)
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not is_open:
		return
	var used := true
	if event.is_action_pressed("ui_down"):
		_move(1)
	elif event.is_action_pressed("ui_up"):
		_move(-1)
	elif event.is_action_pressed("ui_left"):
		_step(-1)
	elif event.is_action_pressed("ui_right"):
		_step(1)
	elif event.is_action_pressed("ui_accept"):
		_activate(_focus)
	elif event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		toggle()
	else:
		used = false
	if used and is_inside_tree():
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not is_open:
		return
	# The phone's aim (and the gamepad's) hovers the menu like a mouse.
	var i := _item_at(GunInput.get_aim_screen(0, get_viewport()))
	if i >= 0 and i != _focus and _aim_moved():
		_focus = i
		_refresh()


var _last_aim := Vector2(-1, -1)


func _aim_moved() -> bool:
	var a := GunInput.get_aim_uv(0)
	var moved := a.distance_to(_last_aim) > 0.002
	_last_aim = a
	return moved


func _on_gui_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventMouseMotion:
		var i := _item_at(event.position)
		if i >= 0 and i != _focus:
			_focus = i
			_refresh()
	elif event is InputEventMouseButton and event.pressed:
		var i := _item_at(event.position)
		if i < 0:
			return
		_focus = i
		if event.button_index == MOUSE_BUTTON_LEFT:
			_activate(i)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_step(-1)


## The phone's trigger (and a click, which also lands here while paused).
func _on_trigger(player_id: int) -> void:
	if not is_open or player_id != 0:
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return  # the mouse click is handled by _on_gui_input
	var i := _item_at(GunInput.get_aim_screen(0, get_viewport()))
	_activate(i if i >= 0 else _focus)


func _item_at(p: Vector2) -> int:
	for i in _labels.size():
		var r := _labels[i].get_global_rect().grow_individual(0, 3, 0, 3)
		r.position.x = 0.0
		r.size.x = get_viewport().get_visible_rect().size.x  # whole row counts
		if r.has_point(p):
			return i
	return -1


# --- Screens ------------------------------------------------------------------

func _show(screen: String) -> void:
	_screen = screen
	_items.clear()
	var arcade: bool = has_node("/root/Save") and not Save.arcade.is_empty()
	match screen:
		"main":
			_title.text = "- INTERMISSION -"
			_items.append({"text": "RESUME", "do": close})
			if not arcade:
				_items.append({"text": "RESTART NIGHT", "do": _restart})
			_items.append({"text": "SETTINGS", "do": func() -> void: _show("settings")})
			_items.append({"text": "QUIT TO TITLE", "do": _quit})
			_hint.text = "Esc / Start to resume"
		"settings":
			_title.text = "- SETTINGS -"
			for key in ["master", "music", "voice", "effects", "ambience"]:
				_items.append({"key": key})
			_items.append({"key": "subtitles"})
			_items.append({"key": "shake"})
			_items.append({"key": "aim"})
			_items.append({"text": "BACK", "do": func() -> void: _show("main")})
			_hint.text = "Pull the trigger or click to step up  ·  Left/Right to step"
	for l in _labels:
		l.queue_free()
	_labels.clear()
	for it in _items:
		var l := _label(44 if screen == "main" else 32)
		_box.add_child(l)
		_labels.append(l)
	_focus = 0
	_refresh()


func _refresh() -> void:
	for i in _items.size():
		var it: Dictionary = _items[i]
		var txt: String = setting_text(it.key) if it.has("key") else it.text
		_labels[i].text = ("> %s <" % txt) if i == _focus else txt
		_labels[i].modulate = Color(TEAL, 1.0) if i == _focus else Color(1, 1, 1, 0.85)


func _move(dir: int) -> void:
	_focus = (_focus + dir + _items.size()) % maxi(1, _items.size())
	_refresh()


func _activate(i: int) -> void:
	if i < 0 or i >= _items.size():
		return
	_focus = i
	var it: Dictionary = _items[i]
	if it.has("key"):
		_step(1)
	elif it.has("do"):
		(it.do as Callable).call()


## Step the focused setting up or down.
func _step(dir: int) -> void:
	if _focus >= _items.size() or not _items[_focus].has("key"):
		return
	var key: String = _items[_focus].key
	var st: Dictionary = Save.settings
	match key:
		"subtitles", "shake":
			Save.set_setting(key, not st[key])
		"aim":
			var cur := float(st.aim)
			var at := 0
			for k in AIM_STEPS.size():
				if absf(AIM_STEPS[k] - cur) < absf(AIM_STEPS[at] - cur):
					at = k
			Save.set_setting("aim", AIM_STEPS[(at + dir + AIM_STEPS.size()) % AIM_STEPS.size()])
		_:
			var v := roundi(float(st[key]) * 10.0) + dir
			v = 0 if v > 10 else (10 if v < 0 else v)
			Save.set_setting(key, v / 10.0)
	_refresh()


static func setting_text(key: String) -> String:
	var st: Dictionary = Save.settings
	match key:
		"master", "music", "voice", "effects", "ambience":
			var n := roundi(float(st.get(key, 1.0)) * 10.0)
			var name: String = {"master": "MASTER VOLUME", "music": "MUSIC", "voice": "VOICES",
				"effects": "EFFECTS", "ambience": "NIGHT SOUNDS"}[key]
			return "%s   %s%s" % [name, "|".repeat(n), ".".repeat(10 - n)]
		"subtitles":
			return "SUBTITLES   %s" % ("ON" if st.subtitles else "OFF")
		"shake":
			return "SCREEN SHAKE   %s" % ("ON" if st.shake else "OFF")
		"aim":
			return "AIM SENSITIVITY   %.2fx" % float(st.aim)
	return key


func _restart() -> void:
	close()
	ReelDirector.skip_wait_once = true  # same players, straight back in
	get_tree().reload_current_scene()


func _quit() -> void:
	close()
	Sfx.set_projector(true)
	if has_node("/root/Save"):
		Save.end_arcade()
	get_tree().change_scene_to_file(TITLE_SCENE)


func _label(size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	return l
