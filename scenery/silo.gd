class_name Silo
extends Node3D
## A corrugated grain silo with a cone roof and a grain pile at its foot.

@export var radius := 4.0
@export var height := 16.0
@export var pile := true


func _ready() -> void:
	var tin := SetKit.mat(Color(0.7, 0.7, 0.72))
	tin.metallic = 0.6
	tin.roughness = 0.45
	var band := SetKit.mat(Color(0.4, 0.4, 0.42))
	SetKit.cyl(self, radius, radius, height, Vector3(0, height / 2, 0), tin, Vector3.ZERO, 28)
	for y in range(2, int(height), 3):
		SetKit.cyl(self, radius + 0.05, radius + 0.05, 0.25, Vector3(0, y, 0), band, Vector3.ZERO, 28)
	SetKit.cyl(self, 0.4, radius + 0.3, 2.6, Vector3(0, height + 1.3, 0), band, Vector3.ZERO, 28)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(radius + 1.0, 7.0, 0)
	lamp.light_color = Color(1, 0.93, 0.8)
	lamp.light_energy = 2.2
	lamp.omni_range = 14.0
	add_child(lamp)
	SetKit.box(self, Vector3(0.5, 0.3, 0.5), Vector3(radius + 0.4, 7.3, 0), SetKit.mat(Color(1, 0.95, 0.8), 4.0))
	if pile:
		SetKit.cyl(self, 0.2, 2.6, 1.6, Vector3(radius + 1.5, 0.8, 0), SetKit.mat(Color(0.8, 0.72, 0.5)), Vector3.ZERO, 16)
