class_name Cocoon
extends Node3D
## A pale cocoon hanging from the rafters with a person sealed inside. Two
## shots split it open; the person drops out and runs for the truck.

@export var hang := 3.0       ## how far below this node the cocoon hangs
@export var outfit := -1

var freed := false
var _hits := 0
var _body: Node3D
var _mat: StandardMaterial3D
var _t := 0.0
var _torn: Node3D


## Swap the kit's Silk paint for the pulsing glow material.
func _glow(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			var base := m.mesh.surface_get_material(s)
			if base and base.resource_name == "Silk":
				m.set_surface_override_material(s, _mat)


func _ready() -> void:
	# Kit pieces (art/blender/kit_props.py): the silk rope, the wrapped body
	# with someone's head, shoulders and a hand pressing out, and the torn
	# husk left behind. The silk glows faintly and pulses.
	Kit.place("cocoon_strand", self).scale = Vector3(1, hang, 1)
	_body = Node3D.new()
	_body.position = Vector3(0, -hang - 1.0, 0)
	add_child(_body)
	_mat = SetKit.mat(Color(0.88, 0.9, 0.82), 0.4)
	_glow(Kit.place("cocoon_body", _body))
	_torn = Kit.place("cocoon_torn", self, _body.position)
	_torn.visible = false
	_glow(_torn)
	var zone := HitZone.new()
	zone.target = self
	zone.monitoring = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.1, 2.2, 1.1)
	cs.shape = shape
	zone.add_child(cs)
	_body.add_child(zone)


func _process(delta: float) -> void:
	if freed:
		return
	_t += delta
	# Only cut-able from close by and in front (not from the catwalk above).
	var cam := get_viewport().get_camera_3d()
	if cam:
		var rel := aim_point() - cam.global_position
		var near := rel.length() < 22.0 and rel.dot(-cam.global_basis.z) > 0.0 and cam.global_position.y < 5.0
		if near != is_in_group("practice_targets"):
			if near:
				add_to_group("practice_targets")
			else:
				remove_from_group("practice_targets")
			for z in find_children("*", "HitZone", true, false):
				(z as HitZone).collision_layer = 1 if near else 0
	_body.rotation.y = sin(_t * 0.8) * 0.3
	_body.rotation.z = sin(_t * 3.1) * 0.05  # someone's struggling in there
	_mat.emission_energy_multiplier = 0.3 + 0.2 * sin(_t * 2.0)


func aim_point() -> Vector3:
	return _body.global_position


func receive_hit(_damage: float, player_id: int, _weak: bool, pos: Vector3) -> bool:
	if freed:
		return false
	_hits += 1
	Sfx.play("splat", -6.0)
	Fx.burst(get_parent(), pos if pos != Vector3.ZERO else aim_point(), Fx.GOO, 8, 3.0, 0.08, 0.4, 60.0)
	if _hits < 2:
		_body.scale = Vector3(1.1, 0.95, 1.1)
		_body.create_tween().tween_property(_body, "scale", Vector3.ONE, 0.2)
		return true
	freed = true
	remove_from_group("practice_targets")
	for z in find_children("*", "HitZone", true, false):
		(z as HitZone).collision_layer = 0
	Fx.puff(get_parent(), aim_point(), Color(Fx.GOO, 0.7), 1.4, 0.5)
	_body.visible = false
	_torn.visible = true
	_torn.rotation.y = _body.rotation.y
	_torn.create_tween().tween_property(_torn, "rotation:z", 0.12, 0.4).set_trans(Tween.TRANS_BOUNCE)
	var d := _director()
	if d and not d._finished:
		var ground := aim_point()
		ground.y = 0.0
		var t := d.spawn_folk_at(ground, d._waiting_wave, outfit, 0.0)
		t.run_speed = 3.6
		d.say("GUS", "Got one out! Run for the truck!", 2.0, false, false, 2.0)
		if d.runner.moving:
			_wait_for(d, t)
	return true


## Hold the truck until they make it aboard (or a few seconds pass).
func _wait_for(d: ReelDirector, t: Townsfolk) -> void:
	d.runner.stop()
	var left := 7.0
	while left > 0.0 and is_instance_valid(t) and t.state == Townsfolk.State.RUN and not d._finished:
		await get_tree().process_frame
		left -= get_process_delta_time()
	if not d._finished and d._waiting_wave < 0:
		d.runner.start()


func _director() -> ReelDirector:
	var n := get_parent()
	while n and not (n is ReelDirector):
		n = n.get_parent()
	return n as ReelDirector
