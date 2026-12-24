class_name NeonSign
extends Node3D
## A big "EAT" sign strung across Main Street on two chains. Shoot both
## chains and it drops, flattening every weevil underneath.
## Local X runs across the street; the sign hangs over the origin.

signal dropped(by_player: int, kills: int)

@export var span := 13.0
@export var height := 5.6
@export var crush_radius := 6.5

var chains_left := 2
var fallen := false
var _sign: Node3D
var _glow: StandardMaterial3D
var _t := 0.0
var _links: Array[TowerBrace] = []


func _ready() -> void:
	var iron := SetKit.mat(Color(0.18, 0.18, 0.18))
	for x in [-span / 2, span / 2]:
		SetKit.cyl(self, 0.15, 0.2, height + 2.5, Vector3(x, (height + 2.5) / 2, 0), iron, Vector3.ZERO, 8)
	SetKit.box(self, Vector3(span + 0.4, 0.25, 0.25), Vector3(0, height + 2.4, 0), iron)
	_sign = Node3D.new()
	_sign.position = Vector3(0, height, 0)
	add_child(_sign)
	SetKit.box(_sign, Vector3(7.5, 2.6, 0.45), Vector3.ZERO, SetKit.mat(Color(0.12, 0.12, 0.13)))
	_glow = SetKit.mat(Color(1.0, 0.98, 0.9), 4.0)
	for side in [1.0, -1.0]:
		var l := SetKit.label(_sign, "EAT", Vector3(0, 0.05, 0.25 * side), 0.03, Color(1, 1, 0.94), 96, true)
		if side < 0.0:
			l.rotation_degrees.y = 180
	SetKit.box(_sign, Vector3(7.7, 0.12, 0.5), Vector3(0, 1.36, 0), _glow)
	SetKit.box(_sign, Vector3(7.7, 0.12, 0.5), Vector3(0, -1.36, 0), _glow)
	var l2 := OmniLight3D.new()
	l2.light_energy = 3.0
	l2.omni_range = 12.0
	l2.position = Vector3(0, -1.6, 0)
	_sign.add_child(l2)
	# Chains up to the crossbar, each with a shootable glowing shackle.
	for x in [-3.0, 3.0]:
		SetKit.box(_sign, Vector3(0.08, 2.2, 0.08), Vector3(x, 2.4, 0), iron)
		var link := TowerBrace.new()
		link.start_armed = false  # armed when the truck stops under it
		_links.append(link)
		link.position = Vector3(x, height + 1.9, 0.0)
		link.scale = Vector3.ONE * 0.75
		link.broken.connect(_on_chain)
		add_child(link)


func _process(delta: float) -> void:
	_t += delta
	if not fallen:
		_glow.emission_energy_multiplier = 3.0 + (1.5 if fmod(_t, 1.7) < 1.5 else -2.5)
		_sign.rotation.z = sin(_t * 0.9) * 0.02 * (3 - chains_left)


func start_hint(seconds := 4.0) -> void:
	for l in _links:
		l.set_armed(true)
	await get_tree().create_timer(seconds, false).timeout
	var d := get_parent()
	if fallen or chains_left < 2 or d == null or d._finished:
		return
	d.say("GUS", "That sign's hangin' by two chains! Drop it on 'em!", 2.6, false, true)


func _on_chain(by_player: int) -> void:
	chains_left -= 1
	Sfx.play("chain", -2.0)
	Sfx.movie("zap", -4.0)
	Fx.shake(self, 0.06, 0.12)
	var tw := _sign.create_tween()
	tw.tween_property(_sign, "rotation_degrees:z", -10.0 if chains_left == 1 else 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC)
	if chains_left <= 0:
		drop(by_player)


func drop(by_player := 0) -> void:
	if fallen:
		return
	fallen = true
	var tw := _sign.create_tween()
	tw.tween_property(_sign, "position:y", 1.3, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_sign, "rotation_degrees:z", 8.0, 0.45)
	await tw.finished
	_glow.emission_energy_multiplier = 0.0
	Sfx.play("boom", -4.0)
	Sfx.play("glass", -1.0)
	Fx.shake(self, 0.45, 0.5)
	var world := get_parent()
	Fx.burst(world, global_position + Vector3(0, 0.5, 0), Fx.SPARK, 50, 12.0, 0.1, 0.8, 80.0, Vector3.UP, -12.0, true)
	Fx.puff(world, global_position + Vector3(0, 0.6, 0), Color(0.8, 0.8, 0.8, 0.7), 5.0, 1.0)
	var kills := SetKit.crush(get_tree(), global_position, crush_radius, by_player)
	var d := get_parent()
	if d and d.has_method("say"):
		d.say("GUS", "Order up!", 1.5, false, true)
	dropped.emit(by_player, kills)
