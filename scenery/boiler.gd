class_name Boiler
extends Node3D
## The mill's old boiler, still fired up. Shoot the pressure valve and it
## blows: a blast of steam and iron that flattens every pod nearby.

@export var blast_radius := 8.0

var blown := false
var _valve: TowerBrace
var _gauge: StandardMaterial3D
var _t := 0.0


func _ready() -> void:
	var iron := SetKit.mat(Color(0.3, 0.29, 0.28))
	var rust := SetKit.mat(Color(0.4, 0.33, 0.28))
	_gauge = SetKit.mat(Color(1, 0.95, 0.9), 2.0)
	SetKit.cyl(self, 2.2, 2.2, 7.0, Vector3(0, 2.6, 0), rust, Vector3(90, 0, 0), 20)
	SetKit.box(self, Vector3(4.6, 0.6, 7.2), Vector3(0, 0.3, 0), iron)
	SetKit.cyl(self, 0.4, 0.4, 9.0, Vector3(0, 9.0, -2.5), iron, Vector3.ZERO, 10)
	SetKit.cyl(self, 0.5, 0.5, 0.2, Vector3(0, 3.2, 3.6), _gauge, Vector3(90, 0, 0), 16)
	_valve = TowerBrace.new()
	_valve.start_armed = false
	_valve.position = Vector3(1.2, 4.6, 3.0)
	_valve.scale = Vector3.ONE * 0.7
	_valve.broken.connect(_blow)
	add_child(_valve)


func _process(delta: float) -> void:
	_t += delta
	if not blown:
		_gauge.emission_energy_multiplier = 2.0 + (2.0 if fmod(_t, 0.5) < 0.25 else 0.0)
		if fmod(_t, 1.3) < delta:
			Fx.puff(get_parent(), to_global(Vector3(1.2, 5.0, 3.0)), Color(0.9, 0.9, 0.9, 0.5), 0.8, 0.6)


func start_hint(seconds := 3.5) -> void:
	if blown:
		return
	_valve.set_armed(true)
	await get_tree().create_timer(seconds, false).timeout
	var d := get_parent() as ReelDirector
	if d and not blown and not d._finished:
		d.say("GUS", "That old boiler's fit to bust! Shoot the valve!", 2.4, false, true)


func _blow(by_player: int) -> void:
	if blown:
		return
	blown = true
	Sfx.play("boom", 0.0)
	Sfx.movie("rush", 0.0)
	Fx.shake(self, 0.45, 0.6)
	var c := global_position + Vector3(0, 2.5, 0)
	Fx.puff(get_parent(), c, Color(0.95, 0.95, 0.95, 0.8), blast_radius, 1.5)
	Fx.burst(get_parent(), c, Fx.SPARK, 30, 12.0, 0.14, 0.8, 160.0, Vector3.UP, -8.0, true)
	var kills := SetKit.crush(get_tree(), global_position, blast_radius, by_player)
	var d := get_parent() as ReelDirector
	if d and not d._finished:
		d.say("GUS", "Ka-BLOOEY!" if kills > 0 else "Well, that sure woke 'em up.", 1.6, false, true)
