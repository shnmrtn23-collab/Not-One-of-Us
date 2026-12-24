class_name Windmill
extends Node3D
## A farm windmill on a lattice tower, blades turning in the night wind.

@export var height := 11.0
var _rotor: Node3D


func _ready() -> void:
	var iron := SetKit.mat(Color(0.3, 0.3, 0.32))
	var blade := SetKit.mat(Color(0.75, 0.75, 0.72))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			SetKit.box(self, Vector3(0.15, height, 0.15), Vector3(x * 0.9, height / 2, z * 0.9), iron, Vector3(-z * 4.5, 0, x * 4.5))
	for i in 4:
		SetKit.box(self, Vector3(1.9 - i * 0.3, 0.1, 0.1), Vector3(0, 2.0 + i * 2.5, 0.9 - i * 0.18), iron)
	_rotor = Node3D.new()
	_rotor.position = Vector3(0, height + 0.3, 0.6)
	add_child(_rotor)
	for i in 12:
		var arm := SetKit.box(_rotor, Vector3(0.45, 2.4, 0.05), Vector3.ZERO, blade)
		arm.rotation.z = TAU * i / 12.0
		arm.position = Vector3(-sin(arm.rotation.z) * 1.5, cos(arm.rotation.z) * 1.5, 0)
	SetKit.box(self, Vector3(0.2, 0.9, 2.8), Vector3(0, height + 0.3, -1.4), blade)  # tail vane


func _process(delta: float) -> void:
	_rotor.rotation.z += delta * 1.4
