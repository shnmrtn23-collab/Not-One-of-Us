class_name SiloGate
extends Node3D
## Chain-link gate across the road into the silo yard, padlocked. Shoot the
## padlock before the fork and the gate swings open: the reel takes the
## shortcut through the silos. Local X spans the road; faces local +Z.

signal opened(by_player: int)

@export var width := 10.0

var open := false
var _lock: TowerBrace
var _leaves: Array[Node3D] = []


func _ready() -> void:
	var post := SetKit.mat(Color(0.3, 0.3, 0.32))
	var mesh_m := SetKit.mat(Color(0.75, 0.75, 0.78))
	mesh_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_m.albedo_color.a = 0.55
	for x in [-width / 2, width / 2]:
		SetKit.cyl(self, 0.15, 0.15, 3.2, Vector3(x, 1.6, 0), post, Vector3.ZERO, 8)
	for s in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(s * width / 2, 0, 0)
		add_child(hinge)
		var half := width / 2 - 0.1
		SetKit.box(hinge, Vector3(half, 2.4, 0.04), Vector3(-s * half / 2, 1.5, 0), mesh_m)
		SetKit.box(hinge, Vector3(half, 0.1, 0.1), Vector3(-s * half / 2, 2.7, 0), post)
		SetKit.box(hinge, Vector3(half, 0.1, 0.1), Vector3(-s * half / 2, 0.3, 0), post)
		SetKit.box(hinge, Vector3(0.1, 2.4, 0.1), Vector3(-s * (half - 0.05), 1.5, 0), post)
		_leaves.append(hinge)
	SetKit.box(self, Vector3(4.2, 1.0, 0.08), Vector3(0, 3.4, 0.05), SetKit.mat(Color(0.92, 0.9, 0.84)))
	SetKit.label(self, "CO-OP GRAIN\nNO ADMITTANCE", Vector3(0, 3.4, 0.1), 0.006, Color(0.1, 0.1, 0.1), 96)
	var flood := SpotLight3D.new()
	flood.position = Vector3(0, 5.5, 3.0)
	flood.rotation_degrees = Vector3(-70, 0, 0)
	flood.light_energy = 6.0
	flood.spot_range = 10.0
	flood.spot_angle = 40.0
	add_child(flood)
	SetKit.box(self, Vector3(0.2, 5.5, 0.2), Vector3(width / 2 + 0.6, 2.75, 0.3), post)
	SetKit.box(self, Vector3(0.4, 0.4, 3.2), Vector3(width / 2 + 0.6, 5.5, 1.6), post)
	_lock = TowerBrace.new()
	_lock.arm_distance = 0.0  # the reel decides when the padlock counts
	_lock.position = Vector3(0, 1.5, 0.15)
	_lock.scale = Vector3.ONE * 1.4
	_lock.broken.connect(_on_lock)
	add_child(_lock)
	# The padlock isn't fair game for the test bot's "practice" sweep; the
	# reel decides when it's shootable.
	_lock.remove_from_group("practice_targets")


## The fork has passed: the padlock can't change anything now.
func lock_out() -> void:
	if open:
		return
	_lock.done = true
	for z in _lock.find_children("*", "HitZone", true, false):
		(z as HitZone).collision_layer = 0


func start_hint(seconds := 0.5) -> void:
	await get_tree().create_timer(seconds, false).timeout
	var d := get_parent()
	if open or d == null or d.branch_decided:
		return
	d.say("GUS", "Silo yard's padlocked dead ahead - shoot the lock and we'll cut through!", 3.0, false, true)


func _on_lock(by_player: int) -> void:
	open = true
	Sfx.play("chain", -2.0)
	Sfx.movie("creak", -2.0)
	var d := get_parent()
	if d and d.has_method("take_shortcut"):
		d.take_shortcut()
		d.say("GUS", "Shortcut it is! Hang on!", 1.8, false, true)
	for i in _leaves.size():
		var s := -1.0 if i == 0 else 1.0
		var tw := _leaves[i].create_tween()
		tw.tween_property(_leaves[i], "rotation_degrees:y", s * 100.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	opened.emit(by_player)
