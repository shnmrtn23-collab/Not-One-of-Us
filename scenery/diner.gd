class_name Diner
extends Node3D
## Mabel's chrome diner. Front (windows and door) faces local +Z.
## The townsfolk come out of the door (DoorPoint marker).

var door_point: Marker3D


func _ready() -> void:
	var chrome := SetKit.mat(Color(0.85, 0.86, 0.88))
	chrome.metallic = 0.8
	chrome.roughness = 0.25
	var stripe := SetKit.mat(Color(0.25, 0.25, 0.28))
	var glass := SetKit.mat(Color(1.0, 0.95, 0.75), 1.6)
	var roof := SetKit.mat(Color(0.4, 0.4, 0.42))
	# Long rounded body.
	SetKit.box(self, Vector3(16, 4.2, 7), Vector3(0, 2.3, -3.5), chrome)
	SetKit.cyl(self, 3.6, 3.6, 16, Vector3(0, 4.2, -3.5), roof, Vector3(0, 0, 90), 24)
	SetKit.box(self, Vector3(16.2, 0.5, 7.2), Vector3(0, 0.25, -3.5), stripe)
	SetKit.box(self, Vector3(16.2, 0.35, 0.2), Vector3(0, 1.0, 0.02), stripe)
	# Band of lit windows, and the door in a vestibule.
	for i in 7:
		var x := -6.6 + i * 2.2
		if absf(x - 0.0) < 1.5:
			continue
		SetKit.box(self, Vector3(1.8, 1.4, 0.1), Vector3(x, 2.4, 0.05), glass)
	SetKit.box(self, Vector3(2.6, 3.6, 2.0), Vector3(0, 1.8, 0.9), chrome)
	SetKit.box(self, Vector3(1.3, 2.4, 0.1), Vector3(0, 1.2, 1.92), SetKit.mat(Color(0.95, 0.9, 0.7), 1.0))
	# Rooftop sign.
	SetKit.box(self, Vector3(8, 1.5, 0.3), Vector3(0, 7.6, -2.0), stripe)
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
	SetKit.box(self, Vector3(16, 0.18, 3.4), Vector3(0, 0.09, 1.7), SetKit.mat(Color(0.5, 0.5, 0.5)))
