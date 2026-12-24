class_name CreekBridge
extends Node3D
## Silt Creek and its rickety bridge. burst() is the big moment: a huge
## weevil explodes up through the planks, the truck launches off the broken
## bridge, and time slows to a crawl mid-air so you can pump lead into it.
## Local X runs along the creek; local -Z is the direction the truck travels.
## The jump itself comes from the rail path rising and falling over the creek.

signal landed

@export var creek_width := 12.0
@export var creek_length := 140.0
@export var bridge_width := 5.0
## Real-time seconds of slow motion, and how slow.
@export var slowmo_seconds := 3.0
@export var slowmo_factor := 0.3
## Game seconds after burst() before time slows (truck reaching the edge).
@export var slowmo_delay := 0.35

var burst_done := false
var landed_done := false
var big: EnemyBase
var _planks: Array[MeshInstance3D] = []


func _ready() -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.55, 0.62, 0.68)
	water.metallic = 0.3
	water.roughness = 0.15
	var bank := StandardMaterial3D.new()
	bank.albedo_color = Color(0.22, 0.17, 0.12)
	_box(Vector3(creek_length, 0.06, creek_width), Vector3(0, 0.04, 0), water)
	_box(Vector3(creek_length, 0.08, 1.4), Vector3(0, 0.05, creek_width / 2 + 0.5), bank)
	_box(Vector3(creek_length, 0.08, 1.4), Vector3(0, 0.05, -creek_width / 2 - 0.5), bank)

	# The bridge: planks across the creek, two railings, four posts.
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Fx.WOOD
	var light := StandardMaterial3D.new()
	light.albedo_color = Color(0.6, 0.48, 0.33)
	var n := int((creek_width + 3.0) / 0.55)
	for i in n:
		var z := lerpf(creek_width / 2 + 1.5, -creek_width / 2 - 1.5, float(i) / (n - 1))
		_planks.append(_box(Vector3(bridge_width, 0.12, 0.5), Vector3(0, 0.9, z), light if i % 2 else wood))
	for x in [-bridge_width / 2, bridge_width / 2]:
		_planks.append(_box(Vector3(0.15, 0.15, creek_width + 3.0), Vector3(x, 1.7, 0), wood))
		for z in [creek_width / 2 + 1.2, -creek_width / 2 - 1.2]:
			_box(Vector3(0.25, 1.9, 0.25), Vector3(x, 0.95, z), wood)
	var sign := Label3D.new()
	sign.text = "SILT CREEK\nLOAD LIMIT 2 TONS"
	sign.font_size = 56
	sign.pixel_size = 0.006
	sign.modulate = Color(0.95, 0.95, 0.9)
	sign.outline_size = 10
	sign.position = Vector3(bridge_width / 2 + 0.8, 1.8, creek_width / 2 + 1.6)
	add_child(sign)


## The weevil bursts through, the truck jumps, slow motion. touchdown()
## handles the landing.
func burst() -> void:
	if burst_done:
		return
	burst_done = true
	var director := get_parent() as ReelDirector
	var world := get_parent()
	var center := global_position + Vector3(0, 0.5, 0)

	# Planks blast skyward.
	for p in _planks:
		var up := Vector3(randf_range(-3, 3), randf_range(5, 10), randf_range(-3, 3))
		var tw := p.create_tween().set_parallel(true)
		tw.tween_property(p, "position", p.position + up, 0.5).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rotation", Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8)), 1.5)
		tw.chain().tween_property(p, "position:y", -2.0, 0.7).set_ease(Tween.EASE_IN)
	Fx.burst(world, center, Fx.WATER, 70, 16.0, 0.25, 1.6, 50.0, Vector3.UP, -12.0)
	Fx.burst(world, center, Fx.WOOD, 30, 12.0, 0.2, 1.4, 70.0)
	Fx.puff(world, center + Vector3(0, 2, 0), Color(Fx.WATER, 0.75), 7.0, 1.2)
	Fx.shake(self, 0.45, 0.6)
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("boom", -4.0, "SFX", 0.05)
		sfx.movie("chitter", 4.0)

	# The bridge weevil itself: huge, just ahead and to the side of the jump.
	big = preload("res://enemies/grunt.tscn").instantiate()
	big.max_health = 8.0
	big.score_value = 1000
	big.stationary = true
	big.attack_range = 0.0
	big.telegraph_time = 999.0
	big.rise_time = 0.35
	big.scale = Vector3.ONE * 2.4
	big.position = global_position + global_basis * Vector3(2.2, 1.9, -7.0)  # up ahead, rearing over the gap
	if director:
		big.target = director.camera
		big.died.connect(director._on_enemy_died)
		director.get_node("Enemies").add_child(big)
		director.hud.hide_line()  # keep the slow-motion shot clear
		PhoneHost.notify_all(SaucerProto.Ev.VOICE, SaucerProto.Voice.HANG_ON)
	else:
		world.add_child(big)

	await get_tree().create_timer(slowmo_delay, false).timeout
	Fx.slowmo(self, slowmo_factor, slowmo_seconds)


## The truck slams back down on the far bank (a CALL rail event at the
## point where the path touches down).
func touchdown() -> void:
	if landed_done:
		return
	landed_done = true
	var director := get_parent() as ReelDirector
	Fx.shake(self, 0.5, 0.5)
	var sfx := get_node_or_null("/root/Sfx")
	if sfx:
		sfx.play("boom", -12.0, "SFX", 0.1)
	if director:
		var p := director.camera.global_position
		Fx.burst(get_parent(), Vector3(p.x, 0.3, p.z), Fx.DIRT, 24, 6.0, 0.2, 0.8, 80.0)
		Fx.puff(get_parent(), Vector3(p.x, 0.5, p.z), Color(Fx.DIRT, 0.6), 4.0, 0.8)
	landed.emit()
	# If nobody brought it down, the bridge weevil slinks back into the creek.
	await get_tree().create_timer(1.5, false).timeout
	if is_instance_valid(big) and not big.is_dead():
		if director:
			director.say("DR. CROSS", "It's going back under! Keep moving!", 2.0, true)
		big.remove_from_group("enemies")
		big.active = false
		var tw := big.create_tween()
		tw.tween_property(big, "position:y", big.position.y - 6.0, 1.2).set_ease(Tween.EASE_IN)
		tw.tween_callback(big.queue_free)


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi
