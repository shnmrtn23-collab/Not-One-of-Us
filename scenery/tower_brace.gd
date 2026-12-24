class_name TowerBrace
extends Node3D
## One rusty, glowing brace on the water tower. Takes one shot.

signal broken(by_player: int)

var glow_mat: StandardMaterial3D
var done := false
## Start un-shootable until the set piece's moment comes (set_armed(true)).
var start_armed := true
## Only shootable once the camera is this close (0 = always). Stops set
## pieces being triggered from across the map before their moment.
var arm_distance := 60.0
var _armed_by_range := true
var _mesh: MeshInstance3D
var _zone: HitZone
var _layer := 1


func _init() -> void:
	glow_mat = StandardMaterial3D.new()
	glow_mat.albedo_color = Color(0.95, 0.9, 0.8)
	glow_mat.emission_enabled = true
	glow_mat.emission = Color(1, 0.95, 0.85)


func _ready() -> void:
	add_to_group("practice_targets")
	_mesh = MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(0.9, 0.9, 0.25)
	_mesh.mesh = plate
	_mesh.material_override = glow_mat
	_mesh.rotation_degrees.z = 45.0
	add_child(_mesh)
	var zone := HitZone.new()
	zone.target = self
	zone.monitoring = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.3, 1.3, 0.6)
	cs.shape = shape
	zone.add_child(cs)
	add_child(zone)
	_zone = zone
	_layer = zone.collision_layer
	if not start_armed:
		set_armed(false)
	elif arm_distance > 0.0:
		_armed_by_range = false
		set_armed(false)


func _process(_delta: float) -> void:
	if done or not start_armed or arm_distance <= 0.0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var near := cam.global_position.distance_to(global_position) <= arm_distance
	if near != _armed_by_range:
		_armed_by_range = near
		set_armed(near)


## Shootable or not (a dim plate while it isn't).
func set_armed(on: bool) -> void:
	if done:
		return
	_zone.collision_layer = _layer if on else 0
	glow_mat.emission_energy_multiplier = 1.0 if on else 0.15
	if on:
		add_to_group("practice_targets")
	else:
		remove_from_group("practice_targets")


func aim_point() -> Vector3:
	return global_position


func receive_hit(_damage: float, player_id: int, _weak: bool, _pos: Vector3) -> bool:
	if done:
		return false
	done = true
	remove_from_group("practice_targets")
	for z in find_children("*", "HitZone", true, false):
		(z as HitZone).collision_layer = 0
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("ping", -2.0, "SFX", 0.2)
		sfx.play("hit", -6.0, "SFX", 0.1)
	Fx.burst(get_tree().current_scene, global_position, Fx.SPARK, 16, 6.0, 0.08, 0.5, 70.0, Vector3.UP, -12.0, true)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_mesh, "position", Vector3(randf_range(-0.5, 0.5), -2.5, 1.0), 0.6).set_ease(Tween.EASE_IN)
	tw.tween_property(_mesh, "rotation", Vector3(4, 2, 6), 0.6)
	tw.chain().tween_callback(func() -> void: visible = false)
	broken.emit(player_id)
	return true
