extends Node
## Townsfolk rescue rules: a chaser grabs and drags off a townsperson if
## nobody helps; shooting the chaser frees them; shooting them is a penalty.
##   godot --headless res://tests/townsfolk_test.tscn

var reel: ReelDirector
var _failures := 0


func _ready() -> void:
	Engine.time_scale = 3.0
	reel = load("res://scenes/night_05.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	await _secs(0.5)
	reel.runner.stop()
	reel.runner.set_process(false)

	# 1) Nobody helps: grabbed, then dragged off.
	var a := _spawn(Vector3(6, 0, -14))
	await _until(func() -> bool: return not is_instance_valid(a.t) or a.t.state == Townsfolk.State.GRABBED, 12.0)
	_check(is_instance_valid(a.t) and a.t.state == Townsfolk.State.GRABBED and a.e._grabbing, "the pod catches up and grabs them")
	var ring: Dictionary = a.e.ring_info()
	_check(ring.visible, "the grabbing pod shows a closing ring")
	await _until(func() -> bool: return not is_instance_valid(a.t) or a.t.state == Townsfolk.State.LOST, 12.0)
	_check(reel.townsfolk_lost == 1, "they're dragged off when the ring closes (lost %d)" % reel.townsfolk_lost)
	_check(reel.players[0].hearts == reel.max_hearts, "a grab doesn't hurt the player")

	# 2) Shoot the pod: they're released and make it to the truck.
	var b := _spawn(Vector3(-6, 0, -14))
	await _until(func() -> bool: return not is_instance_valid(b.t) or b.t.state == Townsfolk.State.GRABBED, 12.0)
	b.e.receive_hit(99.0, 0, true, b.e.aim_point())
	_check(b.t.state == Townsfolk.State.RUN, "shooting the pod frees them")
	await _until(func() -> bool: return not is_instance_valid(b.t) or b.t.state == Townsfolk.State.SAFE, 12.0)
	_check(reel.townsfolk_saved == 1, "they reach the truck: saved")

	# 3) Shooting a townsperson costs points and Gus scolds you.
	reel.score = 2000
	var c := _spawn(Vector3(0, 0, -16), false)
	c.t.receive_hit(1.0, 0, false, Vector3.ZERO)
	_check(reel.score == 1500 and reel.players[0].townsfolk_shot == 1, "shooting a townsperson: -500 (score %d)" % reel.score)
	await _until(func() -> bool: return " ".join(reel.lines_said).contains("PERSON, friend"), 6.0)
	_check(" ".join(reel.lines_said).contains("PERSON, friend"), "Gus tells you off")
	var stars := reel._critic_stars({"hits": 9, "shots": 10, "continues": 0, "hearts_lost": 0, "cover": 0.0, "townsfolk_shot": 1}, 1)
	_check(stars == 3, "shooting townsfolk costs the fourth star")

	# 4) An impostor: walks (doesn't run), its eyes glint, nobody chases it,
	# and it turns into a pod person close to the truck.
	var total_before := reel.townsfolk_total
	var imp := _spawn(Vector3(1, 0, -18), false, true)
	var p0: Vector3 = imp.t.global_position
	var glinted := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 700 and is_instance_valid(imp.t):
		glinted = glinted or imp.t._eye_mat.emission_energy_multiplier > 0.5
		await get_tree().process_frame
	var walked: float = imp.t.global_position.distance_to(p0) if is_instance_valid(imp.t) else 99.0
	_check(walked > 0.4 and walked < 4.0, "the impostor strolls toward the truck (%.1f m in ~2 s game time)" % walked)
	_check(reel.townsfolk_total == total_before, "impostors don't count as townsfolk to rescue")
	_check(not imp.t.huntable(), "pods don't chase impostors")
	await _until(func() -> bool: glinted = glinted or (is_instance_valid(imp.t) and imp.t._eye_mat.emission_energy_multiplier > 0.5); return not is_instance_valid(imp.t), 15.0)
	_check(glinted, "its eyes catch the light now and then")
	var turned := false
	for n in get_tree().get_nodes_in_group("enemies"):
		if n.wave == 50 and n.global_position.distance_to(reel.camera.global_position) < 9.0:
			turned = true
	_check(turned, "up close it turns into a pod person")
	for n in get_tree().get_nodes_in_group("enemies"):
		n.receive_hit(99.0, 0, true, Vector3.ZERO)

	# 5) Spotting one: shoot it before it turns - points, no scolding.
	reel.score = 1000
	var shot_before: int = reel.players[0].townsfolk_shot
	var imp2 := _spawn(Vector3(-1, 0, -18), false, true)
	imp2.t.receive_hit(1.0, 0, false, Vector3.ZERO)
	await _secs(0.1)
	_check(reel.score == 1300 and reel.players[0].townsfolk_shot == shot_before and reel.pods_spotted == 1, "shooting an impostor: +300, not a penalty (score %d)" % reel.score)
	_check(not is_instance_valid(imp2.t), "it bursts like a pod")

	print("DONE failures=%d" % _failures)
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures > 0 else 0)


func _spawn(offset: Vector3, chased := true, impostor := false) -> Dictionary:
	var sp := EnemySpawner.new()
	sp.wave = 50
	sp.townsfolk = true
	sp.impostor = impostor
	sp.chaser = load("res://enemies/grunt.tscn") if chased else null
	sp.chase_gap = 3.0
	add_child(sp)
	sp.global_position = reel.camera.global_position + offset - Vector3(0, reel.camera.global_position.y, 0)
	var before := get_tree().get_nodes_in_group("townsfolk").size()
	reel._spawn_townsfolk(sp)
	var folk := get_tree().get_nodes_in_group("townsfolk")
	var t: Townsfolk = folk[folk.size() - 1]
	var e: EnemyBase = null
	for n in get_tree().get_nodes_in_group("enemies"):
		if n.prey == t:
			e = n
	return {"t": t, "e": e}


func _secs(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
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
