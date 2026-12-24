class_name FairGate
extends Node3D
## The fairground entrance arch over the road. Faces +Z.

@export var title := "COTTON COUNTY FAIR"


func _ready() -> void:
	var white := SetKit.mat(Color(0.88, 0.87, 0.84))
	var dark := SetKit.mat(Color(0.2, 0.2, 0.22))
	var bulb := SetKit.mat(Color(1, 0.96, 0.82), 5.0)
	for x in [-7.0, 7.0]:
		SetKit.box(self, Vector3(1.2, 9, 1.2), Vector3(x, 4.5, 0), white)
		SetKit.cyl(self, 0.05, 0.9, 1.6, Vector3(x, 9.8, 0), dark, Vector3.ZERO, 4)
	SetKit.box(self, Vector3(15.5, 2.2, 0.5), Vector3(0, 7.6, 0), dark)
	SetKit.label(self, title, Vector3(0, 7.6, 0.28), 0.016, Color(1, 1, 0.92), 110, true)
	var dot := SphereMesh.new()
	dot.radius = 0.1
	dot.height = 0.2
	for i in 31:
		SetKit.mesh(self, dot, Vector3(-7.5 + i * 0.5, 8.8, 0.3), bulb)
		SetKit.mesh(self, dot, Vector3(-7.5 + i * 0.5, 6.4, 0.3), bulb)
