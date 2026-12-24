class_name PodMother
extends EnemyBase
## The Pod Mother: a huge pod plant rooted in the mill's great vat, where
## every seed in the county was grown. Her husk is too tough to hurt. Three
## spore sacs ring her crown - left, top, right - and she opens one at a time
## to charge it. Shoot the open sac to burst it; burst all three and she
## dies. Each charge ends in spore globs (shoot them down or duck), and
## every other one calls seed pods up out of the floor.

signal spat(glob: Node3D)
signal summon(at: Vector3, count: int)
signal enraged

const SAC_POS := [Vector3(-2.8, 4.2, -3.2), Vector3(0, 7.2, -2.4), Vector3(2.8, 4.2, -3.2)]
const SAC_HP := 9.0
const ARMOR := 0.05

var summon_scene: PackedScene = preload("res://enemies/burrower.tscn")
var summon_height := 0.0
var enraged_line := "Two down! One sac left!"

var _sac_hp: Array[float] = [SAC_HP, SAC_HP, SAC_HP]
var _sacs: Array[MeshInstance3D] = []
var _sac_mats: Array[StandardMaterial3D] = []
var _petals: Array[Array] = [[], [], []]
var _open := 0
var _attacks := 0
var _enraged := false
var _body_mat: StandardMaterial3D
var _tendrils: Array[Node3D] = []
var _spark_cd := 0.0
var look_point: Marker3D


func _build_body() -> void:
	look_point = Marker3D.new()
	look_point.position = Vector3(0, 4.0, 0)
	add_child(look_point)
	_body_mat = _mat(Color(0.6, 0.58, 0.5))
	var vein := _mat(Color(0.28, 0.27, 0.24))
	var core := _mat(Color(0.9, 1.0, 0.8), true)
	core.emission_energy_multiplier = 1.5
	# The vat she grows out of.
	var vat := CylinderMesh.new()
	vat.top_radius = 4.6
	vat.bottom_radius = 4.8
	vat.height = 1.6
	_add_mesh(vat, vein, Vector3(0, 0.8, 0))
	# The great bulb, ribbed, with a glowing split down the front.
	var bulb := SphereMesh.new()
	bulb.radius = 0.5
	bulb.height = 1.0
	_add_mesh(bulb, _body_mat, Vector3(0, 3.6, 0), Vector3(6.0, 6.4, 5.6))
	var rib := BoxMesh.new()
	rib.size = Vector3(0.12, 5.6, 0.12)
	for i in 8:
		var a := TAU * i / 8.0
		_add_mesh(rib, vein, Vector3(cos(a) * 2.9, 3.6, sin(a) * 2.7), Vector3.ONE, Vector3(sin(a) * 15.0, 0, -cos(a) * 15.0))
	var split := BoxMesh.new()
	split.size = Vector3(0.35, 4.2, 0.2)
	_add_mesh(split, core, Vector3(0, 3.6, -2.75))
	# Tendrils curling up from the vat.
	var tseg := CylinderMesh.new()
	tseg.top_radius = 0.08
	tseg.bottom_radius = 0.25
	tseg.height = 4.0
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		var t := Node3D.new()
		t.position = Vector3(cos(a) * 4.2, 1.4, sin(a) * 4.2)
		add_child(t)
		var mi := MeshInstance3D.new()
		mi.mesh = tseg
		mi.material_override = vein
		mi.position = Vector3(0, 2.0, 0)
		t.add_child(mi)
		t.rotation = Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4)
		_tendrils.append(t)
	# The three sacs, each wrapped in petals that peel open when it charges.
	var sac := SphereMesh.new()
	sac.radius = 0.5
	sac.height = 1.0
	var petal := SphereMesh.new()
	petal.radius = 0.5
	petal.height = 1.0
	for i in 3:
		var m := _mat(Color(0.88, 1.0, 0.75), true)
		m.emission_energy_multiplier = 1.2
		_sac_mats.append(m)
		_sacs.append(_add_mesh(sac, m, SAC_POS[i], Vector3.ONE * 1.5))
		for k in 4:
			var a := TAU * k / 4.0
			var p := _add_mesh(petal, _body_mat, SAC_POS[i] + Vector3(cos(a) * 0.35, sin(a) * 0.35, -0.3), Vector3(0.8, 0.8, 1.6))
			p.rotation = Vector3(sin(a) * 0.5, -cos(a) * 0.5, 0)
			_petals[i].append(p)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 6.0, -6.0)
	glow.light_energy = 3.0
	glow.omni_range = 22.0
	glow.light_color = Color(0.9, 1.0, 0.85)
	add_child(glow)
	# Zones: the husk (armor), and one weak zone per sac.
	var husk := BoxShape3D.new()
	husk.size = Vector3(5.0, 6.0, 4.4)
	_add_zone(husk, Vector3(0, 3.6, 0), 1.0)
	for i in 3:
		var s := SphereShape3D.new()
		s.radius = 1.1
		_add_zone(s, SAC_POS[i] + Vector3(0, 0, -0.3), 3.0, true)


func _on_spawned() -> void:
	# Rises up out of the vat's murk.
	var final_y := position.y
	position.y = final_y - 6.0
	_rising = true
	_hidden = true
	_sfx("chitter", 0.0)
	var tw := create_tween()
	tw.tween_property(self, "position:y", final_y, rise_time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_rising = false
		_hidden = false
		_sfx("scream", 0.0)
		Fx.shake(self, 0.3, 0.6))


func ring_offset() -> Vector3:
	return SAC_POS[0]


func aim_point() -> Vector3:
	return to_global(SAC_POS[_open])


func sac_open(i: int) -> bool:
	return i == _open and is_telegraphing() and telegraph_progress() > 0.06


func sacs_left() -> int:
	var n := 0
	for h in _sac_hp:
		if h > 0.0:
			n += 1
	return n


func receive_hit(damage: float, killer_id: int, weak_spot: bool, pos: Vector3) -> bool:
	if _dead or _hidden:
		return false
	var nearest := -1
	if weak_spot and pos != Vector3.ZERO:
		var best := INF
		for i in 3:
			var dd := to_global(SAC_POS[i]).distance_to(pos)
			if dd < best:
				best = dd
				nearest = i
	elif weak_spot:
		nearest = _open
	if nearest < 0 or not sac_open(nearest) or _sac_hp[nearest] <= 0.0:
		if _spark_cd <= 0.0:
			_spark_cd = 0.1
			_sfx("hit", -12.0)
			if pos != Vector3.ZERO:
				Fx.burst(get_parent(), pos, Fx.GOO, 4, 3.0, 0.06, 0.3, 60.0)
		return true
	_sac_hp[nearest] -= damage
	_sac_mats[nearest].albedo_color = Color.WHITE
	var m := _sac_mats[nearest]
	get_tree().create_timer(0.06).timeout.connect(func() -> void: m.albedo_color = Color(0.88, 1.0, 0.75))
	_sfx("squelch", -4.0)
	Fx.burst(get_parent(), pos if pos != Vector3.ZERO else aim_point(), Fx.GOO, 10, 5.0, 0.1, 0.5, 70.0)
	if _telegraph_t >= 0.0:
		_telegraph_t = maxf(0.0, _telegraph_t - 0.35)
	health = 0.0
	for h in _sac_hp:
		health += maxf(h, 0.0)
	if _sac_hp[nearest] <= 0.0:
		_burst_sac(nearest)
		if sacs_left() == 0:
			_die(killer_id, true)
			return true
		if sacs_left() == 1 and not _enraged:
			_enraged = true
			telegraph_time *= 0.75
			enraged.emit()
		_next_sac()
		_telegraph_t = -1.0
	return true


func _burst_sac(i: int) -> void:
	_sfx("scream", -2.0)
	Fx.burst(get_parent(), to_global(SAC_POS[i]), Fx.GOO, 40, 9.0, 0.2, 1.0, 120.0)
	Fx.puff(get_parent(), to_global(SAC_POS[i]), Color(Fx.GOO, 0.7), 2.5, 0.6)
	Fx.shake(self, 0.25, 0.4)
	_sacs[i].visible = false
	for p in _petals[i]:
		(p as Node3D).scale = Vector3(0.5, 0.5, 0.6)


func _next_sac() -> void:
	for k in 3:
		var i := (_open + 1 + k) % 3
		if _sac_hp[i] > 0.0:
			_open = i
			break
	_ring_pivot.position = SAC_POS[_open]


func _process(delta: float) -> void:
	super._process(delta)
	_spark_cd -= delta
	if _dead:
		return
	var t := Time.get_ticks_msec() / 1000.0
	for i in _tendrils.size():
		_tendrils[i].rotation.z += sin(t * 1.3 + i) * delta * 0.3
		_tendrils[i].rotation.x += cos(t * 1.1 + i * 2.0) * delta * 0.3
	scale = _base_scale * (1.0 + 0.02 * sin(t * 2.0))
	var k := telegraph_progress()
	for i in 3:
		if _sac_hp[i] <= 0.0:
			continue
		var open := k if i == _open and is_telegraphing() else 0.0
		_sacs[i].scale = Vector3.ONE * (1.5 + 0.5 * open)
		_sac_mats[i].emission_energy_multiplier = 1.2 + 4.0 * open
		for p in _petals[i]:
			(p as Node3D).scale = Vector3(0.8, 0.8, 1.6) * (1.0 - 0.55 * minf(1.0, open * 3.0))


## Spore globs from the open sac (one, or two when she's angry).
func _lands_attack() -> bool:
	_attacks += 1
	for n in (2 if _enraged else 1):
		var g := SpitGlob.new()
		g.target = target
		g.target_player = target_player
		g.flight_time = 1.8 + n * 0.35
		get_parent().add_child(g)
		g.global_position = to_global(SAC_POS[_open]) + Vector3(n * 0.8, 0, 0)
		spat.emit(g)
	_sfx("spit", 0.0)
	return false


func _after_attack() -> void:
	if _attacks % 2 == 0:
		summon.emit(global_position, 3 if _enraged else 2)
	_next_sac()


func _die(killer_id: int, weak_spot: bool) -> void:
	_dead = true
	remove_from_group("enemies")
	_set_zones(false)
	died.emit(self, killer_id, weak_spot)
	_sfx("scream", 2.0)
	Fx.shake(self, 0.5, 1.2)
	for i in 6:
		get_tree().create_timer(0.2 * i, false).timeout.connect(func() -> void:
			if is_instance_valid(self):
				Fx.burst(get_parent(), global_position + Vector3(randf_range(-2.5, 2.5), randf_range(2, 6), randf_range(-2, 1)), Fx.GOO, 30, 9.0, 0.2, 0.9, 100.0)
				_sfx("squelch", -2.0))
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(self, "scale", _base_scale * Vector3(1.25, 0.2, 1.25), 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(6.0)
	tw.tween_callback(queue_free)
