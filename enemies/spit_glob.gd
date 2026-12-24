class_name SpitGlob
extends Node3D
## A glob of glowing weevil spit arcing at a player. Shoot it to pop it;
## duck and it splats over your head; otherwise it hits.

signal landed(glob: SpitGlob, target_player: int)
signal popped(glob: SpitGlob, by_player: int)

var target: Node3D
var target_player := 0
var flight_time := 1.7

var _t := 0.0
var _from := Vector3.ZERO
var _done := false
var _ball: MeshInstance3D
var _trail_t := 0.0


func _ready() -> void:
	add_to_group("globs")
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.8, 1.0, 0.6)
	m.emission_enabled = true
	m.emission = Color(0.8, 1.0, 0.6)
	m.emission_energy_multiplier = 3.0
	var s := SphereMesh.new()
	s.radius = 0.32
	s.height = 0.64
	_ball = MeshInstance3D.new()
	_ball.mesh = s
	_ball.material_override = m
	add_child(_ball)
	var zone := HitZone.new()
	zone.target = self
	zone.monitoring = false
	var cs := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.75  # forgiving
	cs.shape = shape
	zone.add_child(cs)
	add_child(zone)


func aim_point() -> Vector3:
	return global_position


func _process(delta: float) -> void:
	if _done or target == null:
		return
	if _t == 0.0:
		_from = global_position
	_t += delta * EnemyBase.time_mult
	var k := clampf(_t / flight_time, 0.0, 1.0)
	# Aim just in front of the face, so it splats on the "lens".
	var goal := target.global_position + (-target.global_basis.z) * 0.8
	var p := _from.lerp(goal, k)
	p.y += sin(k * PI) * 2.2
	global_position = p
	_ball.scale = Vector3.ONE * (1.0 + 0.15 * sin(_t * 25.0))
	_trail_t -= delta
	if _trail_t <= 0.0:
		_trail_t = 0.05
		Fx.burst(get_parent(), global_position, Color(0.8, 1.0, 0.6), 2, 0.6, 0.06, 0.3, 30.0)
	if k >= 1.0:
		_done = true
		landed.emit(self, target_player)
		queue_free()


func receive_hit(_damage: float, player_id: int, _weak: bool, _pos: Vector3) -> bool:
	if _done:
		return false
	_done = true
	Sfx.play("splat", -3.0)
	Fx.burst(get_parent(), global_position, Color(0.8, 1.0, 0.6), 14, 4.0, 0.08, 0.5, 70.0)
	popped.emit(self, player_id)
	queue_free()
	return true
