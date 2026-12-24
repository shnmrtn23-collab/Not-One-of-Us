class_name Silo
extends Node3D
## A corrugated grain silo with a cone roof and a grain pile at its foot.

@export var radius := 4.0
@export var height := 16.0
@export var pile := true


func _ready() -> void:
	# The bin is a kit piece (art/blender/kit_farm.py), built 4 m x 16 m.
	var bin := Kit.place("silo", self)
	bin.scale = Vector3(radius / 4.0, height / 16.0, radius / 4.0)
	Kit.block(self, Vector3(0, height / 2.0, 0), Vector3(radius * 1.35, height - 0.5, radius * 1.35))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(radius + 1.0, 7.0, 0)
	lamp.light_color = Color(1, 0.93, 0.8)
	lamp.light_energy = 2.2
	lamp.omni_range = 14.0
	add_child(lamp)
	SetKit.box(self, Vector3(0.5, 0.3, 0.5), Vector3(radius + 0.4, 7.3, 0), SetKit.mat(Color(1, 0.95, 0.8), 4.0))
	if pile:
		SetKit.cyl(self, 0.2, 2.6, 1.6, Vector3(radius + 1.5, 0.8, 0), SetKit.mat(Color(0.8, 0.72, 0.5)), Vector3.ZERO, 16)
