class_name Roadside
extends Node3D
## Things along a country highway, by `kind`: "pole" (telephone pole),
## "billboard" (with `text`), "sign" (a small route sign with `text`).

@export var kind := "pole"
@export var text := ""


func _ready() -> void:
	match kind:
		"pole":
			Kit.place("telephone_pole", self)
		"billboard":
			Kit.place("billboard", self)
			SetKit.label(self, text, Vector3(0, 5.6, 0.12), 0.011, Color(0.08, 0.08, 0.08), 110)
		"sign":
			Kit.place("road_sign", self)
			SetKit.label(self, text, Vector3(0, 2.6, 0.05), 0.006, Color(0.06, 0.06, 0.06), 96)
