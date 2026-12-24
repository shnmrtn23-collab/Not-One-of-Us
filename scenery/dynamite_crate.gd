class_name DynamiteCrate
extends Node3D
## A crate of dynamite. Shoot it and everything nearby goes up with it.
## Kills inside the blast count for whoever fired the shot.

signal exploded(by_player: int, kills: int)

@export var blast_radius := 7.0
@export var blast_damage := 99.0
@export var shake_strength := 0.35

var _done := false
var _band_mat: StandardMaterial3D
var _t := 0.0
var _model: Node3D


func _ready() -> void:
	_model = Node3D.new()
	add_child(_model)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.45, 0.30, 0.16)
	var box := BoxMesh.new()
	box.size = Vector3(1.4, 1.0, 1.0)
	_add_mesh(box, wood, Vector3(0, 0.5, 0))

	# Bright bands that pulse so the crate pops out of the black-and-white.
	_band_mat = StandardMaterial3D.new()
	_band_mat.albedo_color = Color(0.95, 0.9, 0.8)
	_band_mat.emission_enabled = true
	_band_mat.emission = Color(1, 0.95, 0.85)
	var band := BoxMesh.new()
	band.size = Vector3(1.44, 0.14, 1.04)
	_add_mesh(band, _band_mat, Vector3(0, 0.25, 0))
	_add_mesh(band, _band_mat, Vector3(0, 0.75, 0))

	# A few sticks poking out of the top, with fuses.
	var stick := CylinderMesh.new()
	stick.top_radius = 0.07
	stick.bottom_radius = 0.07
	stick.height = 0.6
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.75, 0.12, 0.1)
	for x in [-0.35, -0.12, 0.12, 0.35]:
		_add_mesh(stick, red, Vector3(x, 1.1, 0.1 * signf(x)), Vector3.ONE, Vector3(0, 0, x * 25.0))

	var label := Label3D.new()
	label.text = "DYNAMITE"
	label.font_size = 96
	label.pixel_size = 0.004
	label.outline_size = 24
	label.modulate = Color(1, 1, 1)
	label.outline_modulate = Color(0, 0, 0)
	label.position = Vector3(0, 0.5, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.no_depth_test = true  # always readable, even when the crate is angled
	label.render_priority = 5
	_model.add_child(label)

	var zone := HitZone.new()
	zone.target = self
	zone.monitoring = false
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 1.6, 1.2)
	cs.shape = shape
	cs.position = Vector3(0, 0.7, 0)
	zone.add_child(cs)
	add_child(zone)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_band_mat.emission_energy_multiplier = 0.6 + 0.6 * (0.5 + 0.5 * sin(_t * 6.0))


## Starts a nag: if nobody has shot the crate after `seconds`, the
## scientist yells about it over the radio.
func start_hint(seconds := 6.0) -> void:
	await get_tree().create_timer(seconds, false).timeout
	var director := get_parent()
	if _done or not is_inside_tree() or director == null or not director.has_method("say") or director._finished:
		return
	# Only while the truck is still stopped at the swarm.
	if not ("runner" in director) or not director.runner.moving:
		director.say("DR. CROSS", "The DYNAMITE, son! Shoot the dynamite!", 2.4, true, true)
		var host := get_node_or_null("/root/PhoneHost")
		if host:
			host.notify_all(SaucerProto.Ev.VOICE, SaucerProto.Voice.DYNAMITE)


func receive_hit(_damage: float, player_id: int, _weak: bool, _pos: Vector3) -> bool:
	if _done:
		return false
	explode(player_id)
	return true


func explode(player_id: int) -> void:
	_done = true
	for zone in find_children("*", "HitZone", true, false):
		(zone as HitZone).collision_layer = 0
	var center := global_position + Vector3(0, 0.5, 0)
	var kills := 0
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as EnemyBase
		if e == null or e.is_dead() or e.is_hidden():
			continue
		if e.global_position.distance_to(center) <= blast_radius:
			if e.receive_hit(blast_damage, player_id, false, center) and e.is_dead():
				kills += 1
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("boom", 0.0, "SFX", 0.03)
	_effects()
	Fx.burst(get_parent(), center, Fx.SPARK, 30, 14.0, 0.14, 0.7, 180.0, Vector3.UP, -6.0, true)
	exploded.emit(player_id, kills)


func _effects() -> void:
	_model.visible = false
	# Fireball.
	var ball := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	ball.mesh = sphere
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color(1, 0.85, 0.5)
	fire.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ball.material_override = fire
	ball.position = Vector3(0, 0.8, 0)
	ball.scale = Vector3.ONE * 0.3
	add_child(ball)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ball, "scale", Vector3.ONE * blast_radius * 0.55, 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(fire, "albedo_color:a", 0.0, 0.5).set_delay(0.1)

	# Flash of light.
	var light := OmniLight3D.new()
	light.light_energy = 12.0
	light.omni_range = blast_radius * 3.0
	light.position = Vector3(0, 1.5, 0)
	add_child(light)
	tw.tween_property(light, "light_energy", 0.0, 0.6)

	# Splinters and dirt.
	var bits := CPUParticles3D.new()
	bits.one_shot = true
	bits.amount = 40
	bits.lifetime = 1.4
	bits.explosiveness = 1.0
	bits.direction = Vector3.UP
	bits.spread = 70.0
	bits.initial_velocity_min = 6.0
	bits.initial_velocity_max = 12.0
	bits.gravity = Vector3(0, -14, 0)
	var chip := BoxMesh.new()
	chip.size = Vector3(0.15, 0.15, 0.15)
	var chip_mat := StandardMaterial3D.new()
	chip_mat.albedo_color = Color(0.35, 0.25, 0.15)
	chip.material = chip_mat
	bits.mesh = chip
	bits.position = Vector3(0, 0.6, 0)
	add_child(bits)
	bits.emitting = true

	_shake_camera()
	tw.chain().tween_interval(1.5)
	tw.chain().tween_callback(queue_free)


func _shake_camera() -> void:
	Fx.shake(self, shake_strength, 0.35)


func _add_mesh(mesh: Mesh, mat: Material, pos: Vector3, scl := Vector3.ONE, rot_deg := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.rotation_degrees = rot_deg
	_model.add_child(mi)
