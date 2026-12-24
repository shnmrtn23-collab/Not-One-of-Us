class_name TinCan
extends Node3D
## A shootable tin can. Pings and flies off the fence when hit.

signal knocked(can: TinCan, player_id: int)

var down := false
var _body: MeshInstance3D


func _ready() -> void:
	add_to_group("practice_targets")
	_body = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.11
	cyl.bottom_radius = 0.11
	cyl.height = 0.34
	_body.mesh = cyl
	var tin := StandardMaterial3D.new()
	tin.albedo_color = Color(0.85, 0.85, 0.82)
	tin.metallic = 0.6
	tin.roughness = 0.35
	_body.material_override = tin
	add_child(_body)
	var label := MeshInstance3D.new()
	var band := CylinderMesh.new()
	band.top_radius = 0.112
	band.bottom_radius = 0.112
	band.height = 0.18
	label.mesh = band
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.7, 0.15, 0.12)
	label.material_override = paper
	_body.add_child(label)

	var zone := HitZone.new()
	zone.target = self
	zone.monitoring = false
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.2  # a little generous: it's the tutorial
	shape.height = 0.45
	cs.shape = shape
	zone.add_child(cs)
	add_child(zone)


## Where a test bot (or aim assist) should aim.
func aim_point() -> Vector3:
	return global_position


func receive_hit(_damage: float, player_id: int, _weak: bool, _pos: Vector3) -> bool:
	if down:
		return false
	down = true
	remove_from_group("practice_targets")
	for z in find_children("*", "HitZone", true, false):
		(z as HitZone).collision_layer = 0
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("ping", -4.0, "SFX", 0.12)
	knocked.emit(self, player_id)
	var away := Vector3(randf_range(-1.0, 1.0), 0, -1.0).normalized()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position", position + away * 1.8 + Vector3(0, 0.9, 0), 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation", Vector3(randf_range(4, 9), randf_range(-3, 3), randf_range(4, 9)), 0.6)
	tw.chain().tween_property(self, "position:y", -0.5, 0.35).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void: visible = false)
	return true
