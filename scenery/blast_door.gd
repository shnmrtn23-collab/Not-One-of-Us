class_name BlastDoor
extends Node3D
## The shelter's round vault door, faces local +Z. open() rolls it aside so
## the survivors can run for it; seal() rolls it shut behind the last of
## them (and in front of whatever's left in there).

var opened := false
var _door: Node3D
var _wheel: Node3D


func _ready() -> void:
	var steel := SetKit.mat(Color(0.55, 0.56, 0.58))
	var dark := SetKit.mat(Color(0.15, 0.15, 0.16))
	var stripe := SetKit.mat(Color(0.9, 0.88, 0.8))
	Kit.place("blast_door_frame", self)  # art/blender/kit_props.py
	_door = Node3D.new()
	_door.position = Vector3(0, 2.2, 0.25)
	add_child(_door)
	Kit.place("blast_door_disc", _door)
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, 0, 0.35)
	_door.add_child(_wheel)
	for i in 3:
		SetKit.box(_wheel, Vector3(1.6, 0.12, 0.12), Vector3.ZERO, stripe, Vector3(0, 0, i * 60.0))
	SetKit.label(self, "SHELTER VAULT", Vector3(0, 4.0, 0.0), 0.009, Color(0.95, 0.95, 0.88), 110)


func open() -> void:
	if opened:
		return
	opened = true
	Sfx.movie("creak", 0.0)
	var tw := create_tween()
	tw.tween_property(_wheel, "rotation:z", TAU * 1.5, 1.2)
	tw.tween_property(_door, "position:x", 4.3, 1.6).set_trans(Tween.TRANS_QUAD)
	Sfx.play("chain", -2.0)


func seal() -> void:
	Sfx.movie("creak", 0.0)
	var tw := create_tween()
	tw.tween_property(_door, "position:x", 0.0, 1.2).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		Sfx.play("boom", -4.0)
		Fx.shake(self, 0.25, 0.4))
	tw.tween_property(_wheel, "rotation:z", 0.0, 0.8)
	var d := get_parent() as ReelDirector
	if d and not d._finished:
		d.say("GUS", "Seal it! Everybody out the emergency exit!", 2.2, false, true)
