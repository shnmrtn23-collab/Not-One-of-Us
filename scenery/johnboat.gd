class_name Johnboat
extends Node3D
## Old man Pruitt's johnboat with its outboard, seen from the middle seat:
## the blunt bow ahead and the gunwales either side. Put it under the rail
## Runner. Kicks up spray when the current runs fast.

var _t := 0.0
var _spray_t := 0.0
var _last := Vector3.ZERO


func _ready() -> void:
	var tin := SetKit.mat(Color(0.55, 0.56, 0.54))
	var dark := SetKit.mat(Color(0.2, 0.2, 0.2))
	var wood := SetKit.mat(Color(0.4, 0.33, 0.25))
	SetKit.box(self, Vector3(1.6, 0.1, 3.2), Vector3(0, -1.35, -1.2), tin)  # floor
	for s in [-1.0, 1.0]:
		SetKit.box(self, Vector3(0.08, 0.5, 3.4), Vector3(s * 0.8, -1.1, -1.2), tin)  # sides
		SetKit.box(self, Vector3(0.12, 0.06, 3.4), Vector3(s * 0.8, -0.83, -1.2), dark)  # gunwale rail
	SetKit.box(self, Vector3(1.6, 0.4, 0.08), Vector3(0, -1.0, -2.95), tin, Vector3(-35, 0, 0))  # blunt bow
	SetKit.box(self, Vector3(1.5, 0.08, 0.35), Vector3(0, -1.0, -1.9), wood)  # bow seat
	SetKit.box(self, Vector3(0.5, 0.12, 0.05), Vector3(0, -0.85, -2.98), dark)


func _process(delta: float) -> void:
	_t += delta
	rotation.z = sin(_t * 1.7) * 0.025
	rotation.x = sin(_t * 1.1) * 0.015
	var speed := global_position.distance_to(_last) / maxf(delta, 0.001)
	_last = global_position
	_spray_t -= delta
	if speed > 8.0 and _spray_t <= 0.0:
		_spray_t = 0.08
		var fwd := -global_basis.z
		for s in [-1.0, 1.0]:
			Fx.puff(get_tree().current_scene, global_position + fwd * 2.6 + global_basis.x * s * 0.9 + Vector3.DOWN * 1.5, Color(0.85, 0.88, 0.9, 0.6), 0.6, 0.4)
