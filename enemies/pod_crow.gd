class_name PodCrow
extends ScoutSaucer
## Pod crows: a flock that roosted in the wrong field. Small, quick, one hit
## each; they flap in close and dive at you. The glowing head is the target.

const HEAD := Vector3(0, 0.12, -0.32)

var intro := ["GUS", "Crows! Pod crows! Shoot 'em out of the air!"]
var _wings: Array[Node3D] = []
var _eye: StandardMaterial3D


func _build_body() -> void:
	var black := _mat(Color(0.12, 0.12, 0.13))
	var beak := _mat(Color(0.55, 0.55, 0.5))
	_eye = _mat(Color(0.9, 1.0, 0.85), true)
	_eye.emission_energy_multiplier = 1.0
	_belly = _eye  # ScoutSaucer drives these two from the telegraph
	_rim = _mat(Color(0.2, 0.2, 0.2))
	var body := SphereMesh.new()
	body.radius = 0.18
	body.height = 0.36
	_add_mesh(body, black, Vector3.ZERO, Vector3(1.0, 0.9, 1.7))
	_add_mesh(body, black, HEAD, Vector3(0.75, 0.75, 0.75))
	var bk := BoxMesh.new()
	bk.size = Vector3(0.06, 0.05, 0.18)
	_add_mesh(bk, beak, HEAD + Vector3(0, -0.02, -0.15))
	var e := SphereMesh.new()
	e.radius = 0.03
	e.height = 0.06
	for x in [-0.07, 0.07]:
		_add_mesh(e, _eye, HEAD + Vector3(x, 0.04, -0.08))
	var tail := BoxMesh.new()
	tail.size = Vector3(0.22, 0.03, 0.25)
	_add_mesh(tail, black, Vector3(0, 0.02, 0.38))
	for s in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(s * 0.12, 0.05, 0)
		add_child(hinge)
		var w := BoxMesh.new()
		w.size = Vector3(0.6, 0.03, 0.3)
		var wm := MeshInstance3D.new()
		wm.mesh = w
		wm.material_override = black
		wm.position = Vector3(s * 0.3, 0, 0)
		hinge.add_child(wm)
		_wings.append(hinge)
	var bs := SphereShape3D.new()
	bs.radius = 0.45
	_add_zone(bs, Vector3.ZERO, 1.0)
	var hs := SphereShape3D.new()
	hs.radius = 0.2
	_add_zone(hs, HEAD, 2.0, true)


func ring_offset() -> Vector3:
	return HEAD


func aim_point() -> Vector3:
	return to_global(HEAD)


func _on_spawned() -> void:
	super._on_spawned()
	_height = hover + randf_range(-0.6, 1.4)


func _process(delta: float) -> void:
	super._process(delta)
	if _dead:
		return
	for i in _wings.size():
		_wings[i].rotation.z = sin(_bob * 22.0) * 0.8 * (1.0 if i == 0 else -1.0)


## A dive: swoop at the camera, then back to the flock.
func _lands_attack() -> bool:
	_sfx("chitter", -2.0)
	var start := global_position
	var tw := create_tween()
	tw.tween_property(self, "global_position", target.global_position + (start - target.global_position).normalized() * 1.2, 0.15)
	tw.tween_property(self, "global_position", start, 0.3)
	return true


func _die(killer_id: int, weak_spot: bool) -> void:
	_dead = true
	remove_from_group("enemies")
	_set_zones(false)
	died.emit(self, killer_id, weak_spot)
	_sfx("squelch", -8.0)
	Fx.burst(get_parent(), global_position, Color(0.15, 0.15, 0.15), 14, 4.0, 0.08, 0.7, 120.0, Vector3.DOWN, -4.0)
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + Vector3(0, -4.0, 0), 0.6).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "rotation_degrees:z", 200.0, 0.6)
	tw.tween_callback(queue_free)
