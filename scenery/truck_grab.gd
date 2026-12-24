class_name TruckGrab
extends Node3D
## Night 1's cliffhanger: the saucer that dropped the seeds comes down over
## the road, pins the truck in its searchlight and lifts it off the ground.
## The signal breaks up into static: end of the night.
## Trigger with a CALL rail event (call_method = "play"). Place this node a
## little ahead of the rail; the saucer comes down above it.

@export var hover_height := 16.0

var played := false
var big: EnemyBase  # (kept for older callers; the saucer isn't shootable)
var saucer: Node3D
var _beam_mat: StandardMaterial3D
var _look: Marker3D


func play() -> void:
	if played:
		return
	played = true
	var director := get_parent() as ReelDirector
	director.runner.stop()
	# Hover ahead of the truck and above it, tilted so its belly (and its
	# searchlight) faces the truck.
	var cam := director.camera
	var fwd := -cam.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var hover := cam.global_position + fwd * 9.0 + Vector3.UP * 10.0
	var to_truck := (cam.global_position - hover)
	_build_saucer(to_truck.length())
	saucer.top_level = true
	var up := -to_truck.normalized()
	var side := up.cross(fwd).normalized()
	saucer.global_basis = Basis(side, up, side.cross(up)).orthonormalized()
	saucer.global_position = hover + Vector3.UP * 40.0 + fwd * 20.0
	director.runner.look_at_node(_look)
	_look.global_position = hover + Vector3.DOWN * 2.0
	Sfx.movie("buzz", -4.0)
	var tw := saucer.create_tween()
	tw.tween_property(saucer, "global_position", hover, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	director.say("GUS", "What in the Sam Hill is THAT?!", 1.8, false, true)
	await get_tree().create_timer(2.6, false).timeout
	if director._finished:
		return
	director.say("DR. CROSS", "It's a ship! It's come back for what it planted!", 2.4, true, true)
	# The searchlight swings down onto the truck.
	var bt := create_tween()
	bt.tween_method(func(a: float) -> void: _beam_mat.albedo_color.a = a, 0.0, 0.35, 0.8)
	await get_tree().create_timer(1.6, false).timeout
	director.say("GUS", "It's got the truck! HOLD ON!", 1.8, false, true)
	PhoneHost.notify_all(SaucerProto.Ev.VOICE, SaucerProto.Voice.HANG_ON)
	await _lift(director)
	await director.film.film_burn(1.8)
	director.finish()


## The truck (and you) float up into the light.
func _lift(director: ReelDirector) -> void:
	var cam := director.camera
	Sfx.play("whoosh", -4.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cam, "position:y", 5.5, 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(cam, "rotation_degrees:z", 14.0, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(cam, "rotation_degrees:x", 20.0, 2.2)
	for i in 12:
		tw.chain().tween_property(cam, "h_offset", randf_range(-0.08, 0.08), 0.06)
	await get_tree().create_timer(1.2, false).timeout


func _build_saucer(beam_length: float) -> void:
	saucer = Node3D.new()
	add_child(saucer)
	_look = Marker3D.new()
	_look.top_level = true
	add_child(_look)
	var hull := StandardMaterial3D.new()
	hull.albedo_color = Color(0.72, 0.74, 0.78)
	hull.metallic = 0.7
	hull.roughness = 0.3
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.9, 0.95, 1.0)
	glow.emission_enabled = true
	glow.emission = Color(0.9, 0.95, 1.0)
	glow.emission_energy_multiplier = 3.0
	var disc := SphereMesh.new()
	disc.radius = 9.0
	disc.height = 2.6
	SetKit.mesh(saucer, disc, Vector3.ZERO, hull)
	var dome := SphereMesh.new()
	dome.radius = 3.0
	dome.height = 3.4
	SetKit.mesh(saucer, dome, Vector3(0, 1.3, 0), glow)
	var dot := SphereMesh.new()
	dot.radius = 0.3
	dot.height = 0.6
	for i in 24:
		var a := TAU * i / 24.0
		SetKit.mesh(saucer, dot, Vector3(cos(a) * 8.7, -0.3, sin(a) * 8.7), glow)
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.0)
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cone := CylinderMesh.new()
	cone.top_radius = 1.2
	cone.bottom_radius = 6.5
	cone.height = beam_length
	SetKit.mesh(saucer, cone, Vector3(0, -beam_length / 2.0, 0), _beam_mat)
	var spot := SpotLight3D.new()
	spot.rotation_degrees.x = -90
	spot.spot_range = beam_length + 10.0
	spot.spot_angle = 20.0
	spot.light_energy = 10.0
	saucer.add_child(spot)
