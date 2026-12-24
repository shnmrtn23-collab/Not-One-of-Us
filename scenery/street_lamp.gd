class_name StreetLamp
extends Node3D
## An iron street lamp with a real light. The arm reaches toward local +Z.

@export var energy := 2.4
@export var light_range := 15.0


func _ready() -> void:
	var iron := SetKit.mat(Color(0.12, 0.12, 0.12))
	SetKit.cyl(self, 0.08, 0.12, 5.0, Vector3(0, 2.5, 0), iron, Vector3.ZERO, 8)
	SetKit.box(self, Vector3(0.1, 0.1, 1.2), Vector3(0, 4.9, 0.55), iron)
	SetKit.cyl(self, 0.05, 0.35, 0.35, Vector3(0, 4.75, 1.1), iron, Vector3.ZERO, 12)
	var bulb := SphereMesh.new()
	bulb.radius = 0.16
	bulb.height = 0.32
	SetKit.mesh(self, bulb, Vector3(0, 4.55, 1.1), SetKit.mat(Color(1, 0.95, 0.8), 6.0))
	var l := OmniLight3D.new()
	l.position = Vector3(0, 4.3, 1.1)
	l.light_color = Color(1.0, 0.9, 0.72)
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.2
	add_child(l)
