class_name CottonMill
extends Node3D
## The Hollow Cotton Mill, shut down since '49 and now the pods' nursery.
## A long brick building along local -Z: front doors at z=0, back doors at
## z=-length. Inside: conveyor belts carrying pods, a ramp up to a catwalk
## over the nursery vats, and the vat room at the far end. ending() opens
## the back doors on empty loading bays and tire tracks heading north.

@export var length := 180.0
@export var width := 28.0
@export var height := 16.0
@export var catwalk_from := 84.0   ## distance from the front, where the catwalk starts
@export var catwalk_to := 134.0
@export var catwalk_y := 8.0
@export var ramp_up_from := 56.0
@export var ramp_down_to := 152.0
@export var look_beyond: NodePath  ## what you see through the back doors

var played := false
var _back_doors: Array[Node3D] = []
var _belt_pods: Array[Node3D] = []
var _smoke_t := 0.0
var _pod_mat: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	var brick := SetKit.brick(Color(0.85, 0.8, 0.78))
	var dark := SetKit.mat(Color(0.12, 0.12, 0.13))
	var trim := SetKit.mat(Color(0.7, 0.68, 0.62))
	var lit := SetKit.mat(Color(0.92, 1.0, 0.85), 2.2)
	var iron := SetKit.mat(Color(0.28, 0.28, 0.3))
	var floor_m := SetKit.mat(Color(0.3, 0.29, 0.27))
	_pod_mat = SetKit.mat(Color(0.85, 0.95, 0.75), 1.5)
	var L := length
	var W := width
	var H := height
	# Walls (hollow inside), roof, floor.
	for s: float in [-1.0, 1.0]:
		SetKit.box(self, Vector3(1.0, H, L), Vector3(s * W / 2, H / 2, -L / 2), brick)
		for i in int(L / 9.0):
			SetKit.box(self, Vector3(0.1, 2.6, 2.0), Vector3(s * (W / 2 + 0.52), H * 0.62, -6.0 - i * 9.0), lit)
			SetKit.box(self, Vector3(0.1, 2.6, 2.0), Vector3(s * (W / 2 + 0.52), H * 0.25, -6.0 - i * 9.0), lit)
	SetKit.box(self, Vector3(W + 1.0, 1.0, L + 1.0), Vector3(0, H + 0.5, -L / 2), dark)
	SetKit.box(self, Vector3(W, 0.1, L), Vector3(0, 0.05, -L / 2), floor_m)
	for z: float in [0.0, -L]:
		var door_w := 9.0 if z == 0.0 else 11.0
		var door_h := 8.0
		var side := (W - door_w) / 2
		for s: float in [-1.0, 1.0]:
			SetKit.box(self, Vector3(side, H, 1.0), Vector3(s * (door_w + side) / 2, H / 2, z), brick)
		SetKit.box(self, Vector3(door_w, H - door_h, 1.0), Vector3(0, door_h + (H - door_h) / 2, z), brick)
	SetKit.box(self, Vector3(16, 1.6, 0.3), Vector3(0, H - 2.5, 0.65), trim)
	SetKit.label(self, "HOLLOW COTTON MILL  -  EST. 1898", Vector3(0, H - 2.5, 0.82), 0.012, Color(0.1, 0.1, 0.1), 110)
	# Back doors (they slide open at the end).
	for s: float in [-1.0, 1.0]:
		var d := Node3D.new()
		d.position = Vector3(s * 2.75, 0, -L + 0.6)
		add_child(d)
		SetKit.box(d, Vector3(5.5, 8.0, 0.3), Vector3(0, 4.0, 0), iron)
		_back_doors.append(d)
	# Smokestack.
	SetKit.cyl(self, 1.6, 2.2, 34.0, Vector3(W / 2 - 3, 17.0, -L * 0.35), brick, Vector3.ZERO, 16)
	# Columns down the middle bays.
	for i in int(L / 12.0):
		for s: float in [-1.0, 1.0]:
			SetKit.box(self, Vector3(0.6, H, 0.6), Vector3(s * 7.5, H / 2, -8.0 - i * 12.0), iron)
	# Rafters.
	for i in int(L / 10.0):
		SetKit.box(self, Vector3(W, 0.5, 0.4), Vector3(0, H - 2.0, -5.0 - i * 10.0), iron)
	# Conveyor belts along both walls on the ground floor, carrying pods.
	for s: float in [-1.0, 1.0]:
		SetKit.box(self, Vector3(2.2, 0.3, ramp_up_from), Vector3(s * (W / 2 - 2.5), 1.1, -ramp_up_from / 2), dark)
		for i in 7:
			var pod := Node3D.new()
			pod.position = Vector3(s * (W / 2 - 2.5), 1.6, -i * ramp_up_from / 7.0)
			add_child(pod)
			var b := SphereMesh.new()
			b.radius = 0.45
			b.height = 1.0
			SetKit.mesh(pod, b, Vector3.ZERO, _pod_mat)
			_belt_pods.append(pod)
	# The ramp up (a conveyor) and the catwalk, and the ramp down.
	var rise := catwalk_y
	var run := catwalk_from - ramp_up_from
	var ramp := SetKit.box(self, Vector3(4.0, 0.3, sqrt(run * run + rise * rise)), Vector3(0, rise / 2, -(ramp_up_from + catwalk_from) / 2), dark)
	ramp.rotation.x = atan2(rise, run)
	SetKit.box(self, Vector3(4.0, 0.3, catwalk_to - catwalk_from), Vector3(0, catwalk_y, -(catwalk_from + catwalk_to) / 2), iron)
	for s: float in [-1.0, 1.0]:
		SetKit.box(self, Vector3(0.1, 1.0, catwalk_to - catwalk_from), Vector3(s * 2.0, catwalk_y + 1.0, -(catwalk_from + catwalk_to) / 2), trim)
		for i in int((catwalk_to - catwalk_from) / 8.0):
			SetKit.box(self, Vector3(0.25, catwalk_y, 0.25), Vector3(s * 1.8, catwalk_y / 2, -catwalk_from - 4.0 - i * 8.0), iron)
	var run2 := ramp_down_to - catwalk_to
	var ramp2 := SetKit.box(self, Vector3(4.0, 0.3, sqrt(run2 * run2 + rise * rise)), Vector3(0, rise / 2, -(catwalk_to + ramp_down_to) / 2), dark)
	ramp2.rotation.x = -atan2(rise, run2)
	# The nursery below the catwalk: rows of glass vats, each with a half-grown copy.
	var glass := SetKit.mat(Color(0.75, 0.85, 0.8))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.3
	var copy := SetKit.mat(Color(0.8, 0.85, 0.75), 0.6)
	for row: int in 4:
		for s: float in [-1.0, 1.0]:
			var x := s * (5.0 + (row % 2) * 4.5)
			for i: int in 3:
				var z := -catwalk_from - 6.0 - i * 15.0 - (row / 2) * 7.0
				SetKit.cyl(self, 1.2, 1.2, 3.2, Vector3(x, 1.6, z), glass, Vector3.ZERO, 12)
				SetKit.box(self, Vector3(0.45, 1.5, 0.3), Vector3(x, 1.1, z), copy)
				var h := SphereMesh.new()
				h.radius = 0.2
				h.height = 0.4
				SetKit.mesh(self, h, Vector3(x, 2.05, z), copy)
	# Dim, sickly light inside.
	for i in 5:
		var l := OmniLight3D.new()
		l.position = Vector3(0, H - 3, -15 - i * L / 5.0)
		l.light_energy = 1.6
		l.light_color = Color(0.85, 1.0, 0.85)
		l.omni_range = 22.0
		add_child(l)


func _process(delta: float) -> void:
	_t += delta
	_pod_mat.emission_energy_multiplier = 1.2 + sin(_t * 2.0) * 0.5
	for p in _belt_pods:
		p.position.z -= delta * 1.4
		if p.position.z < -ramp_up_from:
			p.position.z += ramp_up_from
	_smoke_t -= delta
	if _smoke_t <= 0.0:
		_smoke_t = 0.5
		Fx.puff(self, to_global(Vector3(width / 2 - 3, 35.0, -length * 0.35)), Color(0.6, 0.6, 0.6, 0.5), 3.5, 3.0)


## The vat room's back doors roll open: empty loading bays, tracks heading north.
func ending() -> void:
	var d := get_parent() as ReelDirector
	if played or d == null or d._finished:
		return
	played = true
	d.runner.stop()
	await get_tree().create_timer(1.6, false).timeout
	Sfx.movie("creak", 0.0)
	for i in _back_doors.size():
		var s := -1.0 if i == 0 else 1.0
		_back_doors[i].create_tween().tween_property(_back_doors[i], "position:x", s * 9.0, 2.0)
	var beyond := get_node_or_null(look_beyond) as Node3D
	var look := Marker3D.new()
	look.position = Vector3(0, 5, -length - 40)
	add_child(look)
	d.runner.look_at_node(beyond if beyond else look)
	d.say("DR. CROSS", "The loading bays... they're empty. The trucks already left - loaded with pods.", 3.6, true, true)
	await get_tree().create_timer(4.0, false).timeout
	d.say("GUS", "Tire tracks headed north... to the fairgrounds. Saturday night - the whole county's out there!", 3.8, false, true)
	await get_tree().create_timer(4.2, false).timeout
	d.say("DR. CROSS", "Then that's where we're going.", 2.0, true, true)
	await get_tree().create_timer(2.4, false).timeout
	if d._finished:
		return
	await d.film.film_burn(1.8)
	d.finish()
