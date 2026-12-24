class_name MeteorSky
extends Node3D
## A meteor shower: streaks of light across the sky around the camera.
## Purely for show. `rate` is streaks per second.

@export var rate := 1.6
@export var height := 55.0

var _t := 0.0
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = SetKit.mat(Color(1, 1, 0.9), 6.0)
	_mat.disable_fog = true


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or rate <= 0.0:
		return
	_t = randf_range(0.4, 1.6) / rate
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var fwd := -cam.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := Vector3(-fwd.z, 0, fwd.x)
	var from := cam.global_position + fwd * randf_range(60, 140) + right * randf_range(-90, 60) + Vector3.UP * randf_range(height - 10, height + 15)
	var to := from + right * randf_range(30, 70) + Vector3.DOWN * randf_range(20, 40) + fwd * randf_range(-10, 20)
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.3, 0.3, randf_range(7.0, 12.0))
	m.mesh = b
	m.material_override = _mat
	add_child(m)
	m.look_at_from_position(from, to, Vector3.UP)
	var tw := m.create_tween()
	tw.tween_property(m, "global_position", to, randf_range(0.7, 1.3))
	tw.tween_callback(m.queue_free)
