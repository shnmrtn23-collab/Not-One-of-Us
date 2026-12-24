class_name CoveredBridge
extends Node3D
## An old covered bridge across the creek (local X runs bank to bank). The
## boat passes underneath, through the dark under the floorboards.

@export var span := 22.0
@export var height := 5.0


func _ready() -> void:
	var wood := SetKit.mat(Color(0.42, 0.34, 0.28))
	var dark := SetKit.mat(Color(0.12, 0.1, 0.09))
	var roof := SetKit.mat(Color(0.25, 0.24, 0.24))
	SetKit.box(self, Vector3(span, 0.5, 5.0), Vector3(0, height, 0), dark)  # deck
	for s in [-1.0, 1.0]:
		SetKit.box(self, Vector3(span, 3.4, 0.2), Vector3(0, height + 1.95, s * 2.4), wood)
	for s in [-1.0, 1.0]:
		SetKit.box(self, Vector3(span + 0.8, 0.2, 3.2), Vector3(0, height + 4.0, s * 1.3), roof, Vector3(s * 32.0, 0, 0))
	for x in [-span / 2, span / 2]:
		SetKit.box(self, Vector3(1.4, height, 5.4), Vector3(x, height / 2, 0), SetKit.mat(Color(0.4, 0.38, 0.35)))
	for i in 5:
		SetKit.box(self, Vector3(0.25, height - 0.3, 0.25), Vector3(-span / 2 + 3 + i * (span - 6) / 4.0, (height - 0.3) / 2, 2.2), wood, Vector3(0, 0, 18 * (1 if i % 2 == 0 else -1)))
	SetKit.label(self, "PRUITT'S CROSSING", Vector3(0, height + 3.0, 2.55), 0.012, Color(0.9, 0.9, 0.85), 110)
