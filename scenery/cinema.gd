class_name Cinema
extends Node3D
## The Bijou: a little picture house with a marquee. Front faces local +Z.

func _ready() -> void:
	var wall := SetKit.mat(Color(0.45, 0.43, 0.42))
	var dark := SetKit.mat(Color(0.15, 0.15, 0.16))
	var bulb := SetKit.mat(Color(1, 0.95, 0.8), 3.0)
	SetKit.box(self, Vector3(12, 9, 10), Vector3(0, 4.5, -5), wall)
	# Vertical blade sign.
	SetKit.box(self, Vector3(0.4, 6, 1.6), Vector3(0, 9.5, 0.6), dark)
	var blade := SetKit.label(self, "B\nI\nJ\nO\nU", Vector3(0.22, 9.5, 0.6), 0.011, Color(1, 1, 0.9), 96, true)
	blade.rotation_degrees.y = 90
	var blade2 := SetKit.label(self, "B\nI\nJ\nO\nU", Vector3(-0.22, 9.5, 0.6), 0.011, Color(1, 1, 0.9), 96, true)
	blade2.rotation_degrees.y = -90
	# Marquee box with chaser bulbs.
	SetKit.box(self, Vector3(10, 1.8, 2.4), Vector3(0, 4.6, 1.2), dark)
	SetKit.box(self, Vector3(9.4, 1.3, 0.1), Vector3(0, 4.6, 2.42), SetKit.mat(Color(0.95, 0.93, 0.86), 1.0))
	SetKit.label(self, "TONITE: INVADERS\nFROM THE VOID", Vector3(0, 4.6, 2.48), 0.0075, Color(0.05, 0.05, 0.05), 96)
	for i in 21:
		var b := SphereMesh.new()
		b.radius = 0.08
		b.height = 0.16
		SetKit.mesh(self, b, Vector3(-4.9 + i * 0.49, 5.55, 2.42), bulb)
		SetKit.mesh(self, b, Vector3(-4.9 + i * 0.49, 3.65, 2.42), bulb)
	SetKit.box(self, Vector3(4, 2.6, 0.1), Vector3(0, 1.3, 0.02), SetKit.mat(Color(0.95, 0.9, 0.7), 1.2))
	var l := OmniLight3D.new()
	l.position = Vector3(0, 3.2, 3.5)
	l.light_energy = 2.2
	l.omni_range = 13.0
	add_child(l)
	SetKit.box(self, Vector3(12, 0.18, 3.0), Vector3(0, 0.09, 1.5), SetKit.mat(Color(0.5, 0.5, 0.5)))
