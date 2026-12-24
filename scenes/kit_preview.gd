extends Node3D
## Style test: one Main Street block of Cotton Hollow built from the kit,
## under the game's moonlight and film look, with a real townsperson and a
## pod walking side by side. Open scenes/kit_preview.tscn and press F6.
## Mouse wheel / arrow keys orbit; this is a look-dev scene, not a level.

var _cam: Camera3D
var _yaw := 0.0
var _dist := 26.0


func _ready() -> void:
	_build_world()
	_build_block()
	_build_people()
	add_child(preload("res://ui/film_layer.gd").new())


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.5, 0.7)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.fog_enabled = true
	env.fog_light_color = Color(0.08, 0.09, 0.14)
	env.fog_density = 0.01
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.transform = Transform3D(Basis(Vector3(0.8192, 0, -0.5736), Vector3(-0.3687, 0.766, -0.5265), Vector3(0.4394, 0.6428, 0.6275)), Vector3(0, 30, 0))
	moon.light_color = Color(0.7, 0.75, 1)
	moon.light_energy = 0.6
	moon.shadow_enabled = true
	add_child(moon)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.2, 0.2, 0.21)
	pm.material = gm
	ground.mesh = pm
	add_child(ground)
	var walk := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(60, 0.15, 3.0)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.55, 0.55, 0.53)
	wm.material = sm
	walk.mesh = wm
	walk.position = Vector3(0, 0.075, 1.5)
	add_child(walk)
	_cam = Camera3D.new()
	_cam.fov = 60
	add_child(_cam)
	_place_cam()


func _build_block() -> void:
	var specs := [
		{"style": "store", "modules": 2, "floors": 2, "sign": "CASEY'S HARDWARE", "x": -14.0},
		{"style": "store", "modules": 1, "floors": 2, "sign": "DINER", "x": -6.0, "colors": {"Brick": Color(0.7, 0.66, 0.6)}},
		{"style": "store", "modules": 2, "floors": 1, "sign": "PICTURE SHOW", "x": 2.0},
		{"style": "house", "modules": 2, "floors": 1, "porch": true, "x": 14.0, "z": -4.0},
	]
	for s in specs:
		var b := KitBuilding.new()
		b.style = s.style
		b.modules = s.modules
		b.floors = s.floors
		b.porch = s.get("porch", false)
		b.sign_text = s.get("sign", "")
		b.colors = s.get("colors", {})
		b.position = Vector3(s.x, 0.15 if s.style != "house" else 0.0, s.get("z", 0.0))
		add_child(b)
	for x in [-18.0, -6.0, 6.0]:
		Kit.place("street_lamp", self, Vector3(x, 0.15, 2.7), 180.0)
		var l := OmniLight3D.new()
		l.position = Vector3(x, 4.2, 1.7)
		l.light_color = Color(1, 0.95, 0.8)
		l.light_energy = 2.5
		l.omni_range = 9.0
		l.shadow_enabled = true
		add_child(l)
	Kit.place("telephone_pole", self, Vector3(10.0, 0, 3.2))
	Kit.place("hydrant", self, Vector3(-9.0, 0.15, 2.6))
	Kit.place("bench", self, Vector3(-1.0, 0.15, 1.2))
	Kit.place("trash_can", self, Vector3(1.2, 0.15, 2.5))
	Kit.place("mailbox", self, Vector3(18.5, 0, 1.5), 180.0)
	for i in 5:
		Kit.place("fence_picket", self, Vector3(9.0 + i * 2.0, 0, 0.5))
	Kit.place("crate", self, Vector3(-17.0, 0.15, 0.9), 12.0)
	Kit.place("barrel", self, Vector3(-16.0, 0.15, 1.6))
	Kit.place("cotton_bale", self, Vector3(-11.5, 0.15, 1.0), 4.0)
	Kit.place("sign_board", self, Vector3(22.0, 0, 3.0), -20.0)


func _build_people() -> void:
	var cam_target := Node3D.new()
	add_child(cam_target)
	cam_target.global_position = Vector3(0, 1.8, 30.0)
	for imp in [false, true]:
		var t := Townsfolk.new()
		t.impostor = imp
		t.look_seed = 1 if imp else 2
		t.target = cam_target
		t.turn_time = 1e9
		t.turn_distance = 0.0
		t.position = Vector3(-1.5 if imp else 1.5, 0.15, 4.0)
		add_child(t)
		t.set_process(false)  # after add_child, or _ready turns it back on
	# Let them pose without walking off: tick the pose by hand.
	set_process(true)


func _process(delta: float) -> void:
	for t in get_tree().get_nodes_in_group("townsfolk"):
		var tf := t as Townsfolk
		tf._t += delta
		tf._pose(0.0, 2.0)
	if Input.is_action_pressed("ui_left"):
		_yaw -= delta
		_place_cam()
	if Input.is_action_pressed("ui_right"):
		_yaw += delta
		_place_cam()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_dist = maxf(6.0, _dist - 2.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_dist = minf(60.0, _dist + 2.0)
		_place_cam()


func _place_cam() -> void:
	if _cam == null:
		return
	_cam.position = Vector3(sin(_yaw) * _dist, 3.0, cos(_yaw) * _dist)
	_cam.look_at(Vector3(0, 3.0, 0))
