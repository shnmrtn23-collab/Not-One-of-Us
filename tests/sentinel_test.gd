extends Node
## The robot guard's rules: armor shrugs off shots, the open visor doesn't,
## it calls up pod people every other shot, and it speeds up when hurt.
##   godot --headless res://tests/sentinel_test.tscn

var reel: ReelDirector
var _failures := 0


func _ready() -> void:
	Engine.time_scale = 3.0
	reel = load("res://scenes/night_07.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	await _secs(0.5)
	reel.runner.stop()
	reel.runner.set_process(false)
	for n in get_tree().get_nodes_in_group("enemies"):
		n.queue_free()
	var sp := EnemySpawner.new()
	sp.wave = 70
	sp.enemy_scene = load("res://enemies/sentinel.tscn")
	add_child(sp)
	sp.global_position = reel.camera.global_position + Vector3(0, -2.2, -26)
	reel._spawn_from(sp)
	await _secs(0.1)
	var s: Sentinel = null
	for n in get_tree().get_nodes_in_group("enemies"):
		if n is Sentinel:
			s = n
	_check(s != null and s.is_hidden(), "it starts below ground, hidden")
	s.receive_hit(3.0, 0, true, Vector3.ZERO)
	_check(s.health == s.max_health, "can't be hurt while it's still rising")
	await _until(func() -> bool: return not s.is_hidden(), 8.0)
	_check(not s.is_hidden(), "it rises up")
	var h0 := s.health
	s.receive_hit(1.0, 0, false, Vector3.ZERO)
	s.receive_hit(3.0, 0, true, Vector3.ZERO)  # visor, but shut
	_check(h0 - s.health < 0.2, "armor and the shut visor barely scratch it (%.2f)" % (h0 - s.health))
	await _until(func() -> bool: return s.visor_open(), 20.0)
	_check(s.visor_open(), "it walks up and opens its visor to charge")
	var t_before: float = s._telegraph_t
	h0 = s.health
	s.receive_hit(3.0, 0, true, Vector3.ZERO)
	_check(h0 - s.health >= 2.9, "a shot into the open visor hurts (%.1f)" % (h0 - s.health))
	_check(s._telegraph_t < t_before, "and knocks the charge back")
	var hearts: int = reel.players[0].hearts
	await _until(func() -> bool: return reel.players[0].hearts < hearts, 15.0)
	_check(reel.players[0].hearts == hearts - 1, "the ray costs a heart if you don't stop it")
	await _secs(0.3)
	var pods := 0
	for n in get_tree().get_nodes_in_group("enemies"):
		if n.wave == 70 and not n is Sentinel:
			pods += 1
	_check(pods == 2, "its first shot calls up two pod people (%d)" % pods)
	s.receive_hit(3.0 * 3.0, 0, true, Vector3.ZERO)
	await _until(func() -> bool: return s.visor_open(), 20.0)
	while s.health > s.max_health * 0.45 and s.visor_open():
		s.receive_hit(3.0, 0, true, Vector3.ZERO)
	await _until(func() -> bool: return s._enraged or s.health < s.max_health * 0.5, 2.0)
	_check(s._enraged, "below half health it gets angry (faster charge)")
	var killed := [false]
	s.died.connect(func(_e: EnemyBase, _k: int, w: bool) -> void: killed[0] = w)
	for i in 40:
		await _until(func() -> bool: return s.visor_open() or s.is_dead(), 20.0)
		if s.is_dead():
			break
		s.receive_hit(3.0, 0, true, Vector3.ZERO)
	_check(s.is_dead() and killed[0], "enough visor shots bring it down")
	print("DONE failures=%d" % _failures)
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures > 0 else 0)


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
