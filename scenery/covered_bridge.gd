class_name CoveredBridge
extends Node3D
## An old covered bridge across the creek (local X runs bank to bank). The
## boat passes underneath, through the dark under the floorboards.

@export var span := 22.0
@export var height := 5.0


func _ready() -> void:
	# Built 22 m long and 5 m up (art/blender/kit_landmarks.py), scaled to fit.
	var b := Kit.place("covered_bridge", self)
	b.scale = Vector3(span / 22.0, height / 5.0, 1.0)
	SetKit.label(self, "PRUITT'S CROSSING", Vector3(0, height + 3.0, 2.62), 0.012, Color(0.9, 0.9, 0.85), 110)
