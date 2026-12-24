extends Node
## Phone half of the end-to-end test: runs the real app, connects to a game
## at 127.0.0.1, calibrates, and taps fire three times using real touches.
##   godot --headless res://tests/e2e_phone.tscn  (with the game's e2e host running)

var app: Control
var _t := 0.0
var _step := 0


func _ready() -> void:
	app = preload("res://main.tscn").instantiate()
	add_child(app)
	await get_tree().process_frame
	app.client.manual_ip = "127.0.0.1"


func _process(delta: float) -> void:
	_t += delta
	if _t > 25.0:
		print("FAIL: phone never finished (mode %d)" % app.mode)
		get_tree().quit(1)
		return
	var size := get_viewport().get_visible_rect().size
	match _step:
		0:
			if app.mode == app.Mode.CALIBRATE:
				print("PASS: phone joined as player %d" % (app.client.player + 1))
				_key(KEY_VOLUMEUP)  # pull the trigger to calibrate
				_step = 1
		1:
			if app.mode == app.Mode.PLAYING:
				print("PASS: phone calibrated with the trigger (scheme %s)" % ("PISTOL" if app.scheme == app.Scheme.PISTOL else "REMOTE"))
				_step = 2
				_t = 18.0
		2, 3, 4:
			if fmod(_t, 0.3) < delta:
				_key(KEY_VOLUMEUP if _step != 3 else KEY_VOLUMEDOWN)  # both buttons fire
				_step += 1
		5:
			_tap(size * Vector2(0.5, 0.6))  # pistol: screen tap = reload
			print("PASS: tapped the screen to reload")
			_step = 6
		6:
			if _t > 21.0:
				app.scheme = app.Scheme.REMOTE
				_tap(size * Vector2(0.5, 0.8))  # remote: tap = fire
				print("PASS: switched to Remote and tapped to fire")
				_step = 7
		7:
			# Keep streaming so the host can check, then leave.
			if _t > 23.0:
				print("DONE phone")
				get_tree().quit(0)


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)


func _tap(pos: Vector2) -> void:
	var down := InputEventScreenTouch.new()
	down.position = pos
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventScreenTouch.new()
	up.position = pos
	up.pressed = false
	Input.parse_input_event(up)
