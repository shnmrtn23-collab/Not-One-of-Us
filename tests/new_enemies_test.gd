extends Node
## The six newer enemies: hound, shield pod, splitter, crows, dropper, caller.
##   godot --headless res://tests/new_enemies_test.tscn

var reel: ReelDirector
var _failures := 0


func _ready() -> void:
	Engine.time_scale = 2.0
	reel = load("res://scenes/night_02.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	await _secs(0.5)
	reel.runner.stop()
	reel.runner.set_process(false)
	_clear()
	reel.players[0].hearts = 99

	# Hound: fast, swings out wide, one hit.
	var h := _spawn("res://enemies/pod_hound.tscn", Vector3(0, 0, -22))
	var xs: Array[float] = []
	for i in 30:
		await _secs(0.1)
		xs.append(reel.camera.to_local(h.global_position).x)
	var spread: float = xs.max() - xs.min()
	_check(spread > 2.0, "hound swings out toward the edges (%.1f m side to side)" % spread)
	_check(reel.camera.global_position.distance_to(h.global_position) < 18.0, "hound closes in fast")
	h.receive_hit(1.0, 0, false, Vector3.ZERO)
	_check(h.is_dead(), "one hit drops a hound")
	_check(" ".join(reel.lines_said).contains("old Blue"), "Gus calls out the first hound")

	# Shield pod: the door soaks shots, then falls away.
	var s := _spawn("res://enemies/shield_pod.tscn", Vector3(0, 0, -12))
	await _secs(0.6)
	var hp0: float = s.health
	for i in 4:
		s.hit_door(1.0, 0, Vector3.ZERO)
	_check(s.health == hp0 and s.door_hp > 0.0, "the door takes the hits, not the pod")
	s.hit_door(1.0, 0, Vector3.ZERO)
	_check(s._door == null, "enough hits knock the door away")
	s.receive_hit(9.0, 0, true, Vector3.ZERO)

	# Splitter: bursts into two runts.
	_clear()
	await _secs(0.3)
	var sp := _spawn("res://enemies/splitter.tscn", Vector3(0, 0, -12))
	await _secs(0.6)
	sp.receive_hit(9.0, 0, false, Vector3.ZERO)
	await _secs(0.3)
	var runts := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.scale.x < 0.7:
			runts += 1
	_check(runts == 2, "a splitter bursts into two runts (%d)" % runts)
	_clear()

	# Crow: one hit, flies at eye level.
	var c := _spawn("res://enemies/pod_crow.tscn", Vector3(4, 3, -20))
	await _secs(1.0)
	_check(absf(c.global_position.y - reel.camera.global_position.y) < 3.0, "crows fly at eye level")
	c.receive_hit(1.0, 0, false, Vector3.ZERO)
	_check(c.is_dead(), "one hit drops a crow")

	# Dropper: hangs until you're close, then drops.
	var d := _spawn("res://enemies/dropper.tscn", Vector3(0, 6, -24))
	await _secs(0.4)
	_check(d.hanging and d.global_position.y > 4.0, "the dropper hangs from above")
	d.drop_range = 30.0
	await _secs(1.0)
	_check(not d.hanging and d.global_position.y < 0.5, "it drops when you get close")
	d.receive_hit(9.0, 0, true, Vector3.ZERO)

	# Caller: screams up more pods; hurts nobody.
	_clear()
	await _secs(0.3)
	var hearts: int = reel.players[0].hearts
	var cl := _spawn("res://enemies/caller.tscn", Vector3(0, 0, -12))
	await _until(func() -> bool: return get_tree().get_nodes_in_group("enemies").size() > 1, 12.0)
	_check(get_tree().get_nodes_in_group("enemies").size() >= 3, "the caller's scream calls up more pods")
	_check(reel.players[0].hearts == hearts, "the scream itself doesn't hurt")
	cl.receive_hit(3.0, 0, true, Vector3.ZERO)
	_check(cl.is_dead(), "a shot to the throat sac silences it")
	print("DONE failures=%d" % _failures)
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures > 0 else 0)


func _spawn(path: String, offset: Vector3) -> EnemyBase:
	var sp := EnemySpawner.new()
	sp.wave = 80
	sp.enemy_scene = load(path)
	add_child(sp)
	var base := reel.camera.global_position
	base.y = 0.0
	sp.global_position = base + offset
	reel._spawn_from(sp)
	var found: EnemyBase = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_script() == sp.enemy_scene.instantiate().get_script():
			found = e
	return found


func _clear() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()


func _secs(t: float) -> void:
	var end := Time.get_ticks_msec() + int(t * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _until(cond: Callable, timeout: float) -> void:
	var end := Time.get_ticks_msec() + int(timeout * 1000.0)
	while not cond.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
