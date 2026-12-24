extends EnemyBase
## Seed pod: a man-sized husk lying in the furrow. As the truck gets close it
## splits open and the thing inside lunges up - a pale, faceless sprout with
## a glowing core - snaps at you, then sinks back into the husk and seals.
## One shot to the core kills it, but it's only exposed briefly.

const HEAD_POS := Vector3(0, 0.95, -0.25)

## Bursts up when the camera comes this close (and it's in front).
@export var emerge_range := 17.0
## Underground time between attacks.
@export var resurface_delay := 1.3
@export var dive_time := 0.25

var _surface_y := 0.0
var _can_emerge_at := 0.0
var _mound: Node3D
var _halves: Array[Node3D] = []


func _build_body() -> void:
	var pale := _mat(Color(0.78, 0.8, 0.74))
	var vein := _mat(Color(0.5, 0.55, 0.45))
	var core := _mat(Color(0.85, 1.0, 0.75), true)
	core.emission_energy_multiplier = 3.0

	# The sprout: a thick pale stalk, a blind bulb of a head and tendrils.
	var stalk := CapsuleMesh.new()
	stalk.radius = 0.32
	stalk.height = 1.6
	_add_mesh(stalk, pale, Vector3(0, 0.35, 0.1))
	var head := SphereMesh.new()
	head.radius = 0.4
	head.height = 0.8
	_add_mesh(head, pale, HEAD_POS)
	var glow := SphereMesh.new()
	glow.radius = 0.2
	glow.height = 0.4
	_add_mesh(glow, core, HEAD_POS + Vector3(0, 0, -0.28))
	var tendril := CylinderMesh.new()
	tendril.top_radius = 0.02
	tendril.bottom_radius = 0.08
	tendril.height = 1.0
	for i in 5:
		var a := -0.9 + i * 0.45
		_add_mesh(tendril, vein, HEAD_POS + Vector3(sin(a) * 0.35, -0.1, -0.3), Vector3.ONE, Vector3(-60, rad_to_deg(a) * 0.6, rad_to_deg(a) * 0.4))

	var head_shape := SphereShape3D.new()
	head_shape.radius = 0.55
	_add_zone(head_shape, HEAD_POS, 1.0, true)
	var body_shape := CapsuleShape3D.new()
	body_shape.radius = 0.45
	body_shape.height = 1.4
	_add_zone(body_shape, Vector3(0, 0.2, 0.1))

	# The husk it grew in: stays in the furrow, splits open and seals again.
	_mound = Node3D.new()
	_mound.top_level = true
	add_child(_mound)
	var husk := StandardMaterial3D.new()
	husk.albedo_color = Color(0.5, 0.52, 0.42)
	var seam := StandardMaterial3D.new()
	seam.albedo_color = Color(0.85, 1.0, 0.75)
	seam.emission_enabled = true
	seam.emission = Color(0.85, 1.0, 0.75)
	seam.emission_energy_multiplier = 1.5
	for s in [-1.0, 1.0]:
		var h := Node3D.new()
		h.position = Vector3(s * 0.05, 0, 0)
		_mound.add_child(h)
		var half := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.6
		sm.height = 1.2
		sm.is_hemisphere = true
		half.mesh = sm
		half.material_override = husk
		half.scale = Vector3(1.0, 0.8, 1.7)
		half.rotation_degrees = Vector3(0, 0, -90.0 * s)
		h.add_child(half)
		_halves.append(h)
	var line := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(0.06, 0.06, 1.9)
	line.mesh = lb
	line.material_override = seam
	line.position = Vector3(0, 0.55, 0)
	_mound.add_child(line)


func ring_offset() -> Vector3:
	return HEAD_POS


func aim_point() -> Vector3:
	return to_global(HEAD_POS)


func _on_spawned() -> void:
	_surface_y = position.y
	_mound.global_position = global_position + Vector3(0, 0.05, 0)
	_mound.rotation.y = randf() * TAU
	position.y = _surface_y - 2.2
	_hidden = true
	_rising = false
	_set_zones(false)


func _process(delta: float) -> void:
	super._process(delta)
	if _mound and is_instance_valid(_mound) and not _dead:
		_process_husk()
	if _dead or not active or target == null or not _hidden or _rising:
		return
	if Time.get_ticks_msec() / 1000.0 < _can_emerge_at:
		return
	var rel := global_position - target.global_position
	rel.y = 0.0
	var in_front := rel.dot(-target.global_basis.z) > 1.5
	if in_front and rel.length() <= emerge_range:
		_emerge()


func _process_husk() -> void:
	var open := 0.0 if _hidden else 1.0
	for i in _halves.size():
		var s := -1.0 if i == 0 else 1.0
		_halves[i].rotation.z = lerp_angle(_halves[i].rotation.z, s * open * 1.2, 0.25)


func _emerge() -> void:
	_hidden = false
	_set_zones(true)
	_telegraph_t = -1.0
	var p := position
	p.y = _surface_y - 2.2
	position = p
	_rise_to_surface()


func _rise_to_surface() -> void:
	_rising = true
	_sfx("chitter", -4.0)
	var ground := _mound.global_position + Vector3(0, 0.3, 0)
	Fx.burst(get_parent(), ground, Fx.DIRT, 16, 6.0, 0.2, 0.8, 35.0)
	Fx.puff(get_parent(), ground, Color(Fx.DIRT, 0.6), 1.3, 0.6)
	var tw := create_tween()
	tw.tween_property(self, "position:y", _surface_y, rise_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _rising = false)


func _after_attack() -> void:
	_lunge()
	_dive()


func _dive() -> void:
	_telegraph_t = -1.0
	_hidden = true
	_set_zones(false)
	_can_emerge_at = Time.get_ticks_msec() / 1000.0 + resurface_delay / maxf(Engine.time_scale, 0.01)
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_property(self, "position:y", _surface_y - 2.2, dive_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _die(killer_id: int, weak_spot: bool) -> void:
	super._die(killer_id, weak_spot)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(_mound, "scale", Vector3(1.0, 0.3, 1.0), 0.3)
