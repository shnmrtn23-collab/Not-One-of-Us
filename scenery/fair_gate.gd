class_name FairGate
extends Node3D
## The fairground entrance arch over the road. Faces +Z.

@export var title := "COTTON COUNTY FAIR"


func _ready() -> void:
	Kit.place("fair_gate_body", self)  # art/blender/kit_fair.py
	SetKit.label(self, title, Vector3(0, 7.6, 0.28), 0.016, Color(1, 1, 0.92), 110, true)
