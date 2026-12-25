class_name Sentinel
extends EnemyBase
## The ship's guard: a tall iron robot that rises out of the big top and
## walks out to meet you. It's armored all over - bullets just spark off -
## except for the visor, which slides open while it charges its ray. Shoot
## into the open visor to knock the charge back and hurt it. Every other
## shot it fires, it calls more pod people up out of the sawdust. Below half
## health it charges faster.

signal summon(at: Vector3, count: int)
signal enraged

const VISOR_POS := Vector3(0, 5.35, -0.78)
## How much of a shot gets through the armor (anywhere but the open visor).
const ARMOR := 0.06

var _visor_mat: StandardMaterial3D
var _shutter_top: MeshInstance3D
var _shutter_bot: MeshInstance3D
var _chest_mat: StandardMaterial3D
var _shots_fired := 0
var _step_t := 0.0
var _last_pos := Vector3.ZERO
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _walk := 0.0
var _enraged := false
var _spark_cd := 0.0
## Where the camera looks while it fights (chest height).
var look_point: Marker3D


func _build_body() -> void:
	look_point = Marker3D.new()
	look_point.position = Vector3(0, 3.4, 0)
	add_child(look_point)
	var iron := _mat(Color(0.55, 0.56, 0.6))
	var dark := _mat(Color(0.2, 0.2, 0.23))
	_chest_mat = _mat(Color(0.9, 0.92, 1.0), true)
	_chest_mat.emission_energy_multiplier = 0.4
	_visor_mat = _mat(Color(1.0, 1.0, 0.95), true)
	_visor_mat.emission_energy_multiplier = 0.2
	# Legs: thick pistons on round feet (pivot at the hip).
	for x in [-0.7, 0.7]:
		var hip := Node3D.new()
		hip.position = Vector3(x, 2.5, 0)
		add_child(hip)
		var thigh := CylinderMesh.new()
		thigh.top_radius = 0.42
		thigh.bottom_radius = 0.36
		thigh.height = 1.3
		_add_to(hip, thigh, iron, Vector3(0, -0.6, 0))
		var knee := SphereMesh.new()
		knee.radius = 0.4
		knee.height = 0.8
		_add_to(hip, knee, dark, Vector3(0, -1.3, 0))
		var shin := CylinderMesh.new()
		shin.top_radius = 0.34
		shin.bottom_radius = 0.42
		shin.height = 1.1
		_add_to(hip, shin, iron, Vector3(0, -1.9, 0))
		var foot := CylinderMesh.new()
		foot.top_radius = 0.6
		foot.bottom_radius = 0.7
		foot.height = 0.25
		_add_to(hip, foot, dark, Vector3(0, -2.4, -0.1))
		_legs.append(hip)
	# Barrel torso with a ribbed chest grille that glows as it charges.
	var hips := CylinderMesh.new()
	hips.top_radius = 1.0
	hips.bottom_radius = 0.9
	hips.height = 0.6
	_add_mesh(hips, dark, Vector3(0, 2.7, 0))
	var torso := CylinderMesh.new()
	torso.top_radius = 1.25
	torso.bottom_radius = 1.0
	torso.height = 1.9
	_add_mesh(torso, iron, Vector3(0, 3.9, 0))
	var grille := BoxMesh.new()
	grille.size = Vector3(1.1, 0.08, 0.1)
	for i in 5:
		_add_mesh(grille, _chest_mat, Vector3(0, 3.5 + i * 0.2, -1.12 - i * 0.02))
	var collar := CylinderMesh.new()
	collar.top_radius = 0.55
	collar.bottom_radius = 0.75
	collar.height = 0.35
	_add_mesh(collar, dark, Vector3(0, 4.95, 0))
	# Domed head, a single slit visor, and an antenna.
	var head := SphereMesh.new()
	head.radius = 0.85
	head.height = 1.5
	_add_mesh(head, iron, Vector3(0, 5.45, 0))
	var slit := BoxMesh.new()
	slit.size = Vector3(1.2, 0.26, 0.12)
	_add_mesh(slit, _visor_mat, VISOR_POS)
	var shutter := BoxMesh.new()
	shutter.size = Vector3(1.3, 0.16, 0.14)
	_shutter_top = _add_mesh(shutter, dark, VISOR_POS + Vector3(0, 0.07, -0.04))
	_shutter_bot = _add_mesh(shutter, dark, VISOR_POS + Vector3(0, -0.07, -0.04))
	var mast := CylinderMesh.new()
	mast.top_radius = 0.03
	mast.bottom_radius = 0.05
	mast.height = 0.9
	_add_mesh(mast, dark, Vector3(0.35, 6.45, 0.1), Vector3.ONE, Vector3(0, 0, -12))
	var tip := SphereMesh.new()
	tip.radius = 0.09
	tip.height = 0.18
	_add_mesh(tip, _visor_mat, Vector3(0.45, 6.9, 0.1))
	# Arms: shoulder balls, segmented arms, three-fingered claws.
	for s in [-1.0, 1.0]:
		var sh := Node3D.new()
		sh.position = Vector3(s * 1.45, 4.55, 0)
		add_child(sh)
		var ball := SphereMesh.new()
		ball.radius = 0.45
		ball.height = 0.9
		_add_to(sh, ball, dark, Vector3.ZERO)
		var upper := CylinderMesh.new()
		upper.top_radius = 0.26
		upper.bottom_radius = 0.24
		upper.height = 1.2
		_add_to(sh, upper, iron, Vector3(0, -0.75, 0))
		var elbow := SphereMesh.new()
		elbow.radius = 0.28
		elbow.height = 0.56
		_add_to(sh, elbow, dark, Vector3(0, -1.4, 0))
		_add_to(sh, upper, iron, Vector3(0, -2.0, 0))
		var claw := BoxMesh.new()
		claw.size = Vector3(0.1, 0.45, 0.12)
		for i in 3:
			var a := TAU * i / 3.0
			_add_to(sh, claw, dark, Vector3(cos(a) * 0.16, -2.8, sin(a) * 0.16), Vector3(sin(a) * 20.0, 0, -cos(a) * 20.0))
		_arms.append(sh)
	# Hit zones: armor everywhere, the visor slit is the weak spot.
	var body := BoxShape3D.new()
	body.size = Vector3(2.6, 3.0, 2.2)
	_add_zone(body, Vector3(0, 3.6, 0), 1.0)
	var legs := BoxShape3D.new()
	legs.size = Vector3(2.4, 2.5, 1.2)
	_add_zone(legs, Vector3(0, 1.25, 0), 1.0)
	var dome := SphereShape3D.new()
	dome.radius = 0.85
	_add_zone(dome, Vector3(0, 5.5, 0.1), 1.0)
	var visor := BoxShape3D.new()
	visor.size = Vector3(1.4, 0.5, 0.5)
	_add_zone(visor, VISOR_POS + Vector3(0, 0, -0.1), 3.0, true)
	_use_model()


## The scanned robot (models/characters/sentinel.glb). The visor slit and its
## shutters stay - they're how you know when to shoot - moved onto its face.
func _use_model() -> void:
	if decoy or not CharacterModel.exists("sentinel"):
		return
	var keep: Array = [_shutter_top, _shutter_bot]
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3 in keep or (m3.material_override == _visor_mat and absf(m3.position.y - VISOR_POS.y) < 0.2):
			continue
		m3.visible = false
	var m := CharacterModel.make("sentinel", self)
	if m == null:
		return
	m.link("thigh.L", _legs[0], true)
	m.link("thigh.R", _legs[1], true)
	m.link("upperarm.L", _arms[0], true)
	m.link("upperarm.R", _arms[1], true)
	var face := m.front_z(VISOR_POS.y - 0.3, VISOR_POS.y + 0.3) - 0.04
	var dz := face - VISOR_POS.z
	for n in get_children():
		var n3 := n as Node3D
		if n3 == null:
			continue
		var on_visor := absf(n3.position.y - VISOR_POS.y) < 0.2 and absf(n3.position.z - VISOR_POS.z) < 0.2
		if on_visor and (n3 is MeshInstance3D or n3 is HitZone):
			n3.position.z += dz


func _add_to(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func ring_offset() -> Vector3:
	return VISOR_POS


func aim_point() -> Vector3:
	return to_global(VISOR_POS)


func visor_open() -> bool:
	return is_telegraphing() and telegraph_progress() > 0.08


## Rises slowly out of the ground (the tent floor), hidden until it's up.
func _on_spawned() -> void:
	var final_y := position.y
	position.y = final_y - 7.5
	_rising = true
	_hidden = true
	_last_pos = global_position
	_sfx("lift", -2.0)
	var tw := create_tween()
	tw.tween_property(self, "position:y", final_y, rise_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_rising = false
		_hidden = false
		_sfx("horn", -6.0)
		Fx.shake(self, 0.25, 0.5))


func receive_hit(damage: float, killer_id: int, weak_spot: bool, pos: Vector3) -> bool:
	if _dead or _hidden:
		return false
	if not (weak_spot and visor_open()):
		# Armor: a spark and a ping, and barely a scratch.
		health -= damage * ARMOR / (3.0 if weak_spot else 1.0)
		if _spark_cd <= 0.0:
			_spark_cd = 0.08
			_sfx("ping", -10.0)
			if pos != Vector3.ZERO:
				Fx.burst(get_parent(), pos, Color(1, 1, 0.9), 6, 5.0, 0.05, 0.25, 60.0)
		if health <= 0.0:
			_die(killer_id, false)
		return true
	health -= damage
	_flash()
	_sfx("hit", -2.0)
	_sfx("zap", -8.0)
	Fx.burst(get_parent(), pos if pos != Vector3.ZERO else aim_point(), Color(1, 1, 0.95), 14, 6.0, 0.08, 0.4, 70.0)
	if _telegraph_t >= 0.0:
		_telegraph_t = maxf(0.0, _telegraph_t - 0.45)
	if not _enraged and health < max_health * 0.5:
		_enraged = true
		telegraph_time *= 0.75
		move_speed *= 1.4
		_sfx("horn", -2.0)
		enraged.emit()
	if health <= 0.0:
		_die(killer_id, true)
	return true


func _process(delta: float) -> void:
	super._process(delta)
	_spark_cd -= delta
	if _dead:
		return
	var k := telegraph_progress()
	var open := clampf(k * 4.0, 0.0, 1.0) if is_telegraphing() else 0.0
	_shutter_top.position.y = VISOR_POS.y + 0.07 + open * 0.2
	_shutter_bot.position.y = VISOR_POS.y - 0.07 - open * 0.2
	_visor_mat.emission_energy_multiplier = 0.2 + 5.0 * k + (sin(Time.get_ticks_msec() / 40.0) * 1.5 if k > 0.75 else 0.0)
	_chest_mat.emission_energy_multiplier = 0.4 + 2.5 * k
	# Walk cycle and heavy footsteps while it's moving.
	var moved := global_position.distance_to(_last_pos)
	_last_pos = global_position
	if moved > 0.0005 and not _rising:
		_walk += delta * 3.2
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = PI / 3.2
			_sfx("boom", -16.0)
			Fx.shake(self, 0.08, 0.2)
			Fx.puff(get_parent(), global_position + Vector3(0, 0.2, 0), Color(Fx.DIRT, 0.5), 1.4, 0.5)
	if _legs.size() == 2:
		_legs[0].rotation.x = sin(_walk) * 0.35
		_legs[1].rotation.x = -sin(_walk) * 0.35
	if _arms.size() == 2:
		# Arms swing as it walks, then raise toward you as it charges.
		_arms[0].rotation.x = -sin(_walk) * 0.25 + k * 1.3
		_arms[1].rotation.x = sin(_walk) * 0.25 + k * 1.3


## The ray: a white-hot line from the visor to you.
func _lands_attack() -> bool:
	_shots_fired += 1
	_sfx("zap", 0.0)
	if target:
		var from := aim_point()
		var to := target.global_position + Vector3(0, -0.4, 0)
		var beam := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.12
		cyl.bottom_radius = 0.12
		cyl.height = from.distance_to(to)
		beam.mesh = cyl
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1, 1, 0.95)
		m.emission_enabled = true
		m.emission = Color(1, 1, 0.95)
		m.emission_energy_multiplier = 6.0
		beam.material_override = m
		get_parent().add_child(beam)
		beam.global_position = (from + to) * 0.5
		beam.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.RIGHT)
		beam.rotate_object_local(Vector3.RIGHT, PI / 2.0)
		var tw := beam.create_tween()
		tw.tween_property(beam, "scale", Vector3(0.1, 1, 0.1), 0.3)
		tw.tween_callback(beam.queue_free)
	return true


func _after_attack() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", _base_scale * Vector3(1.04, 0.97, 1.04), 0.1)
	tw.tween_property(self, "scale", _base_scale, 0.3)
	if _shots_fired % 2 == 1:
		summon.emit(global_position, 3 if _enraged else 2)


## Sparks, a lurch, a slow topple, and a last flash from the visor.
func _die(killer_id: int, weak_spot: bool) -> void:
	_dead = true
	remove_from_group("enemies")
	_set_zones(false)
	died.emit(self, killer_id, weak_spot)
	_visor_mat.emission_energy_multiplier = 8.0
	_sfx("zap", 0.0)
	Fx.shake(self, 0.5, 1.0)
	for i in 5:
		get_tree().create_timer(0.15 * i, false).timeout.connect(func() -> void:
			if is_instance_valid(self):
				Fx.burst(get_parent(), global_position + Vector3(randf_range(-1, 1), randf_range(2.5, 5.5), randf_range(-1, 1)), Color(1, 1, 0.9), 18, 7.0, 0.08, 0.5, 70.0)
				_sfx("boom", -6.0))
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_property(self, "rotation_degrees:x", rotation_degrees.x - 82.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_visor_mat.emission_energy_multiplier = 0.0
		_chest_mat.emission_energy_multiplier = 0.0
		_sfx("boom", 0.0)
		Fx.shake(self, 0.6, 0.6)
		Fx.puff(get_parent(), global_position + Vector3(0, 0.5, 0), Color(Fx.DIRT, 0.7), 4.0, 1.2))
	tw.tween_interval(6.0)
	tw.tween_callback(queue_free)
