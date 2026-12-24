class_name SheriffStation
extends Node3D
## The county sheriff's station: brick office with a lit sign and a jail
## wing. Folks locked themselves in the cells to hide; shoot the padlock on
## the cell block door and they run for the truck. Front faces local +Z.

@export var prisoners := 3

var opened := false
var _lock: TowerBrace
var _door: Node3D


func _ready() -> void:
	var brick := SetKit.mat(Color(0.48, 0.42, 0.38))
	var trim := SetKit.mat(Color(0.82, 0.8, 0.74))
	var dark := SetKit.mat(Color(0.06, 0.06, 0.07))
	var lit := SetKit.mat(Color(1, 0.96, 0.85), 2.5)
	var bars := SetKit.mat(Color(0.2, 0.2, 0.22))
	# Office.
	SetKit.box(self, Vector3(12, 5, 9), Vector3(-4, 2.5, 0), brick)
	SetKit.box(self, Vector3(12.4, 0.5, 9.4), Vector3(-4, 5.2, 0), trim)
	SetKit.box(self, Vector3(4.2, 1.2, 0.2), Vector3(-4, 6.2, 4.6), trim)
	SetKit.label(self, "COUNTY SHERIFF", Vector3(-4, 6.2, 4.72), 0.011, Color(0.08, 0.08, 0.08), 110)
	SetKit.box(self, Vector3(1.6, 2.6, 0.1), Vector3(-4, 1.3, 4.52), dark)
	for x in [-8.0, -6.3, -1.7, 0.0]:
		SetKit.box(self, Vector3(1.2, 1.4, 0.08), Vector3(x, 2.4, 4.52), lit)
	SetKit.box(self, Vector3(0.12, 7, 0.12), Vector3(-9.5, 8.5, 0), bars)  # flag pole
	# Jail wing: barred windows, a heavy door with a padlock.
	SetKit.box(self, Vector3(9, 4.4, 8), Vector3(6.5, 2.2, -0.5), brick)
	SetKit.box(self, Vector3(9.3, 0.4, 8.3), Vector3(6.5, 4.6, -0.5), trim)
	SetKit.label(self, "JAIL", Vector3(6.5, 3.9, 3.56), 0.01, Color(0.9, 0.9, 0.85), 110)
	for x in [3.5, 9.5]:
		SetKit.box(self, Vector3(1.4, 1.0, 0.06), Vector3(x, 2.8, 3.52), lit)
		for i in 5:
			SetKit.box(self, Vector3(0.06, 1.1, 0.12), Vector3(x - 0.56 + i * 0.28, 2.8, 3.58), bars)
	SetKit.box(self, Vector3(2.0, 3.0, 0.12), Vector3(6.5, 1.5, 3.5), dark)
	_door = Node3D.new()
	_door.position = Vector3(5.5, 0, 3.62)
	add_child(_door)
	SetKit.box(_door, Vector3(2.0, 2.9, 0.15), Vector3(1.0, 1.45, 0), bars)
	for i in 6:
		SetKit.box(_door, Vector3(0.08, 2.8, 0.2), Vector3(0.2 + i * 0.32, 1.45, 0.05), trim)
	_lock = TowerBrace.new()
	_lock.start_armed = false
	_lock.position = Vector3(7.25, 1.5, 3.85)
	_lock.scale = Vector3.ONE * 0.55
	_lock.broken.connect(_open)
	add_child(_lock)
	var l := OmniLight3D.new()
	l.position = Vector3(1, 4, 7)
	l.light_energy = 2.5
	l.omni_range = 16.0
	add_child(l)


func start_hint(seconds := 3.5) -> void:
	if opened:
		return
	_lock.set_armed(true)
	await get_tree().create_timer(seconds, false).timeout
	var d := get_parent() as ReelDirector
	if d and not opened and not d._finished:
		d.say("GUS", "Folks locked themselves in the cells! Shoot that padlock!", 2.6, false, true)
		await get_tree().create_timer(6.0, false).timeout
		if not opened and not d._finished:
			_open(0)  # Gus gets out and does it himself


func _open(_by_player: int) -> void:
	if opened:
		return
	opened = true
	Sfx.play("chain", -2.0)
	Sfx.movie("creak", -2.0)
	_door.create_tween().tween_property(_door, "rotation_degrees:y", -100.0, 0.7).set_trans(Tween.TRANS_BACK)
	var d := get_parent() as ReelDirector
	if d == null:
		return
	d.say("GUS", "Come on out! Run for the truck!", 1.8, false, true)
	for i in prisoners:
		await get_tree().create_timer(0.9, false).timeout
		if d._finished:
			return
		var t := d.spawn_folk_at(to_global(Vector3(6.5 + (i - 1) * 0.5, 0, 4.4)), d._waiting_wave, -1, -1.0 if i % 2 == 0 else 1.0)
		t.run_speed = 3.6
