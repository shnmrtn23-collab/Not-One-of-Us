extends Node
## Pause menu, night-sounds volume, shot-blocking scenery and the gamepad.
##   godot --headless res://tests/menus_input_test.tscn

var _failures := 0
var _fires := 0


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
	await _frames(2)


func _pad(button: JoyButton, down := true) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = down
	e.device = 0
	Input.parse_input_event(e)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# --- Night sounds slider. ---
	_check(Save.settings.has("ambience"), "settings have a NIGHT SOUNDS volume")
	_check(AudioServer.get_bus_index("Ambience") >= 0, "an Ambience bus exists")
	_check(Sfx.get_node("Ambience").bus == "Ambience", "the ambience loop plays on it")
	Save.set_setting("ambience", 0.5)
	var db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambience"))
	_check(absf(db - linear_to_db(0.5)) < 0.1, "the slider sets its volume (%.1f dB)" % db)
	Save.set_setting("ambience", 0.0)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Ambience")), "0 mutes it")
	Save.set_setting("ambience", 1.0)
	_check(PauseMenu.setting_text("ambience").begins_with("NIGHT SOUNDS"), "the menus label it")

	var r = load("res://scenes/night_05.tscn").instantiate()
	r.wait_for_phone = false
	add_child(r)
	await _frames(4)

	# --- Pause menu. ---
	var pm: PauseMenu = r.pause_menu
	_check(pm != null, "the night has a pause menu")
	await _key(KEY_ESCAPE)
	_check(pm.is_open and get_tree().paused, "Esc pauses and opens it")
	_check(get_tree().current_scene == self, "Esc no longer drops you at the title")
	var names: Array = pm._items.map(func(it: Dictionary) -> String: return it.get("text", ""))
	_check(names == ["RESUME", "RESTART NIGHT", "SETTINGS", "QUIT TO TITLE"], "items: %s" % str(names))
	await _key(KEY_DOWN)
	await _key(KEY_DOWN)
	_check(pm._focus == 2, "arrow keys move the focus")
	await _key(KEY_ENTER)
	_check(pm._screen == "settings" and pm._items.size() == 9, "SETTINGS opens the sliders (%d rows)" % pm._items.size())
	for i in 4:
		await _key(KEY_DOWN)
	var before: float = Save.settings.ambience
	await _key(KEY_LEFT)
	_check(Save.settings.ambience < before, "Left steps NIGHT SOUNDS down (%.1f -> %.1f)" % [before, Save.settings.ambience])
	await _key(KEY_RIGHT)
	await _key(KEY_ESCAPE)
	_check(pm.is_open and pm._screen == "main", "Esc in settings goes back a page")
	await _key(KEY_ESCAPE)
	_check(not pm.is_open and not get_tree().paused, "Esc again resumes")
	await _key(KEY_P)
	_check(pm.is_open, "P pauses too")
	pm._activate(0)
	await _frames(2)
	_check(not pm.is_open and not get_tree().paused, "RESUME resumes")
	await _pad(JOY_BUTTON_START)
	await _pad(JOY_BUTTON_START, false)
	_check(pm.is_open, "gamepad Start pauses")
	GunInput.fire_pressed.connect(func(_p: int) -> void: _fires += 1)
	GunInput.set_aim_uv(0, Vector2(0.02, 0.02))  # aimed off the menu: the trigger picks the focused row
	await _frames(1)
	GunInput.press_fire(0)
	await _frames(1)
	_check(_fires == 0, "the trigger doesn't shoot while paused")
	_check(not pm.is_open, "the trigger on RESUME resumes")
	await _pad(JOY_BUTTON_START)
	await _pad(JOY_BUTTON_START, false)
	await _pad(JOY_BUTTON_START)
	await _pad(JOY_BUTTON_START, false)
	_check(not pm.is_open and not get_tree().paused, "Start opens and Start again resumes")

	# --- Gamepad. ---
	var pad: Node = GunInput.get_node("GamepadSource")
	GunInput.set_aim_uv(0, Vector2(0.5, 0.5))
	pad.move_aim(Vector2(1, 0), 0.25)
	var uv := GunInput.get_aim_uv(0)
	_check(uv.x > 0.6 and absf(uv.y - 0.5) < 0.001, "stick right moves the crosshair right (%.2f)" % uv.x)
	pad.move_aim(Vector2(0.1, 0.1), 1.0)
	_check(GunInput.get_aim_uv(0) == uv, "a resting stick inside the deadzone doesn't drift")
	_fires = 0
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	await _pad(JOY_BUTTON_RIGHT_SHOULDER, false)
	_check(_fires == 1, "RB fires")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	_check(GunInput.is_ducking(0), "LB ducks")
	await _pad(JOY_BUTTON_LEFT_SHOULDER, false)
	_check(not GunInput.is_ducking(0), "letting go stands back up")

	# --- Shots stop on buildings. ---
	var blocks: Array = r.find_children("ShotBlock", "StaticBody3D", true, false)
	_check(blocks.size() > 10, "Main Street's buildings and cars stop shots (%d blockers)" % blocks.size())
	await get_tree().physics_frame
	await get_tree().physics_frame
	var b: StaticBody3D = blocks[0]
	var c := b.global_position
	var from := c + Vector3(0, 0, 30)
	var q := PhysicsRayQueryParameters3D.create(from, c - Vector3(0, 0, 30))
	q.collide_with_areas = true
	var hit: Dictionary = r.get_world_3d().direct_space_state.intersect_ray(q)
	_check(not hit.is_empty() and hit.collider is StaticBody3D and (hit.collider as Node).name.begins_with("ShotBlock"), "a ray through a building stops on its wall (%s)" % (str(hit.collider.get_parent().name) if not hit.is_empty() else "nothing"))
	_check(b.collision_layer == Kit.BLOCK_LAYER and b.collision_mask == 0, "blockers sit on their own layer")
	r.queue_free()
	await _frames(2)
	print("DONE failures=%d" % _failures)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
