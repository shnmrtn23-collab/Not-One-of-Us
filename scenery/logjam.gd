class_name Logjam
extends Node3D
## A pile of logs jammed across the creek (local X runs bank to bank).
## Shoot the glowing keystone log and the whole jam breaks loose and
## floats off. If nobody does, Gus shoves it free with the oar.

signal broke

@export var width := 14.0

var broken := false
var _logs: Array[Node3D] = []
var _key: TowerBrace


func _ready() -> void:
	var bark := SetKit.mat(Color(0.3, 0.26, 0.22))
	for i in 9:
		var l := Node3D.new()
		l.position = Vector3(randf_range(-1.5, 1.5), 0.25 + (i % 3) * 0.45, randf_range(-1.5, 1.5))
		l.rotation = Vector3(0, randf_range(-0.5, 0.5), randf_range(-0.15, 0.15))
		add_child(l)
		SetKit.cyl(l, 0.35, 0.4, width * randf_range(0.7, 1.05), Vector3.ZERO, bark, Vector3(0, 0, 90), 8)
		_logs.append(l)
	_key = TowerBrace.new()
	_key.start_armed = false
	_key.position = Vector3(1.0, 1.6, 0.9)
	_key.broken.connect(_break)
	add_child(_key)


func start_hint(seconds := 3.0) -> void:
	if broken:
		return
	_key.set_armed(true)
	await get_tree().create_timer(seconds, false).timeout
	var d := get_parent() as ReelDirector
	if broken or d == null or d._finished:
		return
	d.say("GUS", "Logjam! Shoot that keystone log and she'll bust loose!", 2.6, false, true)


## Right after the stop clears: keep the boat from drifting into the jam
## until it's broken (Gus shoves it free himself after a few seconds).
func hold_until_broken(seconds := 6.0) -> void:
	var d := get_parent() as ReelDirector
	if d == null or broken:
		return
	_key.set_armed(true)
	var t := 0.0
	while not broken and not d._finished and t < seconds:
		d.runner.stop()
		await get_tree().process_frame
		t += get_process_delta_time()
	if not broken and not d._finished:
		d.say("GUS", "Hold on - I'll shove her with the oar!", 2.0, false, true)
		_break(0)
	await get_tree().create_timer(0.8, false).timeout
	if not d._finished:
		d.runner.start()


func _break(_by: int) -> void:
	if broken:
		return
	broken = true
	Sfx.play("creak", 0.0)
	Sfx.play("boom", -8.0)
	broke.emit()
	for i in _logs.size():
		var l := _logs[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		var tw := l.create_tween().set_parallel(true)
		tw.tween_property(l, "position", l.position + Vector3(side * randf_range(5, 9), -0.4, randf_range(-12, -4)), randf_range(2.0, 3.5)).set_ease(Tween.EASE_OUT)
		tw.tween_property(l, "rotation:y", l.rotation.y + side * randf_range(0.6, 1.4), 3.0)
	var d := get_parent() as ReelDirector
	if d and not d._finished:
		d.say("GUS", "She's free! Here we go!", 1.6, false, true)
