class_name CoasterStation
extends Node3D
## The Thunderbolt's loading platform with a roof and a big sign. Faces +Z.

func _ready() -> void:
	var wood := SetKit.mat(Color(0.55, 0.5, 0.45))
	var white := SetKit.mat(Color(0.9, 0.88, 0.84))
	var dark := SetKit.mat(Color(0.18, 0.18, 0.2))
	var bulb := SetKit.mat(Color(1, 0.95, 0.8), 4.5)
	SetKit.box(self, Vector3(6, 0.6, 24), Vector3(-4.5, 0.3, -6), wood)
	for z in [-16.0, -6.0, 4.0]:
		for x in [-7.0, -2.0]:
			SetKit.box(self, Vector3(0.3, 4.5, 0.3), Vector3(x, 2.25, z), white)
	SetKit.box(self, Vector3(9, 0.3, 24), Vector3(-4.5, 4.6, -6), dark)
	SetKit.box(self, Vector3(9, 2.2, 0.3), Vector3(-2.5, 6.2, 6.2), white)
	SetKit.label(self, "THE THUNDERBOLT", Vector3(-2.5, 6.2, 6.4), 0.013, Color(0.08, 0.08, 0.08), 110)
	var dot := SphereMesh.new()
	dot.radius = 0.1
	dot.height = 0.2
	for i in 19:
		SetKit.mesh(self, dot, Vector3(-7 + i * 0.5, 7.4, 6.4), bulb)
	var l := OmniLight3D.new()
	l.position = Vector3(-3, 4, 0)
	l.light_energy = 2.0
	l.omni_range = 14.0
	add_child(l)
