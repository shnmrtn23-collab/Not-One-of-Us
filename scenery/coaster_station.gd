class_name CoasterStation
extends Node3D
## The Thunderbolt's loading platform with a roof and a big sign. Faces +Z.

func _ready() -> void:
	Kit.place("coaster_station_body", self)  # art/blender/kit_props.py
	SetKit.label(self, "THE THUNDERBOLT", Vector3(-2.5, 6.2, 6.4), 0.013, Color(0.08, 0.08, 0.08), 110)
	var l := OmniLight3D.new()
	l.position = Vector3(-3, 4, 0)
	l.light_energy = 2.0
	l.omni_range = 14.0
	add_child(l)
