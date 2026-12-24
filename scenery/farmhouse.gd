class_name Farmhouse
extends Node3D
## Gus's farmhouse: two clapboard stories from the Cotton Hollow kit, a porch
## with a light, lit windows, a chimney. The front (porch) faces local +Z.

@export var lit := true


func _ready() -> void:
	var b := KitBuilding.new()
	b.name = "House"
	b.style = "house"
	b.modules = 3
	b.floors = 2
	b.porch = true
	b.lit = lit
	b.colors = {"Siding": Color(0.86, 0.84, 0.78), "Shutter": Color(0.16, 0.18, 0.17)}
	# 10 m wide, 7 m to the eaves, 8 m deep, as the levels were laid out.
	b.scale = Vector3(10.0 / 12.0, 1.0, 1.0)
	b.position = Vector3(0, 0, 4.0)
	add_child(b)
	SetKit.box(self, Vector3(1.0, 3.2, 1.0), Vector3(3, 9.4, 0), SetKit.mat(Color(0.35, 0.3, 0.28)))  # chimney
	if lit:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 2.8, 6.5)
		l.light_energy = 2.0
		l.omni_range = 12.0
		l.light_color = Color(1, 0.95, 0.8)
		add_child(l)
