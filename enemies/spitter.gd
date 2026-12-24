extends EnemyBase
## Spore pod: a pod that grew fat instead of growing a person. It roots on
## rooftops and coaster supports and lobs glowing spore globs at you. The
## glob can be shot out of the air (or ducked). The swollen spore sac on its
## crown is the weak spot.

signal spat(glob: Node3D)

const SAC_POS := Vector3(0, 1.75, 0.35)
const MOUTH_POS := Vector3(0, 1.25, -0.95)

@export var glob_flight := 1.7

var _sac: MeshInstance3D
var _sac_mat: StandardMaterial3D
var _petals: Array[MeshInstance3D] = []


func _build_body() -> void:
	var husk := _mat(Color(0.62, 0.6, 0.52))
	var vein := _mat(Color(0.3, 0.29, 0.26))
	var core := _mat(Color(0.95, 1.0, 0.85), true)
	_sac_mat = _mat(Color(0.85, 1.0, 0.7), true)
	# The bulb: a fat, ribbed seed pod.
	var bulb := SphereMesh.new()
	bulb.radius = 0.5
	bulb.height = 1.0
	_add_mesh(bulb, husk, Vector3(0, 0.85, 0.15), Vector3(1.5, 1.35, 1.6))
	var rib := BoxMesh.new()
	rib.size = Vector3(0.06, 1.25, 0.06)
	for i in 6:
		var a := TAU * i / 6.0
		_add_mesh(rib, vein, Vector3(cos(a) * 0.74, 0.88, 0.15 + sin(a) * 0.78), Vector3.ONE, Vector3(sin(a) * 18.0, 0, -cos(a) * 18.0))
	# The spore sac swelling out of the crown.
	var sac := SphereMesh.new()
	sac.radius = 0.5
	sac.height = 1.0
	_sac = _add_mesh(sac, _sac_mat, SAC_POS, Vector3(1.1, 1.0, 1.1))
	# A split in the husk at the front, petals peeled back around a glowing core.
	var petal := SphereMesh.new()
	petal.radius = 0.3
	petal.height = 0.6
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		var p := _add_mesh(petal, husk, MOUTH_POS + Vector3(cos(a) * 0.26, sin(a) * 0.26, 0.1), Vector3(0.6, 0.6, 1.4), Vector3(sin(a) * 30.0, -cos(a) * 30.0, 0))
		_petals.append(p)
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.16
	core_mesh.height = 0.32
	_add_mesh(core_mesh, core, MOUTH_POS + Vector3(0, 0, 0.12))
	# Roots gripping the roof.
	var root := CylinderMesh.new()
	root.top_radius = 0.07
	root.bottom_radius = 0.02
	root.height = 1.0
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		_add_mesh(root, vein, Vector3(cos(a) * 0.75, 0.2, 0.15 + sin(a) * 0.75), Vector3.ONE, Vector3(sin(a) * 60.0, 0, -cos(a) * 60.0))
	var body_shape := BoxShape3D.new()
	body_shape.size = Vector3(1.5, 1.3, 1.7)
	_add_zone(body_shape, Vector3(0, 0.85, 0.15))
	var sac_shape := SphereShape3D.new()
	sac_shape.radius = 0.6
	_add_zone(sac_shape, SAC_POS, 3.0, true)


func ring_offset() -> Vector3:
	return SAC_POS


func aim_point() -> Vector3:
	return to_global(SAC_POS)


func _process(delta: float) -> void:
	super._process(delta)
	if _dead or _sac == null:
		return
	# The sac swells and the petals peel open as it winds up to spit.
	var k := telegraph_progress()
	_sac.scale = Vector3.ONE * (1.0 + 0.45 * k) * Vector3(1.1, 1.0, 1.1)
	_sac_mat.emission_energy_multiplier = 0.6 + 2.0 * k
	for p in _petals:
		p.scale = Vector3(0.6, 0.6, 1.4) * (1.0 + 0.35 * k)


func _lands_attack() -> bool:
	var g := SpitGlob.new()
	g.target = target
	g.target_player = target_player
	g.flight_time = glob_flight
	get_parent().add_child(g)
	g.global_position = to_global(MOUTH_POS)
	_sfx("spit", -2.0)
	spat.emit(g)
	return false


func _after_attack() -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale", _base_scale * Vector3(0.9, 1.15, 0.9), 0.08)
	tw.tween_property(self, "scale", _base_scale, 0.2)
