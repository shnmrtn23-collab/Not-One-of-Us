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
var _labels: Array[Control] = []  # one ruled box per row
var _texts: Array[Label] = []
var _deks: Array[Label] = []
var _focus := 0
var _box: VBoxContainer
var _title: Label
var _hint: Label
var _shade: ColorRect
var _mouse_before := Input.MOUSE_MODE_VISIBLE
## The playtest note box ("note" screen): what's wrong, in your words.
var _note: TextEdit
var _note_source := "keyboard"


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0.72)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	_shade.gui_input.connect(_on_gui_input)
	add_child(_shade)
	# An extra edition of the Gazette (ui/paper.gd).
	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_theme_stylebox_override("panel", Paper.panel(30.0))
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_top = 0.5
	sheet.anchor_bottom = 0.5
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	sheet.custom_minimum_size = Vector2(760, 0)
	_shade.add_child(sheet)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 8)
	sheet.add_child(col)
	var dateline := HBoxContainer.new()
	dateline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for t in ["VOL. LXII, NO. 214", "COTTON HOLLOW, GA., 1956", "EXTRA"]:
		var d := Paper.label(t, 15, "bold")
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dateline.add_child(d)
	col.add_child(dateline)
	col.add_child(Paper.rule())
	col.add_child(Paper.label("The Cotton Hollow Gazette", 52, "mast"))
	col.add_child(Paper.rule(true))
	_title = Paper.label("PRESSES STOPPED! NIGHT HALTED!", 34, "head")
	col.add_child(_title)
	col.add_child(Paper.rule())
	_box = VBoxContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 8)
	col.add_child(_box)
	_note = TextEdit.new()
	_note.custom_minimum_size = Vector2(700, 150)
	_note.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_note.placeholder_text = "What went wrong? Where, and what did you expect?"
	_note.add_theme_font_override("font", Paper.font("italic"))
	_note.add_theme_font_size_override("font_size", 22)
	_note.add_theme_color_override("font_color", Paper.INK)
	_note.add_theme_color_override("font_placeholder_color", Paper.FADED)
	_note.add_theme_color_override("caret_color", Paper.RED)
	_note.add_theme_stylebox_override("normal", Paper.ruled(false, 10.0))
	_note.add_theme_stylebox_override("focus", Paper.ruled(false, 10.0))
	_note.visible = false
	col.add_child(_note)
	col.move_child(_note, _box.get_index())
	_hint = Paper.label("", 16, "italic", Paper.FADED)
	col.add_child(_hint)
	visible = false
	GunInput.paused_click.connect(_on_trigger)
	if has_node("/root/PhoneHost"):
		PhoneHost.pause_pressed.connect(func(_p: int) -> void:
			if is_inside_tree() and (is_open or not get_tree().paused):
				toggle())
		PhoneHost.note_packet.connect(_on_phone_note)


func open() -> void:
	if is_open or get_tree().paused:
		return  # a lost phone or the free-fly camera already has the pause
	PlaytestNotes.grab(get_viewport())  # the picture before the menu covers it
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
	if _screen == "note":
		_leave_note()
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
		elif _screen == "note":
			_cancel_note()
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
	if is_open and _screen == "note":
		_note_input(event)
		return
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
		var r := _labels[i].get_global_rect().grow(3.0)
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
			_title.text = "PRESSES STOPPED! NIGHT HALTED!"
			_items.append({"text": "RESUME", "dek": "Truck rolls on; townsfolk urged to stay indoors", "do": close})
			if not arcade:
				_items.append({"text": "RESTART NIGHT", "dek": "Gus vows to \"do it right this time\"", "do": _restart})
			_items.append({"text": "SETTINGS", "dek": "Volume, subtitles, aim: full details inside", "do": func() -> void: _show("settings")})
			_items.append({"text": "NOTE A PROBLEM", "dek": "Reader writes in; editor files it with a photograph", "do": func() -> void: open_note("keyboard")})
			_items.append({"text": "QUIT TO TITLE", "dek": "Picture show lets out early; patrons sent home", "do": _quit})
			_hint.text = "Esc / Start to resume  ·  point and pull the trigger to choose"
		"settings":
			_title.text = "SETTINGS: THE FULL DETAILS"
			for key in ["master", "music", "voice", "effects", "ambience"]:
				_items.append({"key": key})
			_items.append({"key": "subtitles"})
			_items.append({"key": "shake"})
			_items.append({"key": "aim"})
			_items.append({"text": "BACK", "do": func() -> void: _show("main")})
			_hint.text = "Pull the trigger or click to step up  ·  Left/Right to step"
		"note":
			_title.text = "LETTERS TO THE EDITOR"
			_items.append({"text": "SEND IT TO PRINT", "do": _send_note})
			_items.append({"text": "NEVER MIND", "do": _cancel_note})
			_hint.text = "Type the problem  ·  Enter sends, Shift+Enter for a new line  ·  or type it on your phone"
	for l in _labels:
		l.queue_free()
	_labels.clear()
	_texts.clear()
	_deks.clear()
	for it in _items:
		var row := PanelContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rc := VBoxContainer.new()
		rc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rc.add_theme_constant_override("separation", -2)
		row.add_child(rc)
		var t := Paper.label("", 30 if screen == "main" else 22, "head" if screen == "main" else "bold", Paper.INK, HORIZONTAL_ALIGNMENT_LEFT)
		rc.add_child(t)
		var d := Paper.label(it.get("dek", ""), 15, "italic", Paper.INK, HORIZONTAL_ALIGNMENT_LEFT)
		d.visible = it.has("dek")
		rc.add_child(d)
		_box.add_child(row)
		_labels.append(row)
		_texts.append(t)
		_deks.append(d)
	_note.visible = screen == "note"
	if screen == "note":
		_note.grab_focus.call_deferred()
	elif _note.has_focus():
		_note.release_focus()
	_focus = 0
	_refresh()


func _refresh() -> void:
	for i in _items.size():
		var it: Dictionary = _items[i]
		var on := i == _focus
		_texts[i].text = setting_text(it.key) if it.has("key") else it.text
		var ink := Paper.PAPER if on else Paper.INK
		_texts[i].add_theme_color_override("font_color", ink)
		_deks[i].add_theme_color_override("font_color", ink)
		_labels[i].add_theme_stylebox_override("panel", Paper.ruled(on, 8.0))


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


# --- Playtest notes (core/playtest_notes.gd) ------------------------------------

## Open the note box. `source` says where the typing will come from.
func open_note(source := "keyboard") -> void:
	if not is_open:
		if get_tree().paused:
			return  # someone else's pause
		open()
	_note_source = source
	_note.text = ""
	_show("note")
	if has_node("/root/PhoneHost"):
		PhoneHost.notify_all(SaucerProto.Ev.NOTE, 1)  # phones pop their note box too


func _send_note() -> void:
	_file_note(_note.text, _note_source)


func _file_note(text: String, source: String) -> void:
	var n := PlaytestNotes.save(text, get_parent(), source)
	_leave_note()
	_show("main")
	if n > 0:
		_title.text = "LETTER NO. %d RECEIVED AND FILED" % n


func _cancel_note() -> void:
	_leave_note()
	_show("main")


func _leave_note() -> void:
	if _note.has_focus():
		_note.release_focus()
	if has_node("/root/PhoneHost"):
		PhoneHost.notify_all(SaucerProto.Ev.NOTE, 0)


func _note_input(event: InputEvent) -> void:
	var handled := false
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		if k == KEY_ESCAPE:
			_cancel_note()
			handled = true
		elif (k == KEY_ENTER or k == KEY_KP_ENTER) and not (event as InputEventKey).shift_pressed:
			if _note.has_focus() or _note.text.strip_edges() != "":
				_send_note()
			else:
				_activate(_focus)
			handled = true
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_B or event.button_index == JOY_BUTTON_START:
			_cancel_note()
			handled = true
		elif event.button_index == JOY_BUTTON_A:
			_activate(_focus)
			handled = true
	if handled and is_inside_tree():
		get_viewport().set_input_as_handled()


## A phone's note box: OPEN pauses (keeping the picture), TEXT files it.
func _on_phone_note(_player: int, kind: int, text: String) -> void:
	if not is_inside_tree():
		return
	match kind:
		SaucerProto.NoteKind.OPEN:
			if _screen == "note" and is_open:
				return
			open_note("phone")
		SaucerProto.NoteKind.TEXT:
			if not is_open:
				if get_tree().paused:
					return
				open()  # (takes the picture now)
			_file_note(text, "phone")
		SaucerProto.NoteKind.CANCEL:
			if is_open and _screen == "note":
				_cancel_note()
