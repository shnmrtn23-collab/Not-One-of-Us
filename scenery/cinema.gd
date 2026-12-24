class_name Cinema
extends Node3D
## The Bijou: a little picture house with a marquee. Front faces local +Z.

func _ready() -> void:
	Kit.place("cinema_body", self)  # art/blender/kit_landmarks.py
	Kit.block(self, Vector3(0, 4.4, -5.3), Vector3(11.2, 8.6, 9.2))
	var blade := SetKit.label(self, "B\nI\nJ\nO\nU", Vector3(0.22, 9.5, 0.6), 0.011, Color(1, 1, 0.9), 96, true)
	blade.rotation_degrees.y = 90
	var blade2 := SetKit.label(self, "B\nI\nJ\nO\nU", Vector3(-0.22, 9.5, 0.6), 0.011, Color(1, 1, 0.9), 96, true)
	blade2.rotation_degrees.y = -90
	SetKit.label(self, "TONITE: INVADERS\nFROM THE VOID", Vector3(0, 4.6, 2.48), 0.0075, Color(0.05, 0.05, 0.05), 96)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 3.2, 3.5)
	l.light_energy = 2.2
	l.omni_range = 13.0
	add_child(l)
