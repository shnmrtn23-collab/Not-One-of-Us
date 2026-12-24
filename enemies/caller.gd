class_name Caller
extends EnemyBase
## Caller: a rooted pod with a throat sac like a bullfrog's. It doesn't hurt
## you - it SCREAMS, and every scream calls more pod people up out of the
## ground. Kill it first. The sac is the weak spot.

signal summon(at: Vector3, count: int)

const SAC := Vector3(0, 1.5, -0.45)

var intro := ["DR. CROSS", "That one's calling the others! Silence it - shoot the throat!"]
var summon_scene: PackedScene = preload("res://enemies/grunt.tscn")
var summon_height := 0.0
var is_boss := false
var summon_spread := 1.4
var _sac: MeshInstance3D
var _sac_mat: StandardMaterial3D
var _petals: Array[MeshInstance3D] = []


func _build_body() -> void:
	var husk := _mat(Color(0.56, 0.56, 0.48))
	var vein := _mat(Color(0.28, 0.27, 0.24))
	_sac_mat = _mat(Color(0.88, 1.0, 0.78), true)
	_sac_mat.emission_energy_multiplier = 0.8
	var stalk := CylinderMesh.new()
	stalk.top_radius = 0.25
	stalk.bottom_radius = 0.45
	stalk.height = 1.6
	_add_mesh(stalk, husk, Vector3(0, 0.8, 0))
	var bulb := SphereMesh.new()
	bulb.radius = 0.5
	bulb.height = 1.0
	_add_mesh(bulb, husk, Vector3(0, 1.8, 0), Vector3(1.0, 0.9, 1.0))
	var sac := SphereMesh.new()
	sac.radius = 0.4
	sac.height = 0.8
	_sac = _add_mesh(sac, _sac_mat, SAC)
	var petal := BoxMesh.new()
	petal.size = Vector3(0.3, 0.7, 0.05)
	for i in 5:
		var a := TAU * i / 5.0
		var p := _add_mesh(petal, husk, Vector3(cos(a) * 0.4, 2.35, sin(a) * 0.4), Vector3.ONE, Vector3(sin(a) * -30.0, -rad_to_deg(a), cos(a) * 30.0))
		_petals.append(p)
	var root := CylinderMesh.new()
	root.top_radius = 0.06
	root.bottom_radius = 0.02
	root.height = 1.0
	for i in 6:
		var a := TAU * i / 6.0
		_add_mesh(root, vein, Vector3(cos(a) * 0.55, 0.15, sin(a) * 0.55), Vector3.ONE, Vector3(sin(a) * 70.0, 0, -cos(a) * 70.0))
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.0, 2.4, 0.9)
	_add_zone(bs, Vector3(0, 1.2, 0.1))
	var ss := SphereShape3D.new()
	ss.radius = 0.45
	_add_zone(ss, SAC + Vector3(0, 0, -0.1), 3.0, true)


func ring_offset() -> Vector3:
	return SAC


func aim_point() -> Vector3:
	return to_global(SAC)


func _process(delta: float) -> void:
	super._process(delta)
	if _dead:
		return
	var k := telegraph_progress()
	_sac.scale = Vector3.ONE * (1.0 + 0.9 * k)
	_sac_mat.emission_energy_multiplier = 0.8 + 4.0 * k


## The scream: no damage, but more of them come.
func _lands_attack() -> bool:
	_sfx("scream", 2.0)
	Fx.shake(self, 0.12, 0.4)
	var tw := create_tween()
	tw.tween_property(_sac, "scale", Vector3.ONE * 2.2, 0.08)
	tw.tween_property(_sac, "scale", Vector3.ONE, 0.3)
	summon.emit(global_position, 2)
	return false


func _after_attack() -> void:
	pass
