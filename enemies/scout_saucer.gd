class_name ScoutSaucer
extends EnemyBase
## A little scout saucer from the mothership. It swoops in, keeps pace in
## front of you (on foot or flying), charges the glow under its belly and
## zaps. The dome on top is the weak spot.

const DOME_POS := Vector3(0, 0.45, 0)

@export var hover := 1.2       ## height above the camera it sits at
@export var follow := 6.0      ## how tightly it keeps pace (higher = tighter)

var _belly: StandardMaterial3D
var _rim: StandardMaterial3D
var _height := 0.0
var _bob := 0.0


func _build_body() -> void:
	var hull := _mat(Color(0.72, 0.73, 0.78))
	var dark := _mat(Color(0.2, 0.2, 0.24))
	var dome := _mat(Color(0.85, 0.9, 1.0), true)
	dome.emission_energy_multiplier = 0.6
	_rim = _mat(Color(1, 1, 0.92), true)
	_belly = _mat(Color(1, 1, 0.95), true)
	_belly.emission_energy_multiplier = 0.2
	var top := CylinderMesh.new()
	top.top_radius = 0.7
	top.bottom_radius = 1.5
	top.height = 0.35
	_add_mesh(top, hull, Vector3(0, 0.12, 0))
	var bottom := CylinderMesh.new()
	bottom.top_radius = 1.5
	bottom.bottom_radius = 0.6
	bottom.height = 0.3
	_add_mesh(bottom, dark, Vector3(0, -0.2, 0))
	var d := SphereMesh.new()
	d.radius = 0.5
	d.height = 0.7
	_add_mesh(d, dome, DOME_POS)
	var bulb := SphereMesh.new()
	bulb.radius = 0.08
	bulb.height = 0.16
	for i in 8:
		var a := TAU * i / 8.0
		_add_mesh(bulb, _rim, Vector3(cos(a) * 1.45, 0.0, sin(a) * 1.45))
	var glow := CylinderMesh.new()
	glow.top_radius = 0.5
	glow.bottom_radius = 0.5
	glow.height = 0.06
	_add_mesh(glow, _belly, Vector3(0, -0.37, 0))
	var body := CylinderShape3D.new()
	body.radius = 1.5
	body.height = 0.6
	_add_zone(body, Vector3.ZERO, 1.0)
	var dz := SphereShape3D.new()
	dz.radius = 0.6
	_add_zone(dz, DOME_POS, 3.0, true)


func ring_offset() -> Vector3:
	return DOME_POS


func aim_point() -> Vector3:
	return to_global(DOME_POS)


func _on_spawned() -> void:
	_height = hover + randf_range(-0.8, 1.6)
	_bob = randf() * TAU
	_rising = false
	_hidden = false
	scale = _base_scale * 0.05
	var tw := create_tween()
	tw.tween_property(self, "scale", _base_scale, 0.35).set_trans(Tween.TRANS_BACK)
	_sfx("buzz", -10.0)


func _process(delta: float) -> void:
	if _dead or not active or target == null:
		return
	delta *= time_mult
	_bob += delta
	var fwd := -target.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3.FORWARD
	var right := Vector3(-fwd.z, 0, fwd.x)
	var goal := target.global_position + fwd * stop_distance + right * _lane + Vector3.UP * (_height + sin(_bob * 1.7) * 0.4)
	global_position = global_position.lerp(goal, 1.0 - exp(-delta * follow))
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() > 0.05:
		look_at(global_position + to, Vector3.UP)
	rotation.z = sin(_bob * 2.0) * 0.12
	_rim.emission_energy_multiplier = 3.0 + 2.0 * sin(_bob * 8.0)
	var k := telegraph_progress()
	_belly.emission_energy_multiplier = 0.2 + 6.0 * k
	if global_position.distance_to(target.global_position) > despawn_distance:
		remove_from_group("enemies")
		_dead = true
		queue_free()
		return
	if _telegraph_t < 0.0:
		if global_position.distance_to(goal) < 4.0:
			_telegraph_t = 0.0
	else:
		_advance_telegraph(delta)


func _lands_attack() -> bool:
	_sfx("zap", -2.0)
	var from := to_global(Vector3(0, -0.4, 0))
	var to := target.global_position + Vector3(0, -0.3, 0)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.07
	cyl.bottom_radius = 0.07
	cyl.height = from.distance_to(to)
	beam.mesh = cyl
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 0.95)
	beam.material_override = m
	get_parent().add_child(beam)
	beam.global_position = (from + to) * 0.5
	beam.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT)
	beam.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	var tw := beam.create_tween()
	tw.tween_property(beam, "scale", Vector3(0.1, 1, 0.1), 0.25)
	tw.tween_callback(beam.queue_free)
	return true


func _after_attack() -> void:
	# Jink sideways after a shot.
	_lane = clampf(_lane + randf_range(-3.0, 3.0), -lane_spread, lane_spread)


func _die(killer_id: int, weak_spot: bool) -> void:
	_dead = true
	remove_from_group("enemies")
	_set_zones(false)
	_sfx("boom", -6.0)
	died.emit(self, killer_id, weak_spot)
	Fx.burst(get_parent(), global_position, Fx.SPARK, 24, 9.0, 0.1, 0.6, 180.0, Vector3.UP, -10.0, true)
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + Vector3(randf_range(-2, 2), -8.0, 0), 0.8).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "rotation_degrees", Vector3(randf_range(-90, 90), 360, 60), 0.8)
	tw.tween_callback(queue_free)
