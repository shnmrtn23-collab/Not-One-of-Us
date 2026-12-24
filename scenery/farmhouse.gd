class_name Farmhouse
extends Node3D
## Gus's farmhouse: two stories, a porch with a light, lit windows.
## The front (porch) faces local +Z.

@export var lit := true


func _ready() -> void:
	var wall := SetKit.mat(Color(0.86, 0.84, 0.78))
	var roof := SetKit.mat(Color(0.2, 0.2, 0.22))
	var trim := SetKit.mat(Color(0.35, 0.33, 0.3))
	var win := SetKit.mat(Color(1, 0.96, 0.82), 2.5 if lit else 0.0)
	SetKit.box(self, Vector3(10, 7, 8), Vector3(0, 3.5, 0), wall)
	for s in [-1.0, 1.0]:
		SetKit.box(self, Vector3(10.6, 0.3, 5.6), Vector3(0, 8.3, s * 2.1), roof, Vector3(s * 36.0, 0, 0))
	SetKit.box(self, Vector3(1.0, 3, 1.0), Vector3(3, 9.5, 0), trim)  # chimney
	SetKit.box(self, Vector3(10.4, 0.3, 3.0), Vector3(0, 0.3, 5.5), trim)  # porch floor
	SetKit.box(self, Vector3(10.4, 0.2, 3.2), Vector3(0, 3.2, 5.6), roof)  # porch roof
	for x in [-5.0, -1.6, 1.6, 5.0]:
		SetKit.box(self, Vector3(0.18, 3.0, 0.18), Vector3(x, 1.7, 6.9), trim)
	SetKit.box(self, Vector3(1.2, 2.2, 0.1), Vector3(0, 1.4, 4.02), trim)  # door
	for p in [Vector3(-3, 1.8, 4.02), Vector3(3, 1.8, 4.02), Vector3(-3, 5.2, 4.02), Vector3(3, 5.2, 4.02), Vector3(0, 5.2, 4.02)]:
		SetKit.box(self, Vector3(1.3, 1.4, 0.08), p, win)
	if lit:
		var l := OmniLight3D.new()
		l.position = Vector3(0, 2.8, 6)
		l.light_energy = 2.0
		l.omni_range = 12.0
		l.light_color = Color(1, 0.95, 0.8)
		add_child(l)
