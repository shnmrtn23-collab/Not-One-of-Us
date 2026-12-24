extends PodPerson
## Splitter: a pod person swollen with a second crop. Shoot it down and it
## bursts into two runts that come at you fast. Save a flare for these.

signal summon(at: Vector3, count: int)

var intro := ["DR. CROSS", "That bloated one's carrying more inside it! When it bursts, watch for the little ones!"]
var summon_scene: PackedScene = preload("res://enemies/pod_runt.tscn")
var summon_height := 0.0
var is_boss := false
var summon_spread := 1.2
var _belly_mat: StandardMaterial3D


func _build_body() -> void:
	super._build_body()
	_belly_mat = _mat(Color(0.85, 1.0, 0.75), true)
	_belly_mat.emission_energy_multiplier = 0.8
	var belly := SphereMesh.new()
	belly.radius = 0.5
	belly.height = 1.0
	_add_mesh(belly, _mat(Color(0.6, 0.62, 0.52)), Vector3(0, 1.05, -0.12), Vector3(0.95, 0.9, 0.8))
	var glow := SphereMesh.new()
	glow.radius = 0.2
	glow.height = 0.4
	_add_mesh(glow, _belly_mat, Vector3(0.1, 1.05, -0.5))
	_add_mesh(glow, _belly_mat, Vector3(-0.15, 0.9, -0.48), Vector3.ONE * 0.8)


func _process(delta: float) -> void:
	super._process(delta)
	if _belly_mat and not _dead:
		_belly_mat.emission_energy_multiplier = 0.8 + 0.6 * sin(Time.get_ticks_msec() / 160.0)


func _die(killer_id: int, weak_spot: bool) -> void:
	summon.emit(global_position, 2)
	super._die(killer_id, weak_spot)
