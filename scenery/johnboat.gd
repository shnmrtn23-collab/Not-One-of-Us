class_name Johnboat
extends Node3D
## Old man Pruitt's johnboat with its outboard, seen from the middle seat:
## the blunt bow ahead and the gunwales either side. Put it under the rail
## Runner. Kicks up spray when the current runs fast.

var _t := 0.0
var _spray_t := 0.0
var _last := Vector3.ZERO


func _ready() -> void:
	Kit.place("johnboat_view", self)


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
