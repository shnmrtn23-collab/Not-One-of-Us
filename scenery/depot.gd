class_name Depot
extends Node3D
## The Cotton Hollow train depot: station house, platform, tracks and a
## boxcar the weevils pour out of. The platform edge faces local +Z.

var _door: Node3D


func _ready() -> void:
	Kit.place("depot_body", self)  # art/blender/kit_landmarks.py
	Kit.block(self, Vector3(-6, 3.2, -9.2), Vector3(11.2, 4.0, 5.2))
	SetKit.label(self, "COTTON HOLLOW", Vector3(-6, 6.4, -4.5), 0.009, Color(0.08, 0.08, 0.08), 110)
	var car := Node3D.new()
	car.position = Vector3(10, 0, -14)
	add_child(car)
	Kit.place("boxcar", car)
	Kit.block(car, Vector3(0, 2.8, -0.3), Vector3(13.4, 3.2, 2.4))
	SetKit.label(car, "SOUTHERN\nCOTTON LINE", Vector3(-4.2, 3.0, 1.7), 0.008, Color(0.85, 0.85, 0.8), 96)
	var l := OmniLight3D.new()
	l.position = Vector3(-6, 4.5, -2)
	l.light_energy = 2.4
	l.omni_range = 16.0
	l.light_color = Color(1, 0.9, 0.75)
	add_child(l)
