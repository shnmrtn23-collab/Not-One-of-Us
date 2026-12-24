class_name StringLights
extends Node3D
## Festoon bulbs strung between two poles (local -X to +X), sagging.

@export var span := 14.0
@export var height := 5.5


func _ready() -> void:
	var pole := SetKit.mat(Color(0.25, 0.22, 0.2))
	var bulb := SetKit.mat(Color(1, 0.96, 0.82), 4.5)
	for x in [-span / 2, span / 2]:
		SetKit.cyl(self, 0.08, 0.1, height + 0.4, Vector3(x, (height + 0.4) / 2, 0), pole, Vector3.ZERO, 6)
	var dot := SphereMesh.new()
	dot.radius = 0.08
	dot.height = 0.16
	var n := int(span / 0.7)
	for i in n + 1:
		var t := float(i) / n
		var x := -span / 2 + t * span
		var y := height - sin(t * PI) * 1.1
		SetKit.mesh(self, dot, Vector3(x, y, 0), bulb)
