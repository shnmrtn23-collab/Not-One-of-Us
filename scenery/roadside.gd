class_name Roadside
extends Node3D
## Things along a country highway, by `kind`: "pole" (telephone pole),
## "billboard" (with `text`), "sign" (a small route sign with `text`).

@export var kind := "pole"
@export var text := ""


func _ready() -> void:
	var wood := SetKit.mat(Color(0.32, 0.27, 0.22))
	var white := SetKit.mat(Color(0.88, 0.86, 0.8))
	match kind:
		"pole":
			SetKit.cyl(self, 0.14, 0.18, 9.0, Vector3(0, 4.5, 0), wood, Vector3.ZERO, 8)
			SetKit.box(self, Vector3(2.4, 0.15, 0.15), Vector3(0, 8.4, 0), wood)
		"billboard":
			for x in [-3.0, 3.0]:
				SetKit.box(self, Vector3(0.3, 6, 0.3), Vector3(x, 3, 0), wood)
			SetKit.box(self, Vector3(9, 3.6, 0.2), Vector3(0, 5.6, 0), white)
			SetKit.label(self, text, Vector3(0, 5.6, 0.12), 0.011, Color(0.08, 0.08, 0.08), 110)
		"sign":
			SetKit.box(self, Vector3(0.12, 2.4, 0.12), Vector3(0, 1.2, 0), wood)
			SetKit.box(self, Vector3(1.4, 1.0, 0.08), Vector3(0, 2.6, 0), white)
			SetKit.label(self, text, Vector3(0, 2.6, 0.05), 0.006, Color(0.06, 0.06, 0.06), 96)
