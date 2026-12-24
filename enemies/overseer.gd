class_name Overseer
extends EnemyBase
## The heart of the mothership: a great eye hanging in the core chamber,
## watching everything the pods see. Armored all over; its lids part while
## it charges its beam, and that's when the iris can be shot. It fights in
## three phases: it calls up pod people, then scout saucers, then both,
## faster each time.

signal summon(at: Vector3, count: int)
signal enraged

const IRIS_POS := Vector3(0, 0, -2.9)
const ARMOR := 0.04
const POD := preload("res://enemies/grunt.tscn")
const SCOUT := preload("res://enemies/scout_saucer.tscn")

var summon_scene: PackedScene = POD
var summon_height := -6.2
var enraged_line := ""
var phase := 1
var look_point: Marker3D

var _iris_mat: StandardMaterial3D
var _lid_top: Node3D
var _lid_bot: Node3D
var _ring: Node3D
var _shots := 0
var _spark_cd := 0.0


func _build_body() -> void:
	look_point = Marker3D.new()
	add_child(look_point)
	var hull := _mat(Color(0.5, 0.52, 0.58))
	var dark := _mat(Color(0.14, 0.14, 0.17))
	var white := _mat(Color(0.92, 0.92, 0.88))
	_iris_mat = _mat(Color(1, 1, 0.95), true)
	_iris_mat.emission_energy_multiplier = 0.5
	var shell := SphereMesh.new()
	shell.radius = 3.0
	shell.height = 6.0
	_add_mesh(shell, hull, Vector3.ZERO)
	var eyeball := SphereMesh.new()
	eyeball.radius = 2.2
	eyeball.height = 4.4
	_add_mesh(eyeball, white, Vector3(0, 0, -1.2))
	var iris := CylinderMesh.new()
	iris.top_radius = 1.0
	iris.bottom_radius = 1.0
	iris.height = 0.2
	_add_mesh(iris, _iris_mat, IRIS_POS, Vector3.ONE, Vector3(90, 0, 0))
	var pupil := CylinderMesh.new()
	pupil.top_radius = 0.4
	pupil.bottom_radius = 0.4
	pupil.height = 0.22
	_add_mesh(pupil, dark, IRIS_POS + Vector3(0, 0, -0.05), Vector3.ONE, Vector3(90, 0, 0))
	# Lids: two armored shells over the front that part when it charges.
	var lid := SphereMesh.new()
	lid.radius = 3.1
	lid.height = 3.1
	_lid_top = Node3D.new()
	add_child(_lid_top)
	var lt := MeshInstance3D.new()
	lt.mesh = lid
	lt.material_override = hull
	lt.position = Vector3(0, 1.05, -0.6)
	lt.scale = Vector3(1.0, 0.75, 1.0)
	_lid_top.add_child(lt)
	_lid_bot = Node3D.new()
	add_child(_lid_bot)
	var lb := MeshInstance3D.new()
	lb.mesh = lid
	lb.material_override = hull
	lb.position = Vector3(0, -1.05, -0.6)
	lb.scale = Vector3(1.0, 0.75, 1.0)
	_lid_bot.add_child(lb)
	# A slow-turning ring of plates around it.
	_ring = Node3D.new()
	add_child(_ring)
	for i in 10:
		var a := TAU * i / 10.0
		var p := BoxMesh.new()
		p.size = Vector3(1.2, 0.5, 0.5)
		var mi := MeshInstance3D.new()
		mi.mesh = p
		mi.material_override = dark
		mi.position = Vector3(cos(a) * 4.4, sin(a) * 4.4, 0.4)
		mi.rotation.z = a
		_ring.add_child(mi)
	# Cables up into the ceiling.
	for x in [-1.6, 0.0, 1.6]:
		var c := CylinderMesh.new()
		c.top_radius = 0.18
		c.bottom_radius = 0.25
		c.height = 12.0
		_add_mesh(c, dark, Vector3(x, 8.5, 0.8))
	var body := SphereShape3D.new()
	body.radius = 3.1
	_add_zone(body, Vector3(0, 0, 0.3), 1.0)
	var iz := CylinderShape3D.new()
	iz.radius = 1.1
	iz.height = 0.8
	var z := _add_zone(iz, IRIS_POS + Vector3(0, 0, -0.4), 3.0, true)
	z.rotation_degrees.x = 90


func ring_offset() -> Vector3:
	return IRIS_POS


func aim_point() -> Vector3:
	return to_global(IRIS_POS)


func iris_open() -> bool:
	return is_telegraphing() and telegraph_progress() > 0.08


func _on_spawned() -> void:
	# Drops down out of the ceiling on its cables.
	var final_y := position.y
	position.y = final_y + 12.0
	_rising = true
	_hidden = true
	_sfx("horn", -4.0)
	var tw := create_tween()
	tw.tween_property(self, "position:y", final_y, rise_time).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_rising = false
		_hidden = false
		_sfx("zap", 0.0)
		Fx.shake(self, 0.35, 0.6))


func receive_hit(damage: float, killer_id: int, weak_spot: bool, pos: Vector3) -> bool:
	if _dead or _hidden:
		return false
	if not (weak_spot and iris_open()):
		health -= damage * ARMOR
		if _spark_cd <= 0.0:
			_spark_cd = 0.08
			_sfx("ping", -10.0)
			if pos != Vector3.ZERO:
				Fx.burst(get_parent(), pos, Color(1, 1, 0.9), 6, 5.0, 0.05, 0.25, 60.0)
	else:
		health -= damage
		_flash()
		_sfx("hit", -2.0)
		_sfx("zap", -8.0)
		Fx.burst(get_parent(), pos if pos != Vector3.ZERO else aim_point(), Color(1, 1, 0.95), 14, 6.0, 0.08, 0.4, 70.0)
		if _telegraph_t >= 0.0:
			_telegraph_t = maxf(0.0, _telegraph_t - 0.4)
	var want := 1 if health > max_health * 0.66 else (2 if health > max_health * 0.33 else 3)
	if want > phase:
		phase = want
		telegraph_time *= 0.82
		if phase == 2:
			summon_scene = SCOUT
			enraged_line = "It's calling in the scout ships! Keep hitting that eye!"
		else:
			summon_scene = POD
			enraged_line = "It's weakening! One more push!"
		_sfx("horn", -2.0)
		Fx.shake(self, 0.3, 0.5)
		enraged.emit()
	if health <= 0.0:
		_die(killer_id, weak_spot)
	return true


func _process(delta: float) -> void:
	super._process(delta)
	_spark_cd -= delta
	if _dead:
		return
	var k := telegraph_progress()
	var open := clampf(k * 4.0, 0.0, 1.0) if is_telegraphing() else 0.0
	_lid_top.rotation.x = -open * 0.55
	_lid_bot.rotation.x = open * 0.55
	_iris_mat.emission_energy_multiplier = 0.5 + 5.0 * k + (sin(Time.get_ticks_msec() / 40.0) * 1.5 if k > 0.75 else 0.0)
	_ring.rotation.z += delta * (0.3 + phase * 0.25)


func _lands_attack() -> bool:
	_shots += 1
	_sfx("zap", 0.0)
	if target:
		var from := aim_point()
		var to := target.global_position + Vector3(0, -0.4, 0)
		var beam := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.3
		cyl.bottom_radius = 0.3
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
		tw.tween_property(beam, "scale", Vector3(0.1, 1, 0.1), 0.35)
		tw.tween_callback(beam.queue_free)
	return true


func _after_attack() -> void:
	if _shots % 2 == 1 or phase == 3:
		summon.emit(global_position, 2 if phase < 3 else 3)


func _die(killer_id: int, weak_spot: bool) -> void:
	_dead = true
	remove_from_group("enemies")
	_set_zones(false)
	died.emit(self, killer_id, weak_spot)
	_iris_mat.emission_energy_multiplier = 10.0
	_sfx("scream", 0.0)
	Fx.shake(self, 0.6, 1.4)
	for i in 8:
		get_tree().create_timer(0.15 * i, false).timeout.connect(func() -> void:
			if is_instance_valid(self):
				Fx.burst(get_parent(), global_position + Vector3(randf_range(-3, 3), randf_range(-3, 3), randf_range(-2, 2)), Color(1, 1, 0.9), 22, 9.0, 0.1, 0.6, 120.0)
				_sfx("boom", -4.0))
	var tw := create_tween()
	tw.tween_interval(1.3)
	tw.tween_property(self, "position:y", position.y - 9.0, 0.7).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_sfx("boom", 0.0)
		Fx.puff(get_parent(), global_position, Color(0.8, 0.8, 0.8, 0.7), 6.0, 1.2))
	tw.tween_interval(4.0)
	tw.tween_callback(queue_free)
