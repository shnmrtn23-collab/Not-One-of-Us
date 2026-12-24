class_name RadioTower
extends Node3D
## The county radio tower behind the sheriff's station. transmit() starts
## Dr. Cross's call for help: a progress readout while you hold the yard.
## reply() is the end of the night: the "National Guard" answers... calmly.

@export var height := 32.0
@export var transmit_seconds := 45.0

var progress := 0.0
var sending := false
var sent := false
var played := false
var _beacon: StandardMaterial3D
var _label: Label3D
var _t := 0.0


func _ready() -> void:
	var iron := SetKit.mat(Color(0.32, 0.32, 0.34))
	var shack := SetKit.mat(Color(0.7, 0.7, 0.66))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			SetKit.box(self, Vector3(0.18, height, 0.18), Vector3(x * 1.3, height / 2, z * 1.3), iron, Vector3(-z * 2.2, 0, x * 2.2))
	for i in int(height / 3.0):
		var y := 2.0 + i * 3.0
		var w := 2.6 - y * 0.035
		SetKit.box(self, Vector3(w, 0.1, 0.1), Vector3(0, y, w / 2), iron, Vector3(0, 0, 35 if i % 2 == 0 else -35))
		SetKit.box(self, Vector3(w, 0.1, 0.1), Vector3(0, y, -w / 2), iron, Vector3(0, 0, -35 if i % 2 == 0 else 35))
	_beacon = SetKit.mat(Color(1, 0.95, 0.9), 6.0)
	_beacon.disable_fog = true
	var b := SphereMesh.new()
	b.radius = 0.4
	b.height = 0.8
	SetKit.mesh(self, b, Vector3(0, height + 0.5, 0), _beacon)
	SetKit.box(self, Vector3(4, 3, 4), Vector3(4.5, 1.5, 0), shack)
	SetKit.label(self, "WCHR", Vector3(4.5, 2.4, 2.05), 0.01, Color(0.08, 0.08, 0.08), 110)
	_label = Label3D.new()
	_label.font_size = 96
	_label.pixel_size = 0.012
	_label.outline_size = 24
	_label.outline_modulate = Color.BLACK
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.position = Vector3(0, 9.0, 0)
	_label.visible = false
	add_child(_label)


func _process(delta: float) -> void:
	_t += delta
	_beacon.emission_energy_multiplier = 7.0 if fmod(_t, 1.2) < 0.25 else 0.4
	if sending:
		progress = minf(1.0, progress + delta / transmit_seconds)
		var d := get_parent() as ReelDirector
		var txt := "TRANSMITTING... %d%%" % int(progress * 100.0)
		_label.text = txt
		if d:
			d.hud.set_banner(txt)
		if progress >= 1.0:
			sending = false
			sent = true
			_label.text = "MESSAGE SENT"
			if d:
				d.hud.set_banner("")
				d.say("DR. CROSS", "It's through! The message went through!", 2.2, true, true)


func transmit() -> void:
	if sending or sent:
		return
	sending = true
	_label.visible = true
	Sfx.movie("buzz", -8.0)
	var d := get_parent() as ReelDirector
	if d == null:
		return
	for k in [0.5, 0.8]:
		while sending and progress < k:
			await get_tree().process_frame
		if sending and not d._finished:
			d.say("DR. CROSS", "Halfway there! Keep them off me!" if k < 0.6 else "Almost through! Hold on!", 2.2, true, false, 4.0)


## The answer comes back. It isn't who they hoped.
func reply() -> void:
	var d := get_parent() as ReelDirector
	if played or d == null or d._finished:
		return
	played = true
	d.runner.stop()
	while not sent and not d._finished:
		await get_tree().process_frame
	await get_tree().create_timer(1.2, false).timeout
	_label.visible = false
	Sfx.movie("buzz", -4.0)
	d.say("GUARD", "This is the National Guard. We read you, Cotton Hollow. Stay where you are. Everything is fine.", 5.0, true, true)
	await get_tree().create_timer(5.4, false).timeout
	d.say("GUARD", "Everything... is fine.", 2.4, true, true)
	await get_tree().create_timer(2.8, false).timeout
	d.say("DR. CROSS", "Listen to him... that's not the Guard. That's one of THEM.", 3.2, true, true)
	await get_tree().create_timer(3.6, false).timeout
	d.say("GUS", "Then nobody's comin'. It's up to us.", 2.4, false, true)
	await get_tree().create_timer(2.8, false).timeout
	d.say("DR. CROSS", "There are people holed up in town, at Mabel's diner. Go, Gus!", 3.2, true, true)
	await get_tree().create_timer(3.4, false).timeout
	if d._finished:
		return
	await d.film.film_burn(1.8)
	d.finish()
