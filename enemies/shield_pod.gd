extends PodPerson
## Shield pod: a pod person hiding behind a car door (or a sign, or a blast
## door - whatever it pulled off). Shots just dent the door. Knock the door
## away with enough hits, or wait: it lowers the door to swing at you, and
## that's when the head is open.

const DOOR_HP := 5.0

var intro := ["DR. CROSS", "That one's using a car door as a shield! Wear it down - or wait for it to swing!"]
var door_hp := DOOR_HP
var _door: Node3D
var _door_zone: HitZone


class Door extends Node3D:
	var owner_pod: Node

	func receive_hit(damage: float, player_id: int, _weak: bool, pos: Vector3) -> bool:
		return owner_pod.hit_door(damage, player_id, pos)


func _build_body() -> void:
	super._build_body()
	var pivot := Door.new()
	pivot.owner_pod = self
	pivot.position = Vector3(0.35, 0.5, -0.45)
	add_child(pivot)
	_door = pivot
	var metal := _mat(Color(0.5, 0.5, 0.52))
	var glass := _mat(Color(0.25, 0.28, 0.32))
	var chrome := _mat(Color(0.85, 0.85, 0.85))
	var panel := BoxMesh.new()
	panel.size = Vector3(1.05, 1.0, 0.08)
	var pm := MeshInstance3D.new()
	pm.mesh = panel
	pm.material_override = metal
	pm.position = Vector3(-0.35, 0.5, 0)
	pivot.add_child(pm)
	var win := BoxMesh.new()
	win.size = Vector3(0.85, 0.55, 0.09)
	var wm := MeshInstance3D.new()
	wm.mesh = win
	wm.material_override = glass
	wm.position = Vector3(-0.35, 1.25, 0)
	pivot.add_child(wm)
	var handle := BoxMesh.new()
	handle.size = Vector3(0.18, 0.04, 0.05)
	var hm := MeshInstance3D.new()
	hm.mesh = handle
	hm.material_override = chrome
	hm.position = Vector3(-0.7, 0.8, -0.06)
	pivot.add_child(hm)
	_door_zone = HitZone.new()
	_door_zone.target = pivot
	_door_zone.monitoring = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.15, 1.7, 0.3)
	cs.shape = shape
	cs.position = Vector3(-0.35, 0.85, -0.05)
	_door_zone.add_child(cs)
	pivot.add_child(_door_zone)


func hit_door(damage: float, _player_id: int, pos: Vector3) -> bool:
	if _dead or _door == null or door_hp <= 0.0:
		return false
	door_hp -= damage
	_sfx("ping", -6.0)
	Fx.burst(get_parent(), pos if pos != Vector3.ZERO else _door.global_position, Fx.SPARK, 8, 5.0, 0.06, 0.3, 70.0, Vector3.UP, -10.0, true)
	if _telegraph_t >= 0.0:
		_telegraph_t = maxf(0.0, _telegraph_t - 0.3)
	if door_hp <= 0.0:
		_drop_door()
	return true


func _drop_door() -> void:
	_door_zone.collision_layer = 0
	_sfx("chain", -4.0)
	var d := _door
	_door = null
	var xf := d.global_transform
	remove_child(d)
	get_parent().add_child(d)
	d.global_transform = xf
	var tw := d.create_tween().set_parallel(true)
	tw.tween_property(d, "global_position", xf.origin + Vector3(randf_range(-0.6, 0.6), -0.5, 0.4), 0.4).set_ease(Tween.EASE_IN)
	tw.tween_property(d, "rotation", d.rotation + Vector3(-1.5, 0.4, 0.3), 0.4)
	tw.chain().tween_interval(3.0)
	tw.chain().tween_callback(d.queue_free)


func _process(delta: float) -> void:
	super._process(delta)
	if _dead or _door == null:
		return
	# Swings the door aside to attack: the head is open while it does.
	var k := telegraph_progress()
	var open := clampf((k - 0.3) * 2.5, 0.0, 1.0) if is_telegraphing() else 0.0
	_door.rotation.y = -open * 1.3
	_door_zone.collision_layer = 0 if open > 0.6 else 1


func _die(killer_id: int, weak_spot: bool) -> void:
	if _door:
		_drop_door()
	super._die(killer_id, weak_spot)
