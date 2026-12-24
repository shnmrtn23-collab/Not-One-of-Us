class_name FerrisWheel
extends Node3D
## The big wheel, held on its A-frame by two glowing axle bolts. Shoot both
## and it breaks loose, drops, and rolls along local +X, flattening every
## weevil in its way. The wheel faces local +Z.

signal rolled(by_player: int, kills: int)

@export var radius := 11.0
@export var roll_distance := 46.0
@export var roll_time := 3.6

var bolts_left := 2
var loose := false
var _wheel: Node3D
var _t := 0.0
var _kills := 0
var _by := 0
var _bulbs: StandardMaterial3D
var _bolts: Array[TowerBrace] = []


func _ready() -> void:
	var steel := SetKit.mat(Color(0.75, 0.75, 0.78))
	var dark := SetKit.mat(Color(0.25, 0.25, 0.27))
	_bulbs = SetKit.mat(Color(1, 0.96, 0.82), 4.5)
	var hub_y := radius + 1.6
	for s in [-1.0, 1.0]:
		for z in [-1.4, 1.4]:
			SetKit.box(self, Vector3(0.45, hub_y * 1.12, 0.45), Vector3(s * radius * 0.28, hub_y * 0.5, z), dark, Vector3(0, 0, s * 15.0))
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, hub_y, 0)
	add_child(_wheel)
	var dot := SphereMesh.new()
	dot.radius = 0.16
	dot.height = 0.32
	for ring_z in [-0.9, 0.9]:
		for i in 48:
			var a := TAU * i / 48.0
			SetKit.box(_wheel, Vector3(0.2, radius * TAU / 48.0 + 0.05, 0.2), Vector3(cos(a) * radius, sin(a) * radius, ring_z), steel, Vector3(0, 0, rad_to_deg(a)))
			if i % 2 == 0:
				SetKit.mesh(_wheel, dot, Vector3(cos(a) * radius, sin(a) * radius, ring_z + signf(ring_z) * 0.2), _bulbs)
	for i in 12:
		SetKit.box(_wheel, Vector3(radius * 2.0, 0.18, 0.18), Vector3.ZERO, steel, Vector3(0, 0, i * 15.0))
	SetKit.cyl(_wheel, 0.6, 0.6, 2.4, Vector3.ZERO, dark, Vector3(90, 0, 0), 12)
	for i in 12:
		var a := TAU * i / 12.0
		var g := Node3D.new()
		g.position = Vector3(cos(a) * radius, sin(a) * radius, 0)
		_wheel.add_child(g)
		SetKit.box(g, Vector3(1.6, 1.1, 1.4), Vector3(0, -0.9, 0), SetKit.mat(Color(0.85, 0.83, 0.78)))
		SetKit.box(g, Vector3(1.7, 0.12, 1.5), Vector3(0, -0.25, 0), dark)
	for z in [-1.6, 1.6]:
		var bolt := TowerBrace.new()
		bolt.start_armed = false
		_bolts.append(bolt)
		bolt.position = Vector3(0, hub_y, z * 1.05)
		bolt.scale = Vector3.ONE * 0.9
		bolt.broken.connect(_on_bolt)
		add_child(bolt)
	var l := OmniLight3D.new()
	l.position = Vector3(0, hub_y, 4)
	l.light_energy = 3.0
	l.omni_range = 22.0
	add_child(l)


func _process(delta: float) -> void:
	_t += delta
	if not loose:
		_wheel.rotation.z += delta * 0.12
		# keep gondolas hanging level
		for g in _wheel.get_children():
			if g.get_child_count() > 0 and g is Node3D and g.position.length() > radius * 0.9:
				(g as Node3D).rotation.z = -_wheel.rotation.z
		_bulbs.emission_energy_multiplier = 4.0 + sin(_t * 4.0)


## The swarm's here: the bolts can be shot now (called by the reel).
func arm() -> void:
	for b in _bolts:
		b.set_armed(true)


func start_hint(seconds := 3.0) -> void:
	arm()
	await get_tree().create_timer(seconds, false).timeout
	var d := get_parent()
	if loose or bolts_left < 2 or d == null or d._finished:
		return
	d.say("GUS", "That wheel's held on by two big bolts... shoot 'em loose!", 2.8, false, true)


func _on_bolt(by_player: int) -> void:
	bolts_left -= 1
	Sfx.play("chain", -1.0)
	Sfx.movie("creak", -3.0)
	Fx.shake(self, 0.08, 0.2)
	if bolts_left <= 0:
		break_loose(by_player)


func break_loose(by_player := 0) -> void:
	if loose:
		return
	loose = true
	_by = by_player
	Sfx.movie("creak", 0.0)
	var d := get_parent()
	if d and d.has_method("say"):
		d.say("GUS", "LOOK OUT BELOW!", 1.4, false, true)
	# Drop to the ground, then roll.
	var tw := create_tween()
	tw.tween_property(_wheel, "position:y", radius + 0.2, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Sfx.play("boom", -2.0)
		Fx.shake(self, 0.5, 0.6)
		Fx.puff(get_parent(), _wheel.global_position - Vector3(0, radius, 0), Color(0.6, 0.55, 0.5, 0.7), 6.0, 1.0))
	tw.tween_method(_roll, 0.0, 1.0, roll_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: rolled.emit(_by, _kills))


func _roll(k: float) -> void:
	_wheel.position.x = k * roll_distance
	_wheel.rotation.z = -k * roll_distance / radius
	var contact := _wheel.global_position - Vector3(0, radius, 0)
	_kills += SetKit.crush(get_tree(), contact, 4.5, _by)
