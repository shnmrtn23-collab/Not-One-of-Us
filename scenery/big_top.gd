class_name BigTop
extends Node3D
## The circus big top. finale() starts the end of Night 3: the roof bursts
## off and the ship's robot guard rises out of the ring. ending() plays once
## it's down: the saucer comes for it, then leaves for home.

@export var radius := 16.0

var played := false
var _roof: Node3D
var _front: Array[Node3D] = []


func _ready() -> void:
	var a := SetKit.mat(Color(0.92, 0.9, 0.86))
	var b := SetKit.mat(Color(0.3, 0.3, 0.32))
	var pole := SetKit.mat(Color(0.5, 0.45, 0.4))
	var bulb := SetKit.mat(Color(1, 0.95, 0.82), 4.5)
	var n := 16
	for i in n:
		var ang := TAU * (i + 0.5) / n
		var w := 2.0 * radius * sin(PI / n) + 0.1
		var panel := SetKit.box(self, Vector3(w, 6.0, 0.2), Vector3(cos(ang) * radius, 3.0, sin(ang) * radius), a if i % 2 == 0 else b)
		panel.rotation.y = -ang + PI / 2
		if sin(ang) > 0.8:
			_front.append(panel)  # the panels the robot walks out through
	_roof = Node3D.new()
	_roof.position = Vector3(0, 6.0, 0)
	add_child(_roof)
	Kit.place("big_top_roof", _roof).scale = Vector3(radius / 16.0, 1.0, radius / 16.0)  # art/blender/kit_fair.py
	SetKit.cyl(_roof, 0.15, 0.15, 4.0, Vector3(0, 9.8, 0), pole, Vector3.ZERO, 6)
	var flag := SetKit.box(_roof, Vector3(1.4, 0.8, 0.05), Vector3(0.7, 11.2, 0), b)
	flag.name = "Flag"
	var dot := SphereMesh.new()
	dot.radius = 0.14
	dot.height = 0.28
	for i in 40:
		var ang := TAU * i / 40.0
		SetKit.mesh(self, dot, Vector3(cos(ang) * (radius + 0.2), 6.1, sin(ang) * (radius + 0.2)), bulb)
	# Entrance facing +Z.
	var entrance := Node3D.new()
	add_child(entrance)
	_front.append(entrance)
	SetKit.box(entrance, Vector3(4, 4.5, 0.4), Vector3(0, 2.25, radius + 0.2), SetKit.mat(Color(0.05, 0.05, 0.05)))
	SetKit.box(entrance, Vector3(9, 1.6, 0.3), Vector3(0, 7.0, radius + 0.6), a)
	SetKit.label(entrance, "BIG TOP", Vector3(0, 7.0, radius + 0.8), 0.016, Color(0.08, 0.08, 0.08), 110)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 5, radius + 4)
	l.light_energy = 3.0
	l.omni_range = 20.0
	add_child(l)


## The roof bursts off and something tall rises out of the ring.
func finale() -> void:
	var d := get_parent() as ReelDirector
	if played or d == null or d._finished:
		return
	played = true
	var sky := Marker3D.new()
	sky.position = Vector3(0, 7.0, 0)
	add_child(sky)
	d.runner.look_at_node(sky)
	Sfx.movie("crowd", -10.0)
	await get_tree().create_timer(1.0, false).timeout
	Sfx.play("boom", -2.0)
	Fx.shake(self, 0.4, 0.8)
	var tw := _roof.create_tween()
	tw.tween_property(_roof, "position:y", 26.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_roof, "rotation_degrees", Vector3(40, 60, 25), 1.6)
	tw.tween_property(_roof, "position:y", -12.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	d.say("GUS", "Somethin's comin' up outta that tent!", 2.4, false, true)
	await get_tree().create_timer(2.6, false).timeout
	_burst_front()
	d.say("DR. CROSS", "That's no pod - it's a machine! The ship left a guard behind! Shoot it when the visor opens!", 4.2, true, true)
	# Follow the robot once it's up.
	for i in 30:
		await get_tree().create_timer(0.2, false).timeout
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Sentinel and not (e as Sentinel).is_hidden():
				d.runner.look_at_node((e as Sentinel).look_point)
				return


## The front of the tent tears open so the robot can walk out.
func _burst_front() -> void:
	Sfx.play("boom", -4.0)
	Sfx.movie("creak", -2.0)
	Fx.puff(get_parent(), to_global(Vector3(0, 2.0, radius)), Color(Fx.DIRT, 0.7), 5.0, 1.0)
	for n in _front:
		var tw := n.create_tween()
		tw.tween_property(n, "position:y", n.position.y - 9.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(n.hide)


## The guard is down. Its ship drops out of the clouds, hangs over the wreck,
## then goes straight up and away - to tell the others.
func ending() -> void:
	var d := get_parent() as ReelDirector
	if d == null or d._finished or _ending:
		return
	_ending = true
	d.runner.stop()
	await get_tree().create_timer(2.2, false).timeout
	var saucer := _build_saucer()
	saucer.position = Vector3(0, 70, 0)
	var look := Marker3D.new()
	look.position = Vector3(0, 14, 0)
	add_child(look)
	d.runner.look_at_node(look)
	Sfx.movie("buzz", -4.0)
	var tw := saucer.create_tween()
	tw.tween_property(saucer, "position:y", 20.0, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	d.say("GUS", "It's back...", 1.6, false, true)
	await get_tree().create_timer(2.8, false).timeout
	_beam.visible = true
	Sfx.movie("lift", -4.0)
	d.say("DR. CROSS", "It's taking its guard home... it's going to tell them what happened here.", 3.6, true, true)
	await get_tree().create_timer(3.8, false).timeout
	d.say("GUS", "Tell WHO?", 1.4, false, true)
	_beam.visible = false
	var up := saucer.create_tween()
	up.tween_property(saucer, "position", Vector3(30, 220, -80), 1.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	Sfx.movie("rush", -2.0)
	await get_tree().create_timer(1.8, false).timeout
	d.say("DR. CROSS", "Everyone else up there.", 2.4, true, true)
	await get_tree().create_timer(2.6, false).timeout
	if d._finished:
		return
	await d.film.film_burn(1.8)
	d.finish()


var _ending := false
var _beam: MeshInstance3D


func _build_saucer() -> Node3D:
	var saucer := Node3D.new()
	add_child(saucer)
	var hull := SetKit.mat(Color(0.75, 0.76, 0.8))
	var dark := SetKit.mat(Color(0.25, 0.25, 0.28))
	var lights := SetKit.mat(Color(1, 1, 0.9), 5.0)
	var disc := CylinderMesh.new()
	disc.top_radius = 4.0
	disc.bottom_radius = 7.5
	disc.height = 1.0
	SetKit.mesh(saucer, disc, Vector3(0, 0.5, 0), hull)
	var under := CylinderMesh.new()
	under.top_radius = 7.5
	under.bottom_radius = 3.0
	under.height = 0.9
	SetKit.mesh(saucer, under, Vector3(0, -0.45, 0), dark)
	var dome := SphereMesh.new()
	dome.radius = 2.8
	dome.height = 2.8
	SetKit.mesh(saucer, dome, Vector3(0, 1.2, 0), hull)
	var bulb := SphereMesh.new()
	bulb.radius = 0.3
	bulb.height = 0.6
	for i in 16:
		var a := TAU * i / 16.0
		SetKit.mesh(saucer, bulb, Vector3(cos(a) * 7.3, 0.0, sin(a) * 7.3), lights)
	var cone := CylinderMesh.new()
	cone.top_radius = 2.6
	cone.bottom_radius = 8.0
	cone.height = 20.0
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(1, 1, 0.92, 0.22)
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam = SetKit.mesh(saucer, cone, Vector3(0, -10.5, 0), bm)
	_beam.visible = false
	var spot := OmniLight3D.new()
	spot.position = Vector3(0, -3, 0)
	spot.light_energy = 4.0
	spot.omni_range = 30.0
	saucer.add_child(spot)
	return saucer
