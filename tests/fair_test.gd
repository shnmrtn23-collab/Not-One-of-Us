extends Node
## Reel 3's new rules: spit globs, Hall of Mirrors reflections, coaster
## rammers, the Ferris wheel roll and the shooting-gallery prize.
##   godot --headless res://tests/fair_test.tscn

var reel: ReelDirector
var _failures := 0
var _glob: SpitGlob = null


func _ready() -> void:
	Engine.time_scale = 2.0
	reel = load("res://scenes/night_07.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	await _secs(0.5)
	reel.runner.stop()
	reel.runner.set_process(false)
	var cam := reel.camera

	# 1) A spitter winds up and spits; the glob hits if nobody shoots it.
	var sp := _spawn("res://enemies/spitter.tscn", Vector3(2, 0, -12))
	sp.spat.connect(func(g: Node3D) -> void: _glob = g)
	await _until(func() -> bool: return _glob != null, 10.0)
	_check(_glob != null, "the spitter spits a glob")
	var glob: SpitGlob = _glob
	var hearts: int = reel.players[0].hearts
	await _until(func() -> bool: return not is_instance_valid(glob), 5.0)
	_check(reel.players[0].hearts == hearts - 1, "an unshot glob costs a heart")
	# 2) Shoot the next one down.
	_glob = null
	await _until(func() -> bool: return _glob != null, 10.0)
	glob = _glob
	var score0 := reel.score
	glob.receive_hit(1.0, 0, false, glob.global_position)
	_check(reel.score == score0 + 25 and reel.players[0].hearts == hearts - 1, "shooting a glob pops it (+25, no damage)")
	# 3) Duck under the next one.
	_glob = null
	await _until(func() -> bool: return _glob != null, 10.0)
	glob = _glob
	GunInput.set_ducking(0, true)
	await _until(func() -> bool: return not is_instance_valid(glob), 5.0)
	_check(reel.players[0].hearts == hearts - 1 and reel.players[0].dodges >= 1, "ducking dodges a glob")
	GunInput.set_ducking(0, false)
	sp.receive_hit(99.0, 0, true, sp.aim_point())
	await _secs(0.3)

	# 4) Reflections: shooting one costs points; they never attack; they go
	#    when the real weevil of their wave is dead.
	var real := _spawn("res://enemies/grunt.tscn", Vector3(0, 0, -14), 77)
	var refl := _spawn("res://enemies/grunt.tscn", Vector3(-4, 0, -14), 77, true)
	var refl2 := _spawn("res://enemies/grunt.tscn", Vector3(4, 0, -14), 77, true)
	_check(refl.is_in_group("decoys") and not refl.is_in_group("enemies"), "reflections aren't real enemies")
	await _secs(5.0)
	_check(not refl.is_telegraphing() and not refl2.is_telegraphing(), "reflections never wind up to attack")
	score0 = reel.score
	refl.receive_hit(1.0, 0, false, refl.aim_point())
	_check(reel.score == maxi(0, score0 - 50) and reel.players[0].mirrors_broken == 1, "shooting a reflection: -50, glass breaks")
	real.receive_hit(99.0, 0, true, real.aim_point())
	await _secs(1.5)
	_check(not is_instance_valid(refl2), "the leftover reflection vanishes once the real one is dead")

	# 5) A weevil on the coaster track rams you if it's still there.
	hearts = reel.players[0].hearts
	var rammer := _spawn("res://enemies/grunt.tscn", Vector3(0, -2.2, -6), 78)
	rammer.ram = true
	rammer.stationary = true
	reel.runner.set_process(true)
	reel.runner.moving = true
	reel.runner.speed = 6.0
	await _until(func() -> bool: return not is_instance_valid(rammer) or rammer.is_dead(), 6.0)
	reel.runner.stop()
	_check(reel.players[0].hearts == hearts - 1, "an unshot weevil on the track rams you")

	# 6) The Ferris wheel rolls over the plaza swarm.
	var wheel := reel.get_node("FerrisWheel") as FerrisWheel
	var victims := []
	for i in 4:
		var e := _spawn_at("res://enemies/grunt.tscn", wheel.global_position + Vector3(8 + i * 8, 0, 0), 79)
		e.active = false
		victims.append(e)
	await _secs(0.6)
	wheel.break_loose(0)
	await _secs(wheel.roll_time + 1.5)
	var dead := 0
	for e in victims:
		if not is_instance_valid(e) or e.is_dead():
			dead += 1
	_check(dead == 4, "the wheel flattens everything in its path (%d/4)" % dead)

	# 7) Knock down every duck for a prize.
	var gallery := reel.get_node("ShootingGallery") as ShootingGallery
	var drops_before: int = reel._drops_seen
	_check(get_tree().get_nodes_in_group("gallery_ducks").is_empty(), "the gallery's ducks can't be shot before the truck stops there")
	gallery.arm()
	for dk in get_tree().get_nodes_in_group("gallery_ducks"):
		dk.receive_hit(1.0, 0, false, Vector3.ZERO)
	await _secs(0.2)
	_check(gallery.prize_given and reel._drops_seen == drops_before + 1, "all ducks down wins a prize drop")

	print("DONE failures=%d" % _failures)
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures > 0 else 0)


func _spawn(path: String, offset: Vector3, wave := 70, decoy := false) -> EnemyBase:
	var p := reel.camera.global_position + offset
	p.y = maxf(0.0, p.y - reel.camera.global_position.y) if offset.y >= 0.0 else reel.camera.global_position.y + offset.y
	return _spawn_at(path, Vector3(p.x, 0.0 if offset.y >= 0.0 else p.y, p.z), wave, decoy)


func _spawn_at(path: String, at: Vector3, wave := 70, decoy := false) -> EnemyBase:
	var e := (load(path) as PackedScene).instantiate() as EnemyBase
	e.wave = wave
	e.target = reel.camera
	e.decoy = decoy
	e.position = at
	e.died.connect(reel._on_enemy_died)
	e.attacked.connect(reel._on_enemy_attacked)
	if decoy:
		e.decoy_shot.connect(reel._on_decoy_shot)
	if e.has_signal("spat"):
		e.spat.connect(reel._on_spat)
	reel._enemy_root.add_child(e)
	return e


func _secs(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _until(cond: Callable, timeout: float) -> void:
	var end := Time.get_ticks_msec() + int(timeout * 1000.0 / Engine.time_scale)
	while not cond.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
