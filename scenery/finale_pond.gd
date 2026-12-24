class_name FinalePond
extends Node3D
## The end of the last night. chute() pops a Civil Defense parachute over
## the truck as it drops out of the saucer. splash() lands it in the pond
## at the edge of Cotton Hollow as the sun comes up - and then, on the bank,
## one last seed pod opens its eyes.

@export var radius := 20.0

var played := false
var _water: StandardMaterial3D
var _pod_halves: Array[Node3D] = []
var _pod_core: StandardMaterial3D


func _ready() -> void:
	_water = SetKit.mat(Color(0.12, 0.13, 0.16))
	SetKit.cyl(self, radius, radius, 0.1, Vector3(0, 0.05, 0), _water, Vector3.ZERO, 32)
	var reeds := SetKit.mat(Color(0.25, 0.27, 0.22))
	for i in 30:
		var a := TAU * i / 30.0 + randf() * 0.1
		SetKit.box(self, Vector3(0.1, randf_range(1.0, 1.8), 0.1), Vector3(cos(a) * (radius + 0.6), 0.7, sin(a) * (radius + 0.6)), reeds, Vector3(randf_range(-10, 10), 0, randf_range(-10, 10)))
	# The last pod, half-buried on the bank ahead (local -Z side).
	var husk := SetKit.mat(Color(0.6, 0.58, 0.5))
	_pod_core = SetKit.mat(Color(0.95, 1.0, 0.85), 0.0)
	var pod := Node3D.new()
	pod.position = Vector3(1.5, 0.4, -radius - 2.5)
	add_child(pod)
	var core := SphereMesh.new()
	core.radius = 0.35
	core.height = 0.7
	SetKit.mesh(pod, core, Vector3(0, 0.2, 0), _pod_core)
	for s in [-1.0, 1.0]:
		var h := Node3D.new()
		pod.add_child(h)
		var half := SphereMesh.new()
		half.radius = 0.55
		half.height = 1.0
		SetKit.mesh(h, half, Vector3(s * 0.22, 0.2, 0), husk).scale = Vector3(0.55, 1.0, 1.0)
		_pod_halves.append(h)
	var mark := Marker3D.new()
	mark.name = "LastPod"
	pod.add_child(mark)


func chute() -> void:
	var d := get_parent() as ReelDirector
	if d == null:
		return
	var canopy := Node3D.new()
	canopy.position = Vector3(0, 9.0, 1.0)
	d.runner.add_child(canopy)
	var cloth := SetKit.mat(Color(0.9, 0.9, 0.86))
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dome := SphereMesh.new()
	dome.radius = 6.0
	dome.height = 6.0
	dome.is_hemisphere = true
	SetKit.mesh(canopy, dome, Vector3.ZERO, cloth)
	var line := SetKit.mat(Color(0.2, 0.2, 0.2))
	for i in 8:
		var a := TAU * i / 8.0
		var l := SetKit.box(canopy, Vector3(0.04, 9.5, 0.04), Vector3(cos(a) * 3.0, -4.6, sin(a) * 3.0), line)
		l.rotation = Vector3(sin(a) * 0.32, 0, -cos(a) * 0.32)
	canopy.scale = Vector3.ONE * 0.05
	canopy.create_tween().tween_property(canopy, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK)
	Sfx.play("whoosh", 0.0)


func splash() -> void:
	var d := get_parent() as ReelDirector
	if played or d == null or d._finished:
		return
	played = true
	d.runner.stop()
	Sfx.play("splat", 2.0)
	Sfx.play("boom", -8.0)
	Fx.shake(self, 0.4, 0.6)
	var cam := d.camera.global_position
	Fx.burst(d, Vector3(cam.x, 0.3, cam.z) + Vector3(0, 0, -3), Color(0.8, 0.85, 0.9), 60, 10.0, 0.18, 1.2, 70.0, Vector3.UP, -12.0)
	d.runner.clear_look()
	_dawn(d)
	await get_tree().create_timer(1.6, false).timeout
	d.say("GUS", "WHOOO-EEE! Everybody in one piece?", 2.4, false, true)
	await get_tree().create_timer(2.8, false).timeout
	d.say("DR. CROSS", "It's over, Gus. Without the ship, the pods are just... plants. Dead plants.", 3.8, false, true)
	await get_tree().create_timer(4.2, false).timeout
	d.say("GUS", "Sun's comin' up over Cotton Hollow. Reckon I'll sleep for a week.", 3.2, false, true)
	await get_tree().create_timer(3.8, false).timeout
	# The last pod on the bank cracks open. Its eyes glow.
	var look := get_node_or_null("LastPod") as Node3D
	if look == null:
		for n in find_children("LastPod", "", true, false):
			look = n as Node3D
	if look:
		d.runner.look_at_node(look)
	await get_tree().create_timer(1.6, false).timeout
	Sfx.movie("creak", -2.0)
	for i in _pod_halves.size():
		var s := -1.0 if i == 0 else 1.0
		_pod_halves[i].create_tween().tween_property(_pod_halves[i], "rotation:z", -s * 1.1, 0.8)
	create_tween().tween_property(_pod_core, "emission_energy_multiplier", 6.0, 0.8)
	await get_tree().create_timer(1.4, false).timeout
	Sfx.movie("scream", -6.0)
	await get_tree().create_timer(1.0, false).timeout
	if d._finished:
		return
	await d.film.film_burn(1.8)
	d.finish()


## Brighten the sky toward dawn.
func _dawn(d: Node) -> void:
	var env_node := d.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if env_node == null or env_node.environment == null:
		return
	var env := env_node.environment
	var tw := create_tween().set_parallel(true)
	tw.tween_property(env, "ambient_light_energy", 1.6, 6.0)
	var sky := env.sky.sky_material as ProceduralSkyMaterial if env.sky else null
	if sky:
		tw.tween_property(sky, "sky_top_color", Color(0.35, 0.42, 0.6), 6.0)
		tw.tween_property(sky, "sky_horizon_color", Color(0.95, 0.75, 0.55), 6.0)
