class_name Depot
extends Node3D
## The Cotton Hollow train depot: station house, platform, tracks and a
## boxcar the weevils pour out of. The platform edge faces local +Z.

var _door: Node3D


func _ready() -> void:
	var wood := SetKit.mat(Color(0.55, 0.5, 0.44))
	var trim := SetKit.mat(Color(0.2, 0.2, 0.2))
	var roof := SetKit.mat(Color(0.3, 0.3, 0.32))
	var glass := SetKit.mat(Color(1, 0.93, 0.72), 1.3)
	# Platform.
	SetKit.box(self, Vector3(34, 0.3, 6), Vector3(0, 0.15, -3), SetKit.mat(Color(0.48, 0.47, 0.45)))
	# Station house.
	SetKit.box(self, Vector3(12, 4.5, 6), Vector3(-6, 3.25, -9), wood)
	SetKit.box(self, Vector3(13.5, 0.4, 8.5), Vector3(-6, 5.7, -8), roof, Vector3(8, 0, 0))
	for x in [-10.0, -7.0, -2.0]:
		SetKit.box(self, Vector3(1.4, 1.6, 0.1), Vector3(x, 3.2, -5.95), glass)
	SetKit.box(self, Vector3(7, 1.0, 0.15), Vector3(-6, 6.4, -4.6), SetKit.mat(Color(0.92, 0.9, 0.84)))
	SetKit.label(self, "COTTON HOLLOW", Vector3(-6, 6.4, -4.5), 0.009, Color(0.08, 0.08, 0.08), 110)
	# Tracks behind the platform, and a boxcar with its door rolled open.
	for z in [-13.3, -14.7]:
		SetKit.box(self, Vector3(80, 0.15, 0.12), Vector3(0, 0.15, z), trim)
	for i in 27:
		SetKit.box(self, Vector3(0.3, 0.1, 2.4), Vector3(-39 + i * 3, 0.05, -14), SetKit.mat(Color(0.3, 0.25, 0.2)))
	var car := Node3D.new()
	car.position = Vector3(10, 0, -14)
	add_child(car)
	SetKit.box(car, Vector3(14, 3.8, 3.2), Vector3(0, 2.8, 0), SetKit.mat(Color(0.35, 0.3, 0.27)))
	SetKit.box(car, Vector3(3.0, 3.0, 0.1), Vector3(0, 2.6, 1.62), SetKit.mat(Color(0.03, 0.03, 0.03)))
	SetKit.label(car, "SOUTHERN\nCOTTON LINE", Vector3(-4.2, 3.0, 1.63), 0.008, Color(0.85, 0.85, 0.8), 96)
	for x in [-5.0, 5.0]:
		for z in [-1.2, 1.2]:
			SetKit.cyl(car, 0.45, 0.45, 0.2, Vector3(x, 0.45, z), trim, Vector3(90, 0, 0), 12)
	var l := OmniLight3D.new()
	l.position = Vector3(-6, 4.5, -2)
	l.light_energy = 2.4
	l.omni_range = 16.0
	l.light_color = Color(1, 0.9, 0.75)
	add_child(l)
