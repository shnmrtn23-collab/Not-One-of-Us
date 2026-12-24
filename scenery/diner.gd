class_name Diner
extends Node3D
## Mabel's chrome diner. Front (windows and door) faces local +Z.
## The townsfolk come out of the door (DoorPoint marker).

var door_point: Marker3D


func _ready() -> void:
	Kit.place("diner_body", self)  # art/blender/kit_landmarks.py
	Kit.block(self, Vector3(0, 2.2, -3.8), Vector3(15.0, 4.0, 6.2))
	SetKit.label(self, "MABEL'S DINER", Vector3(0, 7.6, -1.83), 0.012, Color(1, 1, 0.92), 110, true)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 3.0, 4.0)
	l.light_color = Color(1, 0.92, 0.75)
	l.light_energy = 2.0
	l.omni_range = 14.0
	add_child(l)
	door_point = Marker3D.new()
	door_point.name = "DoorPoint"
	door_point.position = Vector3(0, 0, 2.6)
	add_child(door_point)
