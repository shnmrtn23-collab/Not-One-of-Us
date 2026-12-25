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
	_check(names == ["RESUME", "RESTART NIGHT", "SETTINGS", "NOTE A PROBLEM", "QUIT TO TITLE"], "items: %s" % str(names))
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

	# --- Playtest notes. ---
	var notes_dir := "user://notes_test"
	PlaytestNotes.dir_override = notes_dir
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(notes_dir))
	for f in DirAccess.get_files_at(notes_dir):
		DirAccess.remove_absolute(notes_dir + "/" + f)
	await _key(KEY_ESCAPE)
	pm._activate(3)
	await _frames(2)
	_check(pm._screen == "note" and pm._note.visible, "NOTE A PROBLEM opens the letter box")
	var drawn := DisplayServer.get_name() != "headless"
	_check(PlaytestNotes.shot != null or not drawn, "the picture was taken when the pause started")
	await _key(KEY_P)
	_check(pm.is_open and pm._screen == "note", "typing P doesn't close the menu")
	pm._note.text = "pod walked through the fence"
	await _key(KEY_ENTER)
	_check(pm._screen == "main" and pm._title.text.contains("NO. 1"), "Enter files it (%s)" % pm._title.text)
	var md := FileAccess.get_file_as_string(notes_dir + "/notes.md")
	_check(md.contains("pod walked through the fence") and md.contains("Night 5: MAIN STREET") and md.contains("from the keyboard"),
		"notes.md has the note, the night and the source")
	var pngs := Array(DirAccess.get_files_at(notes_dir)).filter(func(f: String) -> bool: return f.ends_with(".png"))
	_check(pngs.size() == (1 if drawn else 0), "and a screenshot (%s)" % str(pngs))
	await _key(KEY_ESCAPE)
	_check(not pm.is_open, "Esc resumes after")
	# From a phone: OPEN pauses and shows the box, TEXT files it.
	pm._on_phone_note(0, SaucerProto.NoteKind.OPEN, "")
	await _frames(2)
	_check(pm.is_open and pm._screen == "note" and get_tree().paused, "a phone's NOTE button pauses and opens the box")
	pm._on_phone_note(0, SaucerProto.NoteKind.TEXT, "second note from the couch")
	await _frames(2)
	md = FileAccess.get_file_as_string(notes_dir + "/notes.md")
	_check(md.contains("## 2.") and md.contains("second note from the couch") and md.contains("from the phone"), "the phone's text is filed as note 2")
	_check(pm.is_open and pm._screen == "main", "and the game stays paused on the menu")
	pm._show("note")
	pm._on_phone_note(0, SaucerProto.NoteKind.CANCEL, "")
	_check(pm._screen == "main", "CANCEL on the phone closes the box")
	pm.close()
	await _frames(2)
	var pkt := SaucerProto.encode_note(SaucerProto.NoteKind.TEXT, "héllo")
	_check(SaucerProto.note_kind(pkt) == SaucerProto.NoteKind.TEXT and SaucerProto.note_text(pkt) == "héllo", "note packets round-trip")
	PlaytestNotes.dir_override = ""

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
