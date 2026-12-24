class_name InitialsEntry
extends CanvasLayer
## Arcade-style initials for the high-score table. Point at a letter's
## arrows and pull the trigger (or click), or type letters on a keyboard,
## or use the d-pad: up/down changes a letter, left/right moves, A or
## Enter is done. Emits done(initials).

signal done(initials: String)

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ.-"
const INK := Paper.INK
const GOLD := Paper.RED  # the letter being set

var title := "NEW HIGH SCORE"
var score := 0
var letters := [0, 0, 0]
var slot := 0
var _finished := false
var _ups: Array[Label] = []
var _downs: Array[Label] = []
var _chars: Array[Label] = []
var _done_label: Label


func _ready() -> void:
	layer = 55
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_theme_stylebox_override("panel", Paper.panel(30.0))
	sheet.anchor_left = 0.5
	sheet.anchor_right = 0.5
	sheet.anchor_top = 0.5
	sheet.anchor_bottom = 0.5
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	shade.add_child(sheet)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 10)
	sheet.add_child(col)
	col.add_child(Paper.label("The Cotton Hollow Gazette", 40, "mast"))
	col.add_child(Paper.rule(true))
	var t := _label(46, INK)
	t.add_theme_font_override("font", Paper.font("head"))
	t.text = title
	col.add_child(t)
	var s := _label(30, INK)
	s.add_theme_font_override("font", Paper.font("italic"))
	s.text = "%s points. Sign your name for the morning edition:" % Paper.commas(score)
	col.add_child(s)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 48)
	col.add_child(row)
	for i in 3:
		var c := VBoxContainer.new()
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(c)
		var up := _label(40, INK)
		up.text = "▲"
		var ch := _label(110, INK)
		ch.add_theme_font_override("font", Paper.font("head"))
		var dn := _label(40, INK)
		dn.text = "▼"
		c.add_child(up)
		c.add_child(ch)
		c.add_child(dn)
		_ups.append(up)
		_chars.append(ch)
		_downs.append(dn)
	_done_label = _label(36, INK)
	_done_label.add_theme_font_override("font", Paper.font("head"))
	_done_label.text = "SEND IT TO PRINT"
	col.add_child(_done_label)
	var h := _label(20, INK)
	h.modulate.a = 0.7
	h.add_theme_font_size_override("font_size", 16)
	h.text = "Point at the arrows and pull the trigger  ·  or type  ·  Enter / A when you're done"
	col.add_child(h)
	GunInput.fire_pressed.connect(_on_fire)
	_refresh()


func initials() -> String:
	var out := ""
	for l in letters:
		out += LETTERS[l]
	return out


func step(i: int, dir: int) -> void:
	letters[i] = (letters[i] + dir + LETTERS.length()) % LETTERS.length()
	slot = i
	_refresh()


func finish() -> void:
	if _finished:
		return
	_finished = true
	if GunInput.fire_pressed.is_connected(_on_fire):
		GunInput.fire_pressed.disconnect(_on_fire)
	done.emit(initials())


func _on_fire(player_id: int) -> void:
	if _finished:
		return
	for pad in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(pad, JOY_BUTTON_A):
			return  # A is "done" here (ui_accept), not a click
	activate_at(GunInput.get_aim_screen(player_id, get_viewport()))


## A trigger pull or click at a screen point.
func activate_at(p: Vector2) -> void:
	for i in 3:
		if _hit(_ups[i], p):
			step(i, 1)
			return
		if _hit(_downs[i], p):
			step(i, -1)
			return
		if _hit(_chars[i], p):
			step(i, 1)
			return
	if _hit(_done_label, p):
		finish()


func _hit(l: Label, p: Vector2) -> bool:
	return l.get_global_rect().grow(10.0).has_point(p)


func _input(event: InputEvent) -> void:
	if _finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var u := OS.get_keycode_string(event.physical_keycode).to_upper()
		if u.length() == 1 and LETTERS.contains(u):
			letters[slot] = LETTERS.find(u)
			slot = mini(slot + 1, 2)
			_refresh()
			get_viewport().set_input_as_handled()
			return
		if event.physical_keycode == KEY_BACKSPACE:
			slot = maxi(slot - 1, 0)
			_refresh()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("ui_up"):
		step(slot, 1)
	elif event.is_action_pressed("ui_down"):
		step(slot, -1)
	elif event.is_action_pressed("ui_left"):
		slot = maxi(slot - 1, 0)
		_refresh()
	elif event.is_action_pressed("ui_right"):
		slot = mini(slot + 1, 2)
		_refresh()
	elif event.is_action_pressed("ui_accept"):
		finish()
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _refresh() -> void:
	for i in 3:
		_chars[i].text = LETTERS[letters[i]]
		_chars[i].modulate = GOLD if i == slot else INK


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l
