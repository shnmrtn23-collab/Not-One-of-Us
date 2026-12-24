class_name TitleScreen
extends Node3D
## Title screen: NOT ONE OF US. Pruitt's cotton farm at night, 1956, in
## black-and-white: meteors streak over the fields while something hangs in
## the sky, sweeping a searchlight. Players join with their phones here.
## The menu (Continue / New Game / Night Select / Settings) is worked with
## the gun: point at an item and pull the trigger. Pulling the trigger
## anywhere else picks the top item. Arrow keys and Enter work too.

const FIRST_REEL := "res://scenes/night_01.tscn"
const NEON_PINK := Color(1.0, 0.35, 0.7)
const NEON_TEAL := Color(0.3, 1.0, 0.9)
const INK := Color(0.96, 0.94, 0.86)

var starting := false
## Which menu screen to open on (the Gazette sends you back to its list).
static var start_screen := "main"

var _cam: Camera3D
var _bulbs: Array[MeshInstance3D] = []
var _bulb_mats: Array[StandardMaterial3D] = []
var _t := 0.0
var _prompt: Label
var _slots: Array[Label] = []
var _fade: ColorRect
var _saucer: Node3D
var _beam: Node3D
var _meteors: Node3D
var _next_meteor := 0.5
var _screen := "main"
var _items: Array[Dictionary] = []
var _item_labels: Array[Label] = []
var _menu_box: VBoxContainer
var _sheet: PanelContainer
var _cursors: Array[Label] = []
var _focus := 0
var _reset_armed := 0.0
var _hint_label: Label


func _ready() -> void:
	_build_world()
	_build_ui()
	_show_screen(start_screen)
	start_screen = "main"
	GunInput.fire_pressed.connect(_on_fire)
	PhoneHost.show_join_hint = false
	tree_exiting.connect(func() -> void: PhoneHost.show_join_hint = true)
	Sfx.play_music("theme", -10.0)
	Sfx.set_projector(true, -18.0)
	if not DisplayServer.get_name() == "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	_t += delta
	# Marquee bulbs chase around the saucer rim.
	for i in _bulb_mats.size():
		var on := int(_t * 8.0 + i) % 3 == 0
		_bulb_mats[i].emission_energy_multiplier = 4.0 if on else 0.4
	_saucer.position.y = 26.0 + sin(_t * 0.7) * 0.6
	_beam.rotation.z = sin(_t * 0.4) * 0.5
	_beam.rotation.x = sin(_t * 0.27) * 0.25
	_next_meteor -= delta
	if _next_meteor <= 0.0:
		_next_meteor = randf_range(1.2, 3.5)
		_spawn_meteor()
	if not starting:
		_cam.position = Vector3(sin(_t * 0.15) * 1.2, 2.6 + sin(_t * 0.3) * 0.15, 14.0)
		_cam.look_at(Vector3(0, 9.0, -40))
		_prompt.modulate.a = 0.7 + 0.3 * sin(_t * 4.0)
	_update_slots()
	_update_menu_hover(delta)


func _update_menu_hover(delta: float) -> void:
	if _reset_armed > 0.0:
		_reset_armed -= delta
		if _reset_armed <= 0.0:
			_refresh_menu()
	for pid in _cursors.size():
		var ph := PhoneHost.get_phone(pid)
		var c := _cursors[pid]
		var on: bool = not ph.is_empty() and ph.connected and ph.calibrated
		c.visible = on
		if on:
			c.position = GunInput.get_aim_screen(pid, get_viewport()) - c.size / 2.0
	var hovered := -1
	for pid in 2:
		var ph := PhoneHost.get_phone(pid)
		if pid == 0 or (not ph.is_empty() and ph.connected):
			var i := _item_under_aim(pid)
			if i >= 0:
				hovered = i
	if hovered >= 0 and hovered != _focus:
		_focus = hovered
		_refresh_menu()


func _update_slots() -> void:
	for pid in _slots.size():
		var ph := PhoneHost.get_phone(pid)
		var l := _slots[pid]
		if ph.is_empty() or not ph.connected:
			l.text = "PLAYER %d   open Saucer Remote or scan the code to join" % (pid + 1) if pid == 0 else "PLAYER 2   join any time for co-op"
			l.modulate.a = 0.6
		elif not ph.calibrated:
			l.text = "PLAYER %d   point at the screen and pull the trigger" % (pid + 1)
			l.modulate.a = 0.9
		else:
			l.text = "PLAYER %d   READY" % (pid + 1)
			l.modulate.a = 1.0


## Number keys 1-9 jump straight to a night - handy for testing on the PC.
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var keys := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]
		var n := keys.find(event.physical_keycode) + 1
		if n > 0:
			_start(Save.night_path(n))


func _on_fire(player_id: int) -> void:
	if starting:
		return
	var i := _item_under_aim(player_id)
	if i < 0:
		i = _focus if _screen != "main" else 0
	_activate(i)


# --- Menu ---------------------------------------------------------------------

func _show_screen(screen: String) -> void:
	_screen = screen
	_items.clear()
	match screen:
		"main":
			if Save.has_progress():
				_items.append({"text": "CONTINUE  -  NIGHT %d: %s" % [Save.current, Save.night_name(Save.current)], "do": func() -> void: _start(Save.night_path(Save.current))})
			_items.append({"text": "NEW GAME", "do": func() -> void:
				Save.new_story()
				RadioScene.pending_key = "opening"
				RadioScene.pending_next = FIRST_REEL
				_start(RadioScene.SCENE)})
			_items.append({"text": "ARCADE  -  ALL NINE NIGHTS%s" % (("   BEST %d" % int(Save.arcade_best.score)) if int(Save.arcade_best.score) > 0 else ""),
				"do": func() -> void:
					Save.start_arcade()
					_start(Save.night_path(1))})
			_items.append({"text": "NIGHT SELECT", "do": func() -> void: _show_screen("nights")})
			_items.append({"text": "SETTINGS", "do": func() -> void: _show_screen("settings")})
			_items.append({"text": "EXTRAS - GAZETTE, KEEPSAKES, HIGH SCORES", "do": func() -> void: _show_screen("extras")})
		"nights":
			for n in range(1, Save.NIGHTS.size() + 1):
				var open: bool = n <= Save.unlocked
				var b: Dictionary = Save.best.get(n, {})
				var tail := ""
				if not b.is_empty():
					tail = "   %s  %d" % ["*".repeat(int(b.stars)) + "-".repeat(4 - int(b.stars)), int(b.score)]
				if open:
					if (Save.extras.ribbons as Array).has(n):
						tail += "  RIBBON"
					if (Save.extras.keepsakes as Array).has(n):
						tail += "  KEEPSAKE"
					if n == 5:
						tail += "  ROUTES %d/2" % (Save.extras.routes.get(5, []) as Array).size()
				var nn := n
				_items.append({"text": ("%d  %s%s" % [n, Save.night_name(n), tail]) if open else "%d  - - -" % n,
					"do": (func() -> void: _start(Save.night_path(nn))) if open else Callable(), "dim": not open})
			_items.append({"text": "BACK", "do": func() -> void: _show_screen("main")})
		"gazette":
			for n in range(1, Save.NIGHTS.size() + 1):
				var open: bool = Save.gazette_unlocked(n)
				var nn := n
				var page := Story.gazette_page(n, (Save.story.get("endings", []) as Array).has("dawn"))
				_items.append({"text": ("%d  %s" % [n, page[1]]) if open else "%d  - earn silver on Night %d -" % [n, n],
					"do": (func() -> void: GazetteScene.open(nn)) if open else Callable(), "dim": not open})
			_items.append({"text": "BACK", "do": func() -> void: _show_screen("extras")})
		"extras":
			_items.append({"text": "THE COTTON HOLLOW GAZETTE", "do": func() -> void: _show_screen("gazette")})
			_items.append({"text": "JUNE'S KEEPSAKES   %d OF 9" % (Save.extras.keepsakes as Array).size(), "do": func() -> void: _show_screen("keepsakes")})
			_items.append({"text": "CHALLENGES   %d OF 9 RIBBONS" % (Save.extras.ribbons as Array).size(), "do": func() -> void: _show_screen("challenges")})
			_items.append({"text": "MODIFIERS", "do": func() -> void: _show_screen("mods")})
			_items.append({"text": "HIGH SCORES", "do": func() -> void: _show_screen("scores")})
			_items.append({"text": "BACK", "do": func() -> void: _show_screen("main")})
		"keepsakes":
			for n in range(1, 10):
				var got: bool = (Save.extras.keepsakes as Array).has(n)
				_items.append({"text": ("%d  %s" % [n, Replay.KEEPSAKES[n][2]]) if got else "%d  - somewhere along Night %d -" % [n, n], "dim": not got})
			_items.append({"text": "BACK", "do": func() -> void: _show_screen("extras")})
		"challenges":
			for n in range(1, 10):
				var c := Replay.challenge(n)
				var got: bool = (Save.extras.ribbons as Array).has(n)
				_items.append({"text": "%d  %s  -  %s%s" % [n, c[0], c[1], "   RIBBON" if got else ""], "dim": not got})
			_items.append({"text": "BACK", "do": func() -> void: _show_screen("extras")})
		"mods":
			for id in Replay.MOD_ORDER:
				var m: Array = Replay.MODS[id]
				var open := Replay.mod_unlocked(id)
				var mid: String = id
				var text := ("%s  %s  -  %s" % [m[0], "ON" if Replay.mod_on(id) else "OFF", m[1]]) if open else "%s  - locked: %s -" % [m[0], m[2].to_lower()]
				_items.append({"text": text, "dim": not open, "do": (func() -> void:
					Replay.toggle_mod(mid)
					_show_screen("mods")) if open else Callable()})
			_items.append({"text": "BACK", "do": func() -> void: _show_screen("extras")})
		"scores":
			for n in [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]:
				var t := Replay.table(n)
				var name := "ARCADE" if n == 0 else "NIGHT %d" % n
				var row := "   ".join(t.slice(0, 3).map(func(e: Dictionary) -> String: return "%s %d" % [e.i, int(e.s)]))
				_items.append({"text": "%s   %s" % [name, row if row != "" else "- no scores yet -"], "dim": t.is_empty()})
			_items.append({"text": "BACK", "do": func() -> void: _show_screen("extras")})
		"settings":
			for key in ["master", "music", "voice", "effects", "ambience"]:
				var k: String = key
				_items.append({"text": "", "key": k, "do": func() -> void: _step_volume(k, 1), "left": func() -> void: _step_volume(k, -1)})
			_items.append({"text": "", "key": "subtitles", "do": func() -> void: Save.set_setting("subtitles", not Save.settings.subtitles)})
			_items.append({"text": "", "key": "shake", "do": func() -> void: Save.set_setting("shake", not Save.settings.shake)})
			_items.append({"text": "", "key": "aim", "do": func() -> void: _step_aim(1), "left": func() -> void: _step_aim(-1)})
			_items.append({"text": "", "key": "difficulty", "do": func() -> void: Save.set_setting("difficulty", (Save.difficulty() + 1) % 3), "left": func() -> void: Save.set_setting("difficulty", (Save.difficulty() + 2) % 3)})
			_items.append({"text": "", "key": "reset", "do": func() -> void: _reset_progress()})
			_items.append({"text": "BACK", "do": func() -> void: _show_screen("main")})
	_focus = 0
	_rebuild_menu()


func _rebuild_menu() -> void:
	for l in _item_labels:
		l.queue_free()
	_item_labels.clear()
	var size := 34 if _screen == "main" else (21 if _items.size() > 9 else 26)
	for it in _items:
		var l := Paper.label("", size, "head" if _screen == "main" else "bold")
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_menu_box.add_child(l)
		_item_labels.append(l)
	_refresh_menu()
	_hint_label.text = {"main": "Point and pull the trigger  ·  or click  ·  arrow keys + Enter",
		"nights": "Nights you've reached are open  ·  best score shown",
		"gazette": "A silver or gold medal on a night prints its front page",
		"extras": "Things to come back for",
		"keepsakes": "One of June's things is hidden beside the road each night - shoot it to pick it up",
		"challenges": "Beat a night's challenge for its ribbon",
		"mods": "Switch modifiers on for your next nights  ·  high scores remember which were on",
		"scores": "Top three on each night  ·  beat one to put your initials up",
		"settings": "Pull the trigger on a setting to change it  ·  Left/Right arrows step back and forth"}[_screen]


func _refresh_menu() -> void:
	for i in _items.size():
		var it: Dictionary = _items[i]
		var txt: String = it.text
		if it.has("key"):
			txt = _setting_text(it.key)
		var l := _item_labels[i]
		l.text = txt
		var dim: bool = it.get("dim", false)
		var on := i == _focus
		l.add_theme_color_override("font_color", Paper.PAPER if on else (Paper.FADED if dim else Paper.INK))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Paper.INK if on else Color(0, 0, 0, 0)
		sb.set_content_margin_all(2)
		l.add_theme_stylebox_override("normal", sb)


func _setting_text(key: String) -> String:
	var st: Dictionary = Save.settings
	match key:
		"master", "music", "voice", "effects", "ambience":
			var n := roundi(float(st[key]) * 10.0)
			var name: String = {"master": "MASTER VOLUME", "music": "MUSIC", "voice": "VOICES", "effects": "EFFECTS", "ambience": "NIGHT SOUNDS"}[key]
			return "%s   %s%s" % [name, "|".repeat(n), ".".repeat(10 - n)]
		"subtitles":
			return "SUBTITLES   %s" % ("ON" if st.subtitles else "OFF")
		"shake":
			return "SCREEN SHAKE   %s" % ("ON" if st.shake else "OFF")
		"aim":
			return "AIM SENSITIVITY   %.2fx" % float(st.aim)
		"difficulty":
			return "DIFFICULTY   %s" % Save.DIFFICULTIES[Save.difficulty()]
		"reset":
			return "SURE? PULL AGAIN TO ERASE YOUR PROGRESS" if _reset_armed > 0.0 else "RESET PROGRESS"
	return key


func _step_volume(key: String, dir: int) -> void:
	var v := roundi(float(Save.settings[key]) * 10.0) + dir
	if v > 10:
		v = 0
	elif v < 0:
		v = 10
	Save.set_setting(key, v / 10.0)
	Sfx.play("ping", -6.0)


const AIM_STEPS := [0.6, 0.8, 1.0, 1.25, 1.5, 2.0]
func _step_aim(dir: int) -> void:
	var cur := float(Save.settings.aim)
	var i := 0
	for k in AIM_STEPS.size():
		if absf(AIM_STEPS[k] - cur) < absf(AIM_STEPS[i] - cur):
			i = k
	Save.set_setting("aim", AIM_STEPS[(i + dir + AIM_STEPS.size()) % AIM_STEPS.size()])


func _reset_progress() -> void:
	if _reset_armed > 0.0:
		_reset_armed = 0.0
		Save.reset_progress()
		Sfx.play("boom", -8.0)
	else:
		_reset_armed = 3.0


func _activate(i: int) -> void:
	if i < 0 or i >= _items.size():
		return
	_focus = i
	var c: Callable = _items[i].get("do", Callable())
	if c.is_valid():
		Sfx.play("reload", -6.0)
		c.call()
	_refresh_menu()


func _item_under_aim(player_id: int) -> int:
	var p := GunInput.get_aim_screen(player_id, get_viewport())
	for i in _item_labels.size():
		var l := _item_labels[i]
		if l.is_inside_tree() and l.get_global_rect().grow_individual(200, 4, 200, 4).has_point(p):
			return i
	return -1


func _unhandled_input(event: InputEvent) -> void:
	if starting:
		return
	if event.is_action_pressed("ui_down"):
		_focus = (_focus + 1) % maxi(1, _items.size())
		_refresh_menu()
	elif event.is_action_pressed("ui_up"):
		_focus = (_focus - 1 + _items.size()) % maxi(1, _items.size())
		_refresh_menu()
	elif event.is_action_pressed("ui_accept"):
		_activate(_focus)
	elif event.is_action_pressed("ui_right") and _items.size() > 0:
		_activate(_focus)
	elif event.is_action_pressed("ui_left") and _items.size() > 0:
		var c: Callable = _items[_focus].get("left", Callable())
		if c.is_valid():
			c.call()
			_refresh_menu()
	elif event.is_action_pressed("ui_cancel") and _screen != "main":
		_show_screen("main")


func _start(reel_path: String) -> void:
	if starting:
		return
	starting = true
	Sfx.play("reload", -2.0)
	ReelDirector.skip_wait_once = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_cam, "position", Vector3(0, 2.2, -16.0), 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_fade, "color:a", 1.0, 0.5).set_delay(1.0)
	tw.tween_property(_prompt, "modulate:a", 0.0, 0.2)
	await tw.finished
	get_tree().change_scene_to_file(reel_path)


# --- World ------------------------------------------------------------------

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.38, 0.5)
	env.ambient_light_energy = 0.7
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.glow_bloom = 0.12
	env.fog_enabled = true
	env.fog_light_color = Color(0.06, 0.07, 0.1)
	env.fog_density = 0.01
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var film := CanvasLayer.new()
	film.set_script(preload("res://ui/film_layer.gd"))
	add_child(film)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.7, 0.75, 1.0)
	moon.light_energy = 0.4
	moon.rotation_degrees = Vector3(-30, 150, 0)
	moon.shadow_enabled = true
	add_child(moon)

	_cam = Camera3D.new()
	_cam.fov = 60.0
	_cam.far = 400.0
	add_child(_cam)
	_cam.current = true

	# Ground, cotton rows running off toward the farm, and stars.
	_mesh(_plane(Vector2(300, 300)), _mat(Color(0.22, 0.2, 0.18)), Vector3.ZERO)
	var rows := MultiMeshInstance3D.new()
	var rmm := MultiMesh.new()
	rmm.transform_format = MultiMesh.TRANSFORM_3D
	var bush := SphereMesh.new()
	bush.radius = 0.45
	bush.height = 0.7
	bush.material = _mat(Color(0.75, 0.74, 0.7))
	rmm.mesh = bush
	rmm.instance_count = 700
	var rng := RandomNumberGenerator.new()
	rng.seed = 1956
	for i in rmm.instance_count:
		var row := i % 14
		var x := -19.5 + row * 3.0
		var z := 8.0 - (i / 14) * 1.3
		if absf(x) < 2.5:
			z = -999.0  # the dirt road down the middle
		rmm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.7, 1.1)), Vector3(x + rng.randf_range(-0.3, 0.3), 0.3, z)))
	rows.multimesh = rmm
	add_child(rows)
	var stars := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var dot := SphereMesh.new()
	dot.radius = 0.12
	dot.height = 0.24
	dot.material = _glow(Color(1, 1, 0.95), 3.0)
	mm.mesh = dot
	mm.instance_count = 260
	for i in mm.instance_count:
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.15, 1), rng.randf_range(-1, 0.2)).normalized()
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.5, 1.6)), dir * 150.0))
	stars.multimesh = mm
	add_child(stars)

	# The farmhouse, the barn and the town water tower on the horizon.
	var white := _mat(Color(0.82, 0.8, 0.76))
	var dark := _mat(Color(0.18, 0.18, 0.2))
	_mesh(_box(Vector3(9, 5, 7)), white, Vector3(-11, 2.5, -40))
	var roof := _mesh(_box(Vector3(10, 0.4, 5.2)), dark, Vector3(-11, 6.0, -41.8))
	roof.rotation_degrees.x = 35
	var roof2 := _mesh(_box(Vector3(10, 0.4, 5.2)), dark, Vector3(-11, 6.0, -38.2))
	roof2.rotation_degrees.x = -35
	for x in [-13.0, -9.0]:
		_mesh(_box(Vector3(1.2, 1.4, 0.1)), _glow(Color(1, 0.93, 0.75), 1.6), Vector3(x, 2.4, -36.45))
	_mesh(_box(Vector3(10, 8, 12)), _mat(Color(0.45, 0.42, 0.4)), Vector3(14, 4, -46))
	_mesh(_box(Vector3(0.6, 22, 0.6)), dark, Vector3(2, 11, -90))
	var tank := CylinderMesh.new()
	tank.top_radius = 5.0
	tank.bottom_radius = 5.0
	tank.height = 6.0
	_mesh(tank, white, Vector3(2, 24, -90))
	_label3d("COTTON HOLLOW", 90, Color(0.15, 0.15, 0.15), Vector3(2, 24, -84.9))
	var porch := OmniLight3D.new()
	porch.light_color = Color(1.0, 0.85, 0.6)
	porch.light_energy = 2.0
	porch.omni_range = 14.0
	porch.position = Vector3(-11, 3, -33)
	add_child(porch)

	# Something hangs over the fields, sweeping a searchlight.
	_saucer = Node3D.new()
	_saucer.position = Vector3(6, 26, -60)
	add_child(_saucer)
	var disc := SphereMesh.new()
	disc.radius = 8.0
	disc.height = 2.4
	_mesh(disc, _mat(Color(0.7, 0.72, 0.76)), Vector3.ZERO, _saucer)
	var dome := SphereMesh.new()
	dome.radius = 2.8
	dome.height = 3.2
	_mesh(dome, _glow(Color(0.85, 0.9, 1.0), 0.8), Vector3(0, 1.2, 0), _saucer)
	for i in 24:
		var ang := TAU * i / 24.0
		var bm := _glow(Color(1.0, 1.0, 0.95), 1.0)
		var bulb := SphereMesh.new()
		bulb.radius = 0.25
		bulb.height = 0.5
		_mesh(bulb, bm, Vector3(cos(ang) * 7.8, -0.2, sin(ang) * 7.8), _saucer)
		_bulb_mats.append(bm)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(0.9, 0.95, 1.0, 0.12)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cone := CylinderMesh.new()
	cone.top_radius = 0.8
	cone.bottom_radius = 7.0
	cone.height = 26.0
	_beam = Node3D.new()
	_saucer.add_child(_beam)
	_mesh(cone, beam_mat, Vector3(0, -13.0, 0), _beam)
	var spot := SpotLight3D.new()
	spot.rotation_degrees.x = -90
	spot.spot_range = 40.0
	spot.spot_angle = 16.0
	spot.light_energy = 8.0
	_beam.add_child(spot)

	_meteors = Node3D.new()
	add_child(_meteors)


## A meteor streaks across the sky now and then.
func _spawn_meteor() -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.25, 0.25, 9.0)
	m.mesh = b
	m.material_override = _glow(Color(1, 1, 0.9), 5.0)
	_meteors.add_child(m)
	var from := Vector3(randf_range(-60, 20), randf_range(40, 60), randf_range(-120, -80))
	var to := from + Vector3(randf_range(30, 60), -randf_range(25, 40), randf_range(10, 30))
	m.position = from
	m.look_at_from_position(from, to, Vector3.UP)
	var tw := m.create_tween()
	tw.tween_property(m, "position", to, randf_range(0.8, 1.4))
	tw.tween_callback(m.queue_free)


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(root)

	var band := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0))
	grad.set_color(1, Color(0, 0, 0, 0.75))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	band.texture = gt
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.anchor_right = 1.0
	band.anchor_top = 0.62
	band.anchor_bottom = 1.0
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(band)

	_prompt = _ui_label(54)
	var title := _ui_label(150)
	title.add_theme_font_override("font", Paper.font("head"))
	title.text = "NOT ONE OF US"
	title.anchor_left = 0.0
	title.anchor_right = 1.0
	title.anchor_top = 0.06
	title.anchor_bottom = 0.26
	title.add_theme_constant_override("outline_size", 18)
	root.add_child(title)
	var sub := _ui_label(40)
	sub.add_theme_font_override("font", Paper.font("italic"))
	sub.text = "Cotton Hollow, Georgia  ·  1956"
	sub.modulate.a = 0.85
	sub.anchor_left = 0.0
	sub.anchor_right = 1.0
	sub.anchor_top = 0.25
	sub.anchor_bottom = 0.31
	root.add_child(sub)
	_prompt.text = ""
	_prompt.visible = false
	root.add_child(_prompt)
	# The menu is the front page of the Gazette (ui/paper.gd).
	_sheet = PanelContainer.new()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_theme_stylebox_override("panel", Paper.panel(22.0))
	_sheet.anchor_left = 0.5
	_sheet.anchor_right = 0.5
	_sheet.anchor_top = 0.615
	_sheet.anchor_bottom = 0.615
	_sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	_sheet.custom_minimum_size = Vector2(980, 0)
	root.add_child(_sheet)
	var sheet_col := VBoxContainer.new()
	sheet_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet_col.add_theme_constant_override("separation", 4)
	_sheet.add_child(sheet_col)
	sheet_col.add_child(Paper.label("The Cotton Hollow Gazette", 34, "mast"))
	sheet_col.add_child(Paper.rule(true))
	_menu_box = VBoxContainer.new()
	_menu_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_box.add_theme_constant_override("separation", 2)
	_menu_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet_col.add_child(_menu_box)
	sheet_col.add_child(Paper.rule())
	_hint_label = Paper.label("", 16, "italic", Paper.FADED)
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sheet_col.add_child(_hint_label)

	for pid in 2:
		var l := _ui_label(30)
		l.add_theme_color_override("font_color", PhoneHost.PLAYER_COLORS[pid])
		l.anchor_left = 0.05
		l.anchor_right = 0.95
		l.anchor_top = 0.83 + pid * 0.045
		l.anchor_bottom = 0.875 + pid * 0.045
		root.add_child(l)
		_slots.append(l)

	var hint := _ui_label(22)
	hint.text = "No phone? Click to play with the mouse, or use a gamepad.   ·   This PC: %s" % PhoneHost.pc_address()
	hint.modulate.a = 0.5
	hint.anchor_left = 0.05
	hint.anchor_right = 0.95
	hint.anchor_top = 0.93
	hint.anchor_bottom = 0.97
	root.add_child(hint)

	for pid in 2:
		var c := _ui_label(64)
		c.text = "+"
		c.add_theme_color_override("font_color", PhoneHost.PLAYER_COLORS[pid])
		c.size = Vector2(64, 64)
		c.visible = false
		root.add_child(c)
		_cursors.append(c)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_fade)


# --- Helpers ----------------------------------------------------------------

func _ui_label(size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	return l


func _label3d(text: String, size: int, color: Color, pos: Vector3, parent: Node = self) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 12
	l.outline_modulate = Color(0, 0, 0, 0.6)
	l.position = pos
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _mesh(mesh: Mesh, mat: Material, pos: Vector3, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _plane(size: Vector2) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = size
	return p


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m


func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m
