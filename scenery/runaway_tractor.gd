class_name RunawayTractor
extends Node3D
## Old Bessie, Gus's tractor, parked on the hill with the brake on. Shoot
## the glowing brake lever and she rolls downhill along local -Z, flattening
## every pod in her path, and wrecks at the bottom.

signal rolled(by_player: int, kills: int)

@export var roll_distance := 26.0
@export var roll_time := 2.6
@export var crush_radius := 2.8
@export var drop := 2.0  ## how much lower the bottom of the hill is

var rolled_away := false
var kills := 0
var _brake: TowerBrace
var _body: Node3D
var _wheels: Array[Node3D] = []


func _ready() -> void:
	# The hill she's parked on: a mound under her and a ramp down to the road.
	var grass := SetKit.mat(Color(0.3, 0.31, 0.26))
	SetKit.box(self, Vector3(9, drop + 0.4, 9), Vector3(0, -drop / 2 - 0.2, 2.0), grass)
	var ramp := SetKit.box(self, Vector3(7, 0.5, roll_distance + 2.0), Vector3(0, -drop / 2 - 0.3, -roll_distance / 2), grass)
	ramp.rotation.x = -atan2(drop, roll_distance)
	_body = Node3D.new()
	add_child(_body)
	var paint := SetKit.mat(Color(0.5, 0.5, 0.48))
	var dark := SetKit.mat(Color(0.12, 0.12, 0.12))
	var seat := SetKit.mat(Color(0.25, 0.25, 0.25))
	SetKit.box(_body, Vector3(1.3, 1.2, 3.2), Vector3(0, 1.4, -0.4), paint)  # hood and engine
	SetKit.box(_body, Vector3(1.0, 0.25, 0.9), Vector3(0, 1.8, 1.0), seat)
	SetKit.cyl(_body, 0.1, 0.1, 1.4, Vector3(0.3, 2.6, -1.4), dark, Vector3.ZERO, 8)  # exhaust
	SetKit.box(_body, Vector3(0.9, 0.08, 0.4), Vector3(0, 2.4, 0.4), dark, Vector3(-40, 0, 0))  # wheel
	for x in [-1.0, 1.0]:
		var big := Node3D.new()
		big.position = Vector3(x * 1.05, 1.05, 0.9)
		_body.add_child(big)
		SetKit.cyl(big, 1.05, 1.05, 0.5, Vector3.ZERO, dark, Vector3(0, 0, 90), 16)
		_wheels.append(big)
		var small := Node3D.new()
		small.position = Vector3(x * 0.75, 0.55, -1.6)
		_body.add_child(small)
		SetKit.cyl(small, 0.55, 0.55, 0.3, Vector3.ZERO, dark, Vector3(0, 0, 90), 12)
		_wheels.append(small)
	SetKit.label(_body, "BESSIE", Vector3(0.66, 1.5, -0.6), 0.008, Color(0.9, 0.9, 0.85), 96).rotation_degrees.y = 90
	_brake = TowerBrace.new()
	_brake.start_armed = false
	_brake.position = Vector3(0.75, 2.2, 0.6)
	_brake.scale = Vector3.ONE * 0.7
	_brake.broken.connect(_release)
	_body.add_child(_brake)


func start_hint(seconds := 3.0) -> void:
	if rolled_away:
		return
	_brake.set_armed(true)
	await get_tree().create_timer(seconds, false).timeout
	var d := get_parent() as ReelDirector
	if d and not rolled_away and not d._finished:
		d.say("GUS", "Bessie's parked on that hill! Shoot her brake and let her roll!", 2.8, false, true)


func _release(by_player: int) -> void:
	if rolled_away:
		return
	rolled_away = true
	Sfx.play("chain", -2.0)
	Sfx.movie("creak", -2.0)
	var start := _body.position
	var t := 0.0
	var trail := 0.0
	while t < roll_time and is_inside_tree():
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var k := ease(t / roll_time, 2.2)  # starts slow, picks up speed
		_body.position = start + Vector3(0, -drop * k, -roll_distance * k)
		for w in _wheels:
			w.rotation.x -= dt * 9.0 * (0.3 + k)
		kills += SetKit.crush(get_tree(), _body.global_position, crush_radius, by_player)
		trail -= dt
		if trail <= 0.0:
			trail = 0.1
			Fx.puff(get_parent(), _body.global_position + Vector3(0, 0.3, 0), Color(Fx.DIRT, 0.6), 1.4, 0.6)
	# Wrecks at the bottom.
	Sfx.play("boom", -3.0)
	Fx.shake(self, 0.3, 0.4)
	Fx.burst(get_parent(), _body.global_position + Vector3(0, 1, 0), Fx.SPARK, 20, 8.0, 0.1, 0.6, 90.0, Vector3.UP, -10.0, true)
	_body.create_tween().tween_property(_body, "rotation_degrees", Vector3(-18, 25, 70), 0.5).set_trans(Tween.TRANS_BOUNCE)
	rolled.emit(by_player, kills)
	var d := get_parent() as ReelDirector
	if d and not d._finished:
		d.say("GUS", "Sorry, Bessie! Ya done good!" if kills > 0 else "Well, she tried!", 2.0, false, true)
