class_name MeteorCrater
extends Node3D
## The big one: a wide crater in the north pasture with a glowing seed-rock
## the size of a truck. finale() ends Night 1: the rock splits and its seeds
## shoot up into the sky and scatter on the wind over the whole county.

@export var radius := 14.0
@export var rock_size := 4.0

var played := false
var _rock_mat: StandardMaterial3D
var _halves: Array[Node3D] = []
var _t := 0.0


func _ready() -> void:
	var scorch := SetKit.mat(Color(0.07, 0.07, 0.07))
	var dirt := SetKit.mat(Color(0.3, 0.26, 0.22))
	SetKit.cyl(self, radius, radius * 1.25, 0.08, Vector3(0, 0.04, 0), scorch, Vector3.ZERO, 32)
	for i in 22:
		var a := TAU * i / 22.0
		var b := SetKit.box(self, Vector3(4.5, 1.4 + (i % 3) * 0.4, 2.0), Vector3(cos(a) * radius, 0.5, sin(a) * radius), dirt, Vector3(0, 0, (i % 2) * 8.0))
		b.rotation.y = -a
	_rock_mat = SetKit.mat(Color(0.95, 1.0, 0.85), 3.0)
	var shell := SetKit.mat(Color(0.18, 0.18, 0.18))
	var ball := SphereMesh.new()
	ball.radius = rock_size * 0.5
	ball.height = rock_size * 0.8
	SetKit.mesh(self, ball, Vector3(0, rock_size * 0.3, 0), _rock_mat).scale = Vector3.ONE * 0.92
	for s in [-1.0, 1.0]:
		var h := Node3D.new()
		h.position = Vector3(s * 0.05, rock_size * 0.3, 0)
		add_child(h)
		var half := SphereMesh.new()
		half.radius = rock_size * 0.5
		half.height = rock_size * 0.8
		var m := SetKit.mesh(h, half, Vector3(s * rock_size * 0.12, 0, 0), shell)
		m.scale = Vector3(0.55, 1.0, 1.0)
		_halves.append(h)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, rock_size, 0)
	glow.light_energy = 4.0
	glow.omni_range = 40.0
	glow.light_color = Color(0.9, 1.0, 0.85)
	add_child(glow)


func _process(delta: float) -> void:
	_t += delta
	_rock_mat.emission_energy_multiplier = 2.4 + sin(_t * 2.2) * 1.0


func finale() -> void:
	var d := get_parent() as ReelDirector
	if played or d == null or d._finished:
		return
	played = true
	d.runner.stop()
	var look := Marker3D.new()
	look.position = Vector3(0, rock_size + 3.0, 0)
	add_child(look)
	d.runner.look_at_node(look)
	await get_tree().create_timer(0.8, false).timeout
	Sfx.movie("creak", 0.0)
	Fx.shake(self, 0.25, 1.2)
	d.say("GUS", "It's openin' up...", 1.6, false, true)
	await get_tree().create_timer(1.4, false).timeout
	for i in _halves.size():
		var s := -1.0 if i == 0 else 1.0
		var tw := _halves[i].create_tween()
		tw.tween_property(_halves[i], "rotation_degrees:z", -s * 70.0, 0.5).set_trans(Tween.TRANS_BACK)
	Sfx.play("boom", -2.0)
	Fx.burst(get_parent(), to_global(Vector3(0, rock_size, 0)), Fx.GOO, 40, 12.0, 0.2, 1.0, 60.0, Vector3.UP, -6.0)
	_launch_seeds()
	await get_tree().create_timer(1.0, false).timeout
	look.create_tween().tween_property(look, "position:y", 60.0, 3.0)
	d.say("GUS", "They're flyin' off... every which way...", 2.6, false, true)
	await get_tree().create_timer(3.0, false).timeout
	d.say("DR. CROSS", "Carried on the wind. By tomorrow night they'll be in every field in the county.", 4.0, true, true)
	await get_tree().create_timer(4.4, false).timeout
	d.say("GUS", "Then we'd best get some sleep, friend. Tomorrow's gonna be a long night.", 3.2, false, true)
	await get_tree().create_timer(3.4, false).timeout
	if d._finished:
		return
	await d.film.film_burn(1.8)
	d.finish()


## Hundreds of glowing seeds rising out of the rock and drifting off.
func _launch_seeds() -> void:
	var m := SetKit.mat(Color(0.95, 1.0, 0.85), 5.0)
	m.disable_fog = true
	var dot := SphereMesh.new()
	dot.radius = 0.18
	dot.height = 0.36
	Sfx.movie("rush", -4.0)
	for i in 70:
		var sd := MeshInstance3D.new()
		sd.mesh = dot
		sd.material_override = m
		add_child(sd)
		sd.position = Vector3(randf_range(-0.6, 0.6), rock_size * 0.6, randf_range(-0.6, 0.6))
		var a := randf() * TAU
		var far := Vector3(cos(a), 0, sin(a)) * randf_range(80, 200) + Vector3.UP * randf_range(40, 90)
		var mid := far * 0.25 + Vector3.UP * randf_range(14, 26)
		var tw := sd.create_tween()
		tw.tween_interval(i * 0.03)
		tw.tween_property(sd, "position", mid, 1.2).set_ease(Tween.EASE_OUT)
		tw.tween_property(sd, "position", far, 5.0).set_ease(Tween.EASE_IN)
		tw.tween_callback(sd.queue_free)
