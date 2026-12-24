class_name Biplane
extends Node3D
## Hatcher's old crop duster, seen from the front seat: the nose and
## propeller ahead, the lower wings out to the sides, the struts. Put it
## under the rail Runner so it flies with the camera. leave() parks it
## where it is (landed in the saucer's bay).

var _prop: Node3D
var _spin := 30.0
var parked := false


func _ready() -> void:
	var paint := SetKit.mat(Color(0.8, 0.8, 0.76))
	var dark := SetKit.mat(Color(0.14, 0.14, 0.15))
	var wing := SetKit.mat(Color(0.7, 0.7, 0.66))
	SetKit.box(self, Vector3(0.9, 0.6, 2.8), Vector3(0, -1.6, -2.8), paint)  # fuselage ahead
	SetKit.cyl(self, 0.45, 0.52, 0.6, Vector3(0, -1.5, -4.45), dark, Vector3(90, 0, 0), 14)  # cowling
	SetKit.box(self, Vector3(0.9, 0.05, 0.4), Vector3(0, -1.28, -1.35), dark)  # cockpit rim
	SetKit.box(self, Vector3(0.5, 0.25, 0.04), Vector3(0, -1.15, -1.6), SetKit.mat(Color(0.5, 0.55, 0.6)))  # windscreen
	for s in [-1.0, 1.0]:
		SetKit.box(self, Vector3(4.6, 0.1, 1.3), Vector3(s * 2.9, -1.95, -2.0), wing)
		SetKit.box(self, Vector3(0.07, 2.2, 0.07), Vector3(s * 3.6, -0.85, -1.8), dark)
		SetKit.box(self, Vector3(0.07, 2.2, 0.07), Vector3(s * 3.6, -0.85, -2.5), dark)
	_prop = Node3D.new()
	_prop.position = Vector3(0, -1.5, -4.8)
	add_child(_prop)
	SetKit.box(_prop, Vector3(0.16, 2.2, 0.05), Vector3.ZERO, dark)
	SetKit.cyl(_prop, 0.12, 0.2, 0.3, Vector3(0, 0, -0.1), paint, Vector3(90, 0, 0), 10)


func _process(delta: float) -> void:
	_prop.rotation.z += delta * _spin


## Park the plane where it sits (stays in the bay while we go on foot).
func leave() -> void:
	if parked:
		return
	parked = true
	var d := _director()
	var xf := global_transform
	get_parent().remove_child(self)
	(d if d else get_tree().current_scene).add_child(self)
	global_transform = xf
	var tw := create_tween()
	tw.tween_property(self, "_spin", 0.0, 2.0)


func _director() -> Node:
	var n := get_parent()
	while n and not (n is ReelDirector):
		n = n.get_parent()
	return n
