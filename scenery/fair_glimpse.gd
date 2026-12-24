class_name FairGlimpse
extends Node3D
## The County Fair glowing on the far horizon: a Ferris wheel and a string
## of lights. play() is the end of Night 2: the camera turns to it, and the
## whole town walks off toward it, calm as a church social.

var _wheel: Node3D
var _bulbs: StandardMaterial3D
var _t := 0.0
var played := false
## "fair": the Ferris wheel and midway lights. "mill": the old cotton mill
## with its smokestack going (the end of Main Street).
@export var mode := "fair"
var _smoke_t := 0.0


func _ready() -> void:
	if mode == "mill":
		_build_mill()
		return
	_bulbs = SetKit.mat(Color(1, 0.97, 0.85), 5.0)
	_bulbs.disable_fog = true  # it has to read through the night haze
	var steel := SetKit.mat(Color(0.3, 0.3, 0.32))
	steel.disable_fog = true
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, 30, 0)
	add_child(_wheel)
	var dot := SphereMesh.new()
	dot.radius = 0.5
	dot.height = 1.0
	dot.radius = 0.9
	dot.height = 1.8
	for i in 32:
		var a := TAU * i / 32.0
		SetKit.mesh(_wheel, dot, Vector3(cos(a) * 26.0, sin(a) * 26.0, 0), _bulbs)
	for i in 8:
		SetKit.box(_wheel, Vector3(52, 0.4, 0.4), Vector3.ZERO, steel, Vector3(0, 0, i * 22.5))
	for s in [-1.0, 1.0]:
		SetKit.box(self, Vector3(0.8, 32, 0.8), Vector3(s * 8, 15, 0), steel, Vector3(0, 0, s * 14))
	# Midway lights strung either side.
	for i in 40:
		SetKit.mesh(self, dot, Vector3(-80 + i * 4.0, 5.0 + sin(i * 0.9) * 1.2, 6), _bulbs)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 10, 10)
	glow.light_energy = 6.0
	glow.omni_range = 70.0
	add_child(glow)


func _process(delta: float) -> void:
	_t += delta
	if mode == "mill":
		_smoke_t -= delta
		if _smoke_t <= 0.0:
			_smoke_t = 0.6
			Fx.puff(self, to_global(Vector3(14, 46, 0)), Color(0.55, 0.55, 0.55, 0.5), 5.0, 3.5)
		return
	_wheel.rotation.z += delta * 0.15
	_bulbs.emission_energy_multiplier = 4.0 + sin(_t * 5.0)


## The ending: look at the fair, the town walks toward it, cut to static.
func play() -> void:
	var d := get_parent() as ReelDirector
	if played or d == null or d._finished:
		return
	played = true
	Sfx.movie("calliope", -4.0)
	d.runner.stop()
	d.runner.look_at_node(self)
	await get_tree().create_timer(1.0, false).timeout
	d.say("DR. CROSS", "They're all walking north... every one of them... toward the old mill." if mode == "mill" else "They're all walking north... every one of them... toward those lights.", 3.0, true, true)
	_stream_walkers(d)
	await get_tree().create_timer(3.4, false).timeout
	if mode == "mill":
		d.say("GUS", "The Hollow Mill? That place has been shut down since '49... so why's the smokestack runnin'?", 3.6, false, true)
	else:
		d.say("GUS", "The County Fair?! Saturday night - the whole county's out there! They're goin' to SEED 'em!", 3.2, false, true)
	await get_tree().create_timer(3.4, false).timeout
	if d._finished:
		return
	await d.film.film_burn(1.8)
	d.finish()


func _build_mill() -> void:
	var brick := SetKit.mat(Color(0.32, 0.28, 0.26))
	brick.disable_fog = true
	var lit := SetKit.mat(Color(0.92, 1.0, 0.85), 4.0)
	lit.disable_fog = true
	SetKit.box(self, Vector3(60, 16, 22), Vector3(0, 8, 0), brick)
	SetKit.cyl(self, 2.0, 2.8, 44.0, Vector3(14, 22, 0), brick, Vector3.ZERO, 16)
	for row in 2:
		for i in 12:
			SetKit.box(self, Vector3(2.4, 2.8, 0.2), Vector3(-26.0 + i * 4.7, 4.5 + row * 6.0, 11.1), lit)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 10, 18)
	glow.light_energy = 4.0
	glow.omni_range = 60.0
	add_child(glow)


## Townsfolk - or what's wearing them - strolling off in a line, arms still.
func _stream_walkers(d: ReelDirector) -> void:
	var cam := d.camera.global_position
	var to := (global_position - cam)
	to.y = 0.0
	to = to.normalized()
	var right := Vector3(-to.z, 0, to.x)
	var dark := SetKit.mat(Color(0.14, 0.14, 0.15))
	var eyes := SetKit.mat(Color(1, 1, 0.9), 4.0)
	for i in 16:
		var w := Node3D.new()
		SetKit.box(w, Vector3(0.45, 0.8, 0.3), Vector3(0, 1.2, 0), dark)
		SetKit.box(w, Vector3(0.36, 0.85, 0.22), Vector3(0, 0.42, 0), dark)
		var head := SphereMesh.new()
		head.radius = 0.17
		head.height = 0.34
		SetKit.mesh(w, head, Vector3(0, 1.75, 0), dark)
		if i % 3 == 0:
			SetKit.box(w, Vector3(0.24, 0.04, 0.04), Vector3(0, 1.78, -0.16), eyes)
		d.add_child(w)
		var start := cam + to * (10.0 + randf() * 12.0) + right * randf_range(-11.0, 11.0)
		start.y = 0.0
		w.global_position = start
		w.look_at(start + to, Vector3.UP)
		var tw := w.create_tween()
		tw.tween_interval(i * 0.15)
		tw.tween_property(w, "global_position", start + to * 30.0, 7.0)
		tw.tween_callback(w.queue_free)
