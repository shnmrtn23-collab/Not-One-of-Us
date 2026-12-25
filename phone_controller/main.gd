extends Control
## Saucer Remote: the phone side of The Saucer Drive-In.
## Built to be used without looking at it:
## Two control schemes:
##   PISTOL (default): hold the phone on its side, volume buttons up. Either
##     volume button is the trigger. To reload, stop and tap the screen -
##     like changing a clip. Hold the screen to recenter.
##   REMOTE: hold it flat. Tap the lower area to fire, flick down (or fire on
##     empty) to reload, hold the top strip to recenter.
## The screen is a dim wash of your player color.

enum Mode { SEARCHING, CALIBRATE, PLAYING }
enum Scheme { PISTOL, REMOTE }

const SETTINGS_PATH := "user://settings.cfg"
const STRIP_FRAC := 0.14      # top recenter strip
const FIRE_TOP_FRAC := 0.36   # fire zone starts here and runs to the bottom
const RECENTER_HOLD := 0.4
const PISTOL_RECENTER_HOLD := 0.7
const TAP_MAX_TIME := 0.22
const TAP_MAX_MOVE := 24.0
const TOUCH_DEG_PER_PX := 0.06

var mode: Mode = Mode.SEARCHING
var aim := GyroAim.new()
var touch_aim := false
var calibrated := false

var client: RemoteClient
var walkie: Walkie

var _gyro_seen := false
var _gyro_check_t := 3.0
var _auto_touch := false
var _acc_smooth := Vector3.ZERO
var _was_ducking := false
var _strip_touch := -1
var _strip_t := 0.0
var _strip_done := false
var scheme: Scheme = Scheme.PISTOL
var _pad_touches: Dictionary = {}  # touch index -> {start, pos, moved}
var _flash := 0.0
var _flash_color := Color.WHITE
var _note := ""
var _note_t := 0.0

var _bg: ColorRect
var _title: Label
var _status: Label
var _strip_label: Label
var _fire_label: Label
var _reload_btn: Button
var _gear_btn: Button
var _pause_btn: Button
var _note_btn: Button
## The playtest note box: type what went wrong; it's filed on the PC.
var _note_panel: PanelContainer
var _note_edit: TextEdit
var _settings: PanelContainer
var _sens_slider: HSlider
var _sens_label: Label
var _grip_opt: OptionButton
var _inv_x: CheckButton
var _inv_y: CheckButton
var _touch_chk: CheckButton
var _scheme_opt: OptionButton
var _walkie_slider: HSlider
var _walkie_label: Label
var _ip_edit: LineEdit


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	client = RemoteClient.new()
	client.name = "Client"
	client.device_name = _device_name()
	add_child(client)
	walkie = Walkie.new()
	walkie.name = "Walkie"
	add_child(walkie)
	client.connected.connect(_on_connected)
	client.disconnected.connect(_on_disconnected)
	client.event_received.connect(_on_event)

	_build_ui()
	_load_settings()
	_set_mode(Mode.SEARCHING)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		client.leave()


# --- Frame loop -------------------------------------------------------------

func _process(delta: float) -> void:
	var g := Input.get_gyroscope()
	if g != Vector3.ZERO and not _gyro_seen:
		_gyro_seen = true
		if _auto_touch:  # gyro woke up late: switch back to it
			_auto_touch = false
			_touch_chk.button_pressed = false
	if _gyro_check_t > 0.0:
		_gyro_check_t -= delta
		if _gyro_check_t <= 0.0 and not _gyro_seen and not touch_aim:
			_auto_touch = true
			_touch_chk.button_pressed = true
			_show_note("No gyro data - switched to drag-to-aim")
			_note_t = 8.0

	if mode == Mode.PLAYING and not touch_aim and not _blocking():
		# Flick-to-reload only in REMOTE; in PISTOL reloading is deliberate.
		if aim.step(g, delta, _gravity()) and scheme == Scheme.REMOTE:
			_reload()

	if _strip_touch >= 0 and not _strip_done and mode == Mode.PLAYING:
		_strip_t += delta
		if _strip_t >= _recenter_hold():
			_strip_done = true
			_recenter()

	client.yaw = aim.yaw
	client.pitch = aim.pitch
	client.flags = (SaucerProto.FLAG_CALIBRATED if calibrated else 0) \
		| (SaucerProto.FLAG_TOUCH_AIM if touch_aim else 0) \
		| (SaucerProto.FLAG_MANUAL_RELOAD if scheme == Scheme.PISTOL else 0) \
		| (SaucerProto.FLAG_DUCKING if aim.ducking and mode == Mode.PLAYING else 0)
	if aim.ducking != _was_ducking:
		_was_ducking = aim.ducking
		_buzz(30 if aim.ducking else 15)
		if aim.ducking:
			_show_note("IN COVER - raise to pop up")
		client.flush()

	_flash = maxf(0.0, _flash - delta * 4.0)
	if _note_t > 0.0:
		_note_t -= delta
	_update_visuals()


# --- Touch handling ---------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		_on_key(event)
		return
	if _blocking():
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_drag(event)


## Volume rocker as a trigger (Godot passes it to us and stops it changing
## the phone's volume - see override_volume_buttons in project settings).
func _on_key(e: InputEventKey) -> void:
	var up := e.keycode == KEY_VOLUMEUP or e.physical_keycode == KEY_VOLUMEUP
	var down := e.keycode == KEY_VOLUMEDOWN or e.physical_keycode == KEY_VOLUMEDOWN
	if not (up or down) or _blocking() or e.echo:
		return
	get_viewport().set_input_as_handled()
	if e.pressed:
		match mode:
			Mode.SEARCHING:
				return
			Mode.CALIBRATE:
				_calibrate()
				return
		_fire()  # either volume button is the trigger


func _on_touch(e: InputEventScreenTouch) -> void:
	var size := get_viewport_rect().size
	var p := e.position
	if e.pressed:
		if (_gear_btn.visible and _gear_btn.get_global_rect().has_point(p)) or (_reload_btn.visible and _reload_btn.get_global_rect().has_point(p)) or (_pause_btn.visible and _pause_btn.get_global_rect().has_point(p)) or (_note_btn.visible and _note_btn.get_global_rect().has_point(p)):
			return  # buttons handle themselves
		match mode:
			Mode.SEARCHING:
				return
			Mode.CALIBRATE:
				_calibrate()
				return
		if scheme == Scheme.PISTOL:
			# The whole screen is the magazine: tap to reload, hold to recenter.
			_reload()
			_strip_touch = e.index
			_strip_t = 0.0
			_strip_done = false
			return
		if p.y < size.y * STRIP_FRAC:
			_strip_touch = e.index
			_strip_t = 0.0
			_strip_done = false
		elif p.y >= size.y * FIRE_TOP_FRAC:
			if touch_aim:
				_pad_touches[e.index] = {"start": _now(), "pos": p, "moved": 0.0}
			else:
				_fire()
	else:
		if e.index == _strip_touch:
			_strip_touch = -1
		if _pad_touches.has(e.index):
			var t: Dictionary = _pad_touches[e.index]
			_pad_touches.erase(e.index)
			if _now() - t.start <= TAP_MAX_TIME and t.moved <= TAP_MAX_MOVE:
				_fire()


func _on_drag(e: InputEventScreenDrag) -> void:
	if not _pad_touches.has(e.index):
		return
	var t: Dictionary = _pad_touches[e.index]
	t.moved += e.relative.length()
	var k := TOUCH_DEG_PER_PX * aim.sensitivity
	aim.add_degrees(e.relative.x * k, e.relative.y * k)


# --- Actions ----------------------------------------------------------------

func _fire() -> void:
	client.fire_count = (client.fire_count + 1) & 0xFF
	client.flush()
	_buzz(15)
	_flash_with(Color(1, 1, 1, 0.35))


func _reload() -> void:
	if mode != Mode.PLAYING:
		return
	client.reload_count = (client.reload_count + 1) & 0xFF
	client.flush()
	_buzz(30)
	get_tree().create_timer(0.09).timeout.connect(func() -> void: _buzz(30))
	_show_note("RELOADED")


func _recenter() -> void:
	aim.recenter()
	client.recenter_count = (client.recenter_count + 1) & 0xFF
	client.flush()
	_buzz(45)
	_flash_with(Color(0.6, 1.0, 0.7, 0.5))
	_show_note("CENTERED")


func _calibrate() -> void:
	aim.recenter()
	calibrated = true
	client.recenter_count = (client.recenter_count + 1) & 0xFF
	_buzz(60)
	walkie.say("ready")
	_set_mode(Mode.PLAYING)
	client.flush()


# --- Network events ---------------------------------------------------------

func _on_connected(info: Dictionary) -> void:
	aim.range_x = info.range_x
	aim.range_y = info.range_y
	if calibrated:
		_set_mode(Mode.PLAYING)  # reconnect after a hiccup: keep going
	else:
		_set_mode(Mode.CALIBRATE)
	_buzz(80)


func _on_disconnected() -> void:
	_set_mode(Mode.SEARCHING)


func _on_event(ev: int, arg: int) -> void:
	match ev:
		SaucerProto.Ev.VOICE:
			walkie.say_id(arg)
		SaucerProto.Ev.HURT:
			walkie.say("hurt", 0.7)
			_buzz(160)
			_flash_with(Color(1, 0, 0, 0.6))
		SaucerProto.Ev.BULLSEYE:
			walkie.say("bullseye", 0.5)
			_buzz(25)
		SaucerProto.Ev.EMPTY:
			if scheme == Scheme.PISTOL:
				walkie.say("reload")
				_buzz(12)  # dry-fire click
				_show_note("EMPTY - TAP THE SCREEN TO RELOAD")
			else:
				# The PC reloads automatically when you fire on empty.
				_buzz(30)
				get_tree().create_timer(0.09).timeout.connect(func() -> void: _buzz(30))
				_show_note("RELOADING")
		SaucerProto.Ev.REEL_END:
			_buzz(300)
			_show_note("THE END")
		SaucerProto.Ev.NOTE:
			if arg == 1:
				_open_note_box(false)
			else:
				_note_panel.visible = false
				_note_edit.release_focus()


# --- UI ---------------------------------------------------------------------

func _set_mode(m: Mode) -> void:
	mode = m
	_strip_touch = -1
	_pad_touches.clear()
	match m:
		Mode.SEARCHING:
			_title.text = "Looking for\nThe Saucer Drive-In..."
		Mode.CALIBRATE:
			_title.text = "PLAYER %d\n\nPoint at the screen\nand pull the trigger\n(volume button or tap)" % (client.player + 1)
			_status.text = ""
		Mode.PLAYING:
			_title.text = ""


func _update_visuals() -> void:
	var size := get_viewport_rect().size
	var base := Color(0.08, 0.08, 0.1)
	if mode != Mode.SEARCHING:
		base = client.color.darkened(0.72)
	if aim.ducking and mode == Mode.PLAYING:
		base = base.darkened(0.6)
	_bg.color = base.lerp(Color(_flash_color, 1.0), _flash * _flash_color.a)

	var playing := mode == Mode.PLAYING
	var pistol := scheme == Scheme.PISTOL
	_strip_label.visible = playing and not pistol
	_fire_label.visible = playing
	_reload_btn.visible = playing and not pistol
	_pause_btn.visible = mode != Mode.SEARCHING
	_note_btn.visible = mode != Mode.SEARCHING
	if playing:
		_strip_label.text = "HOLD TO RECENTER" if _strip_touch < 0 or _strip_done else "HOLD..."
		if pistol:
			_fire_label.text = "TAP SCREEN\nTO RELOAD\n\nhold to recenter" if _strip_touch < 0 or _strip_done else "HOLD..."
		else:
			_fire_label.text = "DRAG TO AIM\nTAP TO FIRE" if touch_aim else "TAP TO FIRE"
		var note := _note if _note_t > 0.0 else ""
		var gyro := "touch aim" if touch_aim else (("gyro ON · any hold" if aim.using_gravity else "gyro ON · flat hold only") if _gyro_seen else "gyro: no data")
		_status.text = "PLAYER %d  ·  %d ms (±%d)  ·  %s\nsent %d  ·  heard %d\n%s" % [client.player + 1, client.rtt_ms, client.jitter_ms, gyro, client.packets_sent, client.replies, note]
	elif mode == Mode.SEARCHING:
		var target := client.manual_ip if client.manual_ip != "" else "whole Wi-Fi"
		_status.text = "Start the game on the PC (same Wi-Fi).\nThis phone: %s  ·  asking: %s\nsearches %d  ·  answers %d\n%s" % [RemoteClient.local_ip(), target, client.searches_sent, client.replies, _note if _note_t > 0.0 else ""]
	elif mode == Mode.CALIBRATE:
		_status.text = "Connected to %s" % client.host_ip
	queue_redraw()


func _draw() -> void:
	if mode != Mode.PLAYING:
		return
	var size := get_viewport_rect().size
	if scheme == Scheme.PISTOL:
		if _strip_touch >= 0 and not _strip_done:
			var kp := clampf(_strip_t / _recenter_hold(), 0.0, 1.0)
			draw_rect(Rect2(0, size.y * (1.0 - kp), size.x, size.y * kp), Color(1, 1, 1, 0.12))
		return
	var line := Color(1, 1, 1, 0.18)
	draw_line(Vector2(0, size.y * STRIP_FRAC), Vector2(size.x, size.y * STRIP_FRAC), line, 3.0)
	draw_line(Vector2(0, size.y * FIRE_TOP_FRAC), Vector2(size.x, size.y * FIRE_TOP_FRAC), line, 3.0)
	if _strip_touch >= 0 and not _strip_done:
		var k := clampf(_strip_t / _recenter_hold(), 0.0, 1.0)
		draw_rect(Rect2(0, 0, size.x * k, size.y * STRIP_FRAC), Color(1, 1, 1, 0.15))


func _build_ui() -> void:
	_bg = ColorRect.new()
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	move_child(_bg, 0)

	_strip_label = _label(30, Color(1, 1, 1, 0.55))
	_strip_label.anchor_right = 1.0
	_strip_label.anchor_bottom = STRIP_FRAC
	_strip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_strip_label)

	_status = _label(30, Color(1, 1, 1, 0.75))
	_status.anchor_left = 0.05
	_status.anchor_right = 0.95
	_status.anchor_top = STRIP_FRAC + 0.02
	_status.anchor_bottom = FIRE_TOP_FRAC - 0.02
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_status)

	_fire_label = _label(64, Color(1, 1, 1, 0.22))
	_fire_label.anchor_top = FIRE_TOP_FRAC
	_fire_label.anchor_right = 1.0
	_fire_label.anchor_bottom = 1.0
	_fire_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_fire_label)

	_title = _label(52, Color(1, 1, 1, 0.92))
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_title)

	_reload_btn = Button.new()
	_reload_btn.text = "RELOAD"
	_reload_btn.focus_mode = Control.FOCUS_NONE
	_reload_btn.anchor_left = 0.66
	_reload_btn.anchor_right = 0.96
	_reload_btn.anchor_top = FIRE_TOP_FRAC - 0.085
	_reload_btn.anchor_bottom = FIRE_TOP_FRAC - 0.015
	_reload_btn.pressed.connect(_reload)
	add_child(_reload_btn)

	_gear_btn = Button.new()
	_gear_btn.text = "SETTINGS"
	_gear_btn.focus_mode = Control.FOCUS_NONE
	_gear_btn.anchor_left = 0.02
	_gear_btn.anchor_right = 0.30
	_gear_btn.anchor_top = 0.01
	_gear_btn.anchor_bottom = 0.065
	_gear_btn.pressed.connect(func() -> void: _settings.visible = true)
	add_child(_gear_btn)

	_pause_btn = Button.new()
	_pause_btn.text = "PAUSE"
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.anchor_left = 0.70
	_pause_btn.anchor_right = 0.98
	_pause_btn.anchor_top = 0.01
	_pause_btn.anchor_bottom = 0.065
	_pause_btn.pressed.connect(func() -> void:
		client.pause()
		_buzz(20))
	add_child(_pause_btn)

	_note_btn = Button.new()
	_note_btn.text = "NOTE"
	_note_btn.focus_mode = Control.FOCUS_NONE
	_note_btn.anchor_left = 0.36
	_note_btn.anchor_right = 0.64
	_note_btn.anchor_top = 0.01
	_note_btn.anchor_bottom = 0.065
	_note_btn.pressed.connect(func() -> void: _open_note_box(true))
	add_child(_note_btn)

	_build_settings()
	_build_note_box()


func _build_settings() -> void:
	_settings = PanelContainer.new()
	_settings.anchor_left = 0.04
	_settings.anchor_right = 0.96
	_settings.anchor_top = 0.04
	_settings.anchor_bottom = 0.96
	_settings.visible = false
	add_child(_settings)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	_settings.add_child(box)

	var head := _label(44, Color.WHITE)
	head.text = "SETTINGS"
	box.add_child(head)

	_sens_label = _label(30, Color.WHITE)
	box.add_child(_sens_label)
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.4
	_sens_slider.max_value = 2.5
	_sens_slider.step = 0.05
	_sens_slider.custom_minimum_size.y = 60
	_sens_slider.value_changed.connect(func(v: float) -> void:
		aim.sensitivity = v
		_sens_label.text = "Aim sensitivity: %.2fx" % v)
	box.add_child(_sens_slider)

	_grip_opt = OptionButton.new()
	_grip_opt.add_item("Point the top edge at the TV (any hold)", GyroAim.Grip.REMOTE)
	_grip_opt.add_item("Point the back at the TV (like a camera)", GyroAim.Grip.CAMERA)
	_grip_opt.item_selected.connect(func(i: int) -> void: aim.grip = _grip_opt.get_item_id(i) as GyroAim.Grip)
	box.add_child(_grip_opt)

	_inv_x = CheckButton.new()
	_inv_x.text = "Invert left/right"
	_inv_x.toggled.connect(func(on: bool) -> void: aim.invert_x = on)
	box.add_child(_inv_x)
	_inv_y = CheckButton.new()
	_inv_y.text = "Invert up/down"
	_inv_y.toggled.connect(func(on: bool) -> void: aim.invert_y = on)
	box.add_child(_inv_y)
	_scheme_opt = OptionButton.new()
	_scheme_opt.add_item("Pistol: volume buttons fire, tap screen to reload", Scheme.PISTOL)
	_scheme_opt.add_item("Remote: tap screen to fire, flick to reload", Scheme.REMOTE)
	_scheme_opt.item_selected.connect(func(i: int) -> void: scheme = _scheme_opt.get_item_id(i) as Scheme)
	box.add_child(_scheme_opt)

	_walkie_label = _label(30, Color.WHITE)
	box.add_child(_walkie_label)
	_walkie_slider = HSlider.new()
	_walkie_slider.min_value = 0.0
	_walkie_slider.max_value = 1.0
	_walkie_slider.step = 0.05
	_walkie_slider.custom_minimum_size.y = 60
	_walkie_slider.value_changed.connect(func(v: float) -> void:
		walkie.volume = v
		_walkie_label.text = "Walkie-talkie volume: %s" % ("off" if v <= 0.01 else "%d%%" % roundi(v * 100.0)))
	box.add_child(_walkie_slider)

	_touch_chk = CheckButton.new()
	_touch_chk.text = "Touch aiming (no gyro)"
	_touch_chk.toggled.connect(func(on: bool) -> void: touch_aim = on)
	box.add_child(_touch_chk)

	var ip_label := _label(28, Color.WHITE)
	ip_label.text = "PC address (blank = find automatically)"
	box.add_child(ip_label)
	_ip_edit = LineEdit.new()
	_ip_edit.placeholder_text = "e.g. 192.168.1.20"
	_ip_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_URL
	box.add_child(_ip_edit)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var done := Button.new()
	done.text = "DONE"
	done.custom_minimum_size.y = 90
	done.pressed.connect(func() -> void:
		client.manual_ip = _ip_edit.text.strip_edges()
		_settings.visible = false
		_save_settings())
	box.add_child(done)


## Settings or the note box is up: the screen isn't a trigger right now.
func _blocking() -> bool:
	return _settings.visible or (_note_panel != null and _note_panel.visible)


func _build_note_box() -> void:
	_note_panel = PanelContainer.new()
	_note_panel.anchor_left = 0.04
	_note_panel.anchor_right = 0.96
	_note_panel.anchor_top = 0.04
	_note_panel.anchor_bottom = 0.6
	_note_panel.visible = false
	add_child(_note_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	_note_panel.add_child(box)
	var head := _label(40, Color.WHITE)
	head.text = "NOTE A PROBLEM"
	box.add_child(head)
	var sub := _label(24, Color(0.8, 0.8, 0.8))
	sub.text = "The game is paused. Say what went wrong - it's saved on the PC with a picture."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(sub)
	_note_edit = TextEdit.new()
	_note_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_note_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_note_edit.add_theme_font_size_override("font_size", 32)
	_note_edit.placeholder_text = "e.g. the hound went through the bridge rail"
	box.add_child(_note_edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var cancel := Button.new()
	cancel.text = "CANCEL"
	cancel.custom_minimum_size.y = 90
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func() -> void:
		client.note(SaucerProto.NoteKind.CANCEL)
		_note_panel.visible = false
		_note_edit.release_focus())
	row.add_child(cancel)
	var send := Button.new()
	send.text = "SEND"
	send.custom_minimum_size.y = 90
	send.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	send.pressed.connect(func() -> void:
		var t := _note_edit.text.strip_edges()
		if t == "":
			return
		client.note(SaucerProto.NoteKind.TEXT, t)
		_note_panel.visible = false
		_note_edit.release_focus()
		_buzz(40)
		_show_note("NOTE SENT"))
	row.add_child(send)


## Show the note box. `tell_pc`: we opened it here, so pause the game.
func _open_note_box(tell_pc: bool) -> void:
	if _note_panel.visible:
		return
	_settings.visible = false
	_note_edit.text = ""
	_note_panel.visible = true
	_note_edit.grab_focus()
	if tell_pc:
		client.note(SaucerProto.NoteKind.OPEN)
		_buzz(20)


func _label(font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


# --- Helpers ----------------------------------------------------------------

## Down direction from the gravity sensor, falling back to a smoothed
## accelerometer. Zero if the phone has neither.
func _gravity() -> Vector3:
	var gr := Input.get_gravity()
	if gr.length() > 4.0:
		return gr
	var acc := Input.get_accelerometer()
	if acc.length() > 4.0:
		_acc_smooth = acc if _acc_smooth == Vector3.ZERO else _acc_smooth.lerp(acc, 0.1)
		return _acc_smooth
	return Vector3.ZERO


func _buzz(ms: int) -> void:
	Input.vibrate_handheld(ms)


func _flash_with(c: Color) -> void:
	_flash_color = c
	_flash = 1.0


func _show_note(text: String) -> void:
	_note = text
	_note_t = 1.5


func _recenter_hold() -> float:
	return PISTOL_RECENTER_HOLD if scheme == Scheme.PISTOL else RECENTER_HOLD


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _device_name() -> String:
	var n := OS.get_model_name()
	return n if n != "" and n != "GenericDevice" else OS.get_name()


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	_sens_slider.value = cfg.get_value("aim", "sensitivity", 1.0)
	aim.sensitivity = _sens_slider.value
	_sens_label.text = "Aim sensitivity: %.2fx" % aim.sensitivity
	var grip: int = cfg.get_value("aim", "grip", GyroAim.Grip.REMOTE)
	_grip_opt.select(_grip_opt.get_item_index(grip))
	aim.grip = grip as GyroAim.Grip
	_inv_x.button_pressed = cfg.get_value("aim", "invert_x", false)
	_inv_y.button_pressed = cfg.get_value("aim", "invert_y", false)
	# v0.2.0 could save touch aim by accident (gyro was off): ignore that save.
	if cfg.get_value("meta", "version", 1) >= 2:
		_touch_chk.button_pressed = cfg.get_value("aim", "touch", false)
	_walkie_slider.value = cfg.get_value("audio", "walkie", 0.8)
	walkie.volume = _walkie_slider.value
	scheme = cfg.get_value("input", "scheme", Scheme.PISTOL) as Scheme
	_scheme_opt.select(_scheme_opt.get_item_index(scheme))
	_ip_edit.text = cfg.get_value("net", "manual_ip", "")
	client.manual_ip = _ip_edit.text


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("aim", "sensitivity", aim.sensitivity)
	cfg.set_value("aim", "grip", aim.grip)
	cfg.set_value("aim", "invert_x", aim.invert_x)
	cfg.set_value("aim", "invert_y", aim.invert_y)
	cfg.set_value("meta", "version", 2)
	cfg.set_value("aim", "touch", touch_aim and not _auto_touch)
	cfg.set_value("input", "scheme", scheme)
	cfg.set_value("audio", "walkie", walkie.volume)
	cfg.set_value("net", "manual_ip", client.manual_ip)
	cfg.save(SETTINGS_PATH)
