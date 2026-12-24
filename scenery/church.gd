class_name Church
extends Node3D
## The white clapboard church on the town square, with a bell in the
## steeple. Front faces local +Z.

var _bell: Node3D


func _ready() -> void:
	Kit.place("church_body", self)  # art/blender/kit_landmarks.py
	Kit.block(self, Vector3(0, 3.4, -9.4), Vector3(11.2, 6.6, 17.0))
	_bell = Node3D.new()
	_bell.position = Vector3(0, 12.6, -1.5)
	add_child(_bell)
	SetKit.cyl(_bell, 0.35, 0.9, 1.2, Vector3(0, -0.6, 0), SetKit.mat(Color(0.75, 0.65, 0.4)), Vector3.ZERO, 16)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 3, 4)
	l.light_energy = 2.0
	l.omni_range = 15.0
	add_child(l)


func ring(times := 3) -> void:
	for i in times:
		var tw := _bell.create_tween()
		tw.tween_property(_bell, "rotation_degrees:x", 25.0, 0.3)
		tw.tween_property(_bell, "rotation_degrees:x", -25.0, 0.6)
		tw.tween_property(_bell, "rotation_degrees:x", 0.0, 0.3)
		Sfx.movie("bell", 0.0)
		await tw.finished
