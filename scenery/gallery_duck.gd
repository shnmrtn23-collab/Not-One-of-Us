class_name GalleryDuck
extends Node3D
## A tin duck on the shooting-gallery rail. Ding! Down it goes.

signal knocked(by_player: int)

var down := false
var _pivot: Node3D


var _zone: HitZone


func _ready() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)
	var tin := SetKit.mat(Color(0.9, 0.88, 0.8))
	tin.metallic = 0.6
	SetKit.box(_pivot, Vector3(0.6, 0.38, 0.06), Vector3(0, 0.22, 0), tin)
	SetKit.box(_pivot, Vector3(0.24, 0.26, 0.06), Vector3(0.26, 0.5, 0), tin)
	SetKit.box(_pivot, Vector3(0.18, 0.06, 0.06), Vector3(0.45, 0.48, 0), SetKit.mat(Color(0.3, 0.3, 0.3)))
	var zone := HitZone.new()
	zone.target = self
	zone.monitoring = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.8, 0.8, 0.3)
	cs.shape = shape
	cs.position = Vector3(0.1, 0.35, 0)
	zone.add_child(cs)
	add_child(zone)
	_zone = zone
	set_armed(false)  # the gallery opens when the truck stops there


func set_armed(on: bool) -> void:
	if down:
		return
	_zone.collision_layer = 1 if on else 0
	if on:
		add_to_group("gallery_ducks")
	else:
		remove_from_group("gallery_ducks")


func aim_point() -> Vector3:
	return to_global(Vector3(0.1, 0.35, 0))


func receive_hit(_damage: float, player_id: int, _weak: bool, _pos: Vector3) -> bool:
	if down:
		return false
	down = true
	remove_from_group("gallery_ducks")
	for z in find_children("*", "HitZone", true, false):
		(z as HitZone).collision_layer = 0
	Sfx.play("ping", -3.0, "SFX", 0.15)
	var tw := create_tween()
	tw.tween_property(_pivot, "rotation_degrees:x", -95.0, 0.18).set_trans(Tween.TRANS_QUAD)
	var d := get_tree().current_scene
	if d is ReelDirector:
		d.score += 50
		d.hud.set_score(d.score)
		if not d.camera.is_position_behind(global_position):
			d.hud.popup_score("DING! +50", d.camera.unproject_position(aim_point()), Color(1, 0.95, 0.6))
	knocked.emit(player_id)
	return true
