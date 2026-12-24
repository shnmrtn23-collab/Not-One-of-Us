extends Node
## DevTools (autoload): playtest helpers. Only in debug builds (running from
## the editor); exported games never see them. F1 shows the keys.
##
##   F1  this help               F6  skip ahead 30 m (clears the stop)
##   F3  frame-rate overlay      Shift+F6  skip ahead 120 m
##   F4  free-fly camera         F7  fast-forward (3x) on/off
##   F5  god mode (no damage)    F8  clear the current stop only
##   F9  unlock every night      F12 save a screenshot
## Free-fly: WASD move, Q/E down/up, hold right mouse to look, Shift fast,
## mouse wheel changes speed, H hides the HUD, F4 or Esc returns.

var enabled := false
var god := false
var fast := false

var _overlay: Label
var _help: Label
var _layer: CanvasLayer
var _fly: Camera3D
var _fly_speed := 12.0
var _prev_cam: Camera3D
var _look := false
var _yaw := 0.0
var _pitch := 0.0
var _hud_hidden := false


func _ready() -> void:
	enabled = OS.is_debug_build() and not DisplayServer.get_name() == "headless"
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not enabled:
		return
	_layer = CanvasLayer.new()
	_layer.layer = 120
	add_child(_layer)
	_overlay = _label(Vector2(16, 120), 18)
	_overlay.visible = false
	_help = _label(Vector2(16, 120), 18)
	_help.visible = false
	_help.text = "\n".join([
		"DEV KEYS", "F1   this help", "F3   frame rate / draw calls", "F4   free-fly camera (WASD, Q/E, right-drag to look, Shift fast, wheel speed, H hide HUD)",
		"F5   god mode", "F6   skip ahead 30 m  (Shift: 120 m)", "F7   fast-forward 3x", "F8   clear the current stop",
		"F9   unlock every night", "F12  screenshot (user://shots)"])


func _label(at: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = at
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(1, 1, 0.6))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	_layer.add_child(l)
	return l


func director() -> ReelDirector:
	var cs := get_tree().current_scene
	if cs is ReelDirector or cs == null:
		return cs as ReelDirector
	for c in cs.get_children():  # (a night loaded under a test or wrapper scene)
		if c is ReelDirector:
			return c
	return null


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if _fly:
		_fly_input(event)
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k := (event as InputEventKey).physical_keycode
	var shift := (event as InputEventKey).shift_pressed
	var used := true
	match k:
		KEY_F1:
			_help.visible = not _help.visible
		KEY_F3:
			_overlay.visible = not _overlay.visible
		KEY_F4:
			_toggle_fly()
		KEY_F5:
			god = not god
			_flash("GOD MODE " + ("ON" if god else "OFF"))
		KEY_F6:
			skip(120.0 if shift else 30.0)
		KEY_F7:
			fast = not fast
			Engine.time_scale = 3.0 if fast else 1.0
			_flash("FAST-FORWARD " + ("3x" if fast else "OFF"))
		KEY_F8:
			clear_stop()
			_flash("STOP CLEARED")
		KEY_F9:
			if has_node("/root/Save"):
				Save.unlocked = Save.NIGHTS.size()
				Save.save_file()
			_flash("ALL NIGHTS UNLOCKED")
		KEY_F12:
			_screenshot()
		KEY_ESCAPE:
			used = _fly != null
			if _fly:
				_toggle_fly()
		_:
			used = false
	if used:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not enabled:
		return
	if _overlay.visible:
		var d := director()
		var lines := [
			"%d FPS   %.1f ms" % [Engine.get_frames_per_second(), 1000.0 / maxf(1.0, Engine.get_frames_per_second())],
			"draw calls %d   triangles %dk   objects %d" % [
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)],
			"video memory %d MB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576),
		]
		if d:
			lines.append("%s   rail %.0f / %.0f m%s%s" % [d.scene_file_path.get_file().get_basename(), d.runner.progress, d.runner.get_length(),
				"   STOPPED (wave %d)" % d._waiting_wave if d._waiting_wave >= 0 else "", "   [GOD]" if god else ""])
		_overlay.text = "\n".join(lines)
	if _fly:
		_fly_move(delta)


# --- Skipping --------------------------------------------------------------------

## Kill whatever's holding the truck and let it roll on.
func clear_stop() -> void:
	var d := director()
	if d == null:
		return
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as EnemyBase
		if e and not e.is_dead():
			e.receive_hit(9999.0, 0, false, e.aim_point())
	d._waiting_wave = -1
	if not d._finished:
		d.runner.start()


## Jump the truck forward `metres`, quietly skipping the events on the way
## (set pieces you pass this way won't play; that's the point).
func skip(metres: float) -> void:
	var d := director()
	if d == null:
		return
	clear_stop()
	var r := d.runner
	var to := minf(r.progress + metres, r.get_length() - 1.0)
	while r._next < r._events.size() and r._events[r._next].at_distance <= to:
		var ev: RailEvent = r._events[r._next]
		r._next += 1
		if ev.kind == RailEvent.Kind.SET_SPEED or ev.kind == RailEvent.Kind.BRANCH:
			r.event_reached.emit(ev)  # keep the pace and the route right
	r.progress = to
	r.clear_look()
	_flash("SKIPPED TO %.0f m" % to)


# --- Free-fly camera ----------------------------------------------------------------

func _toggle_fly() -> void:
	if _fly:
		_fly.queue_free()
		_fly = null
		get_tree().paused = false
		if is_instance_valid(_prev_cam):
			_prev_cam.current = true
		_set_hud(true)
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if director() else Input.MOUSE_MODE_VISIBLE
		return
	_prev_cam = get_viewport().get_camera_3d()
	if _prev_cam == null:
		return
	_fly = Camera3D.new()
	_fly.process_mode = Node.PROCESS_MODE_ALWAYS
	_fly.far = 2000.0
	get_tree().current_scene.add_child(_fly)
	_fly.global_transform = _prev_cam.global_transform
	_yaw = _fly.rotation.y
	_pitch = _fly.rotation.x
	_fly.current = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_flash("FREE CAMERA (paused)")


func _fly_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_look = mb.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _look else Input.MOUSE_MODE_VISIBLE
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_fly_speed = minf(_fly_speed * 1.25, 200.0)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_fly_speed = maxf(_fly_speed / 1.25, 1.0)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _look:
		var m := event as InputEventMouseMotion
		_yaw -= m.relative.x * 0.003
		_pitch = clampf(_pitch - m.relative.y * 0.003, -1.5, 1.5)
		_fly.rotation = Vector3(_pitch, _yaw, 0)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_H:
		_set_hud(_hud_hidden)


func _fly_move(delta: float) -> void:
	var v := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): v.z -= 1
	if Input.is_physical_key_pressed(KEY_S): v.z += 1
	if Input.is_physical_key_pressed(KEY_A): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D): v.x += 1
	if Input.is_physical_key_pressed(KEY_Q): v.y -= 1
	if Input.is_physical_key_pressed(KEY_E): v.y += 1
	var sp := _fly_speed * (4.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	# Engine.time_scale doesn't apply while paused, so use real time.
	_fly.global_position += _fly.global_basis * v.normalized() * sp * delta / maxf(Engine.time_scale, 0.01)


func _set_hud(show: bool) -> void:
	_hud_hidden = not show
	var d := director()
	if d and d.hud:
		d.hud.visible = show


# --- Odds and ends -----------------------------------------------------------------

func _screenshot() -> void:
	DirAccess.make_dir_recursive_absolute("user://shots")
	var path := "user://shots/%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	get_viewport().get_texture().get_image().save_png(path)
	_flash("SAVED " + ProjectSettings.globalize_path(path))


func _flash(text: String) -> void:
	if _layer == null:
		return
	var l := _label(Vector2(16, 80), 22)
	l.text = text
	var tw := l.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)
