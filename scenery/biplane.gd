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
	var paint := {"Paint": Color(0.8, 0.8, 0.76)}
	Kit.place("biplane_view", self, Vector3.ZERO, 0.0, paint)
	_prop = Node3D.new()
	_prop.position = Vector3(0, -1.5, -4.8)
	add_child(_prop)
	Kit.place("biplane_prop", _prop, Vector3.ZERO, 0.0, paint)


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
