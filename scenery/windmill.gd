class_name Windmill
extends Node3D
## A farm windmill on a lattice tower, blades turning in the night wind.

@export var height := 11.0
var _rotor: Node3D


func _ready() -> void:
	# Tower and wheel are kit pieces (art/blender/kit_farm.py), built 11 m tall.
	var tower := Kit.place("windmill_tower", self)
	tower.scale.y = height / 11.0
	_rotor = Node3D.new()
	_rotor.position = Vector3(0, height + 0.3, 0.6)
	add_child(_rotor)
	Kit.place("windmill_rotor", _rotor)


func _process(delta: float) -> void:
	_rotor.rotation.z += delta * 1.4
