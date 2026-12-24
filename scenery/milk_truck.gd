class_name MilkTruck
extends Node3D
## Hollow Dairy's delivery truck, left on the Route 9 bridge with the keys in
## it. finale() ends the creek night: Gus finds it and the next stop is the
## sheriff's station. Front faces local -Z.

var played := false


func _ready() -> void:
	var white := SetKit.mat(Color(0.88, 0.88, 0.85))
	var dark := SetKit.mat(Color(0.12, 0.12, 0.12))
	var glass := SetKit.mat(Color(0.35, 0.38, 0.42))
	SetKit.box(self, Vector3(2.3, 2.6, 4.2), Vector3(0, 1.75, 0.8), white)
	SetKit.box(self, Vector3(2.2, 1.9, 1.8), Vector3(0, 1.4, -2.2), white)
	SetKit.box(self, Vector3(2.0, 0.7, 0.05), Vector3(0, 1.9, -3.12), glass)
	for z in [-2.4, 1.8]:
		for x in [-1.1, 1.1]:
			SetKit.cyl(self, 0.45, 0.45, 0.3, Vector3(x, 0.45, z), dark, Vector3(0, 0, 90), 12)
	for s in [-1.0, 1.0]:
		var l := SetKit.label(self, "HOLLOW DAIRY\nFRESH DAILY", Vector3(s * 1.17, 2.0, 0.8), 0.009, Color(0.1, 0.1, 0.1), 96)
		l.rotation_degrees.y = 90 * s
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.2, -1)
	lamp.light_energy = 1.5
	lamp.omni_range = 10.0
	add_child(lamp)


func finale() -> void:
	var d := get_parent() as ReelDirector
	if played or d == null or d._finished:
		return
	played = true
	d.runner.stop()
	var look := Marker3D.new()
	look.position = Vector3(0, 1.8, 0)
	add_child(look)
	d.runner.look_at_node(look)
	await get_tree().create_timer(1.0, false).timeout
	d.say("GUS", "Hollow Dairy's milk truck... and the keys are still in it!", 3.0, false, true)
	await get_tree().create_timer(3.4, false).timeout
	d.say("DR. CROSS", "Gus, listen: the sheriff's station is just up Route 9. Their radio can reach the National Guard.", 4.2, true, true)
	await get_tree().create_timer(4.6, false).timeout
	d.say("GUS", "Then we're goin' for a ride. Everybody in!", 2.4, false, true)
	await get_tree().create_timer(2.8, false).timeout
	if d._finished:
		return
	await d.film.film_burn(1.8)
	d.finish()
