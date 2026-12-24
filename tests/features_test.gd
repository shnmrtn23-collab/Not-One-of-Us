extends Node
## Checks the Milestone 3 pieces in isolation: film look, sound kit,
## burrower behavior, dynamite blast and HUD warning rings.
##   godot --headless res://tests/features_test.tscn

var _failures := 0
var cam: Camera3D


func _ready() -> void:
	var world := Node3D.new()
	add_child(world)
	cam = Camera3D.new()
	cam.position = Vector3(0, 2.2, 0)
	world.add_child(cam)
	cam.current = true

	_test_sound()
	_test_film()
	await _test_burrower(world)
	await _test_dynamite(world)
	await _test_dynamite_hint(world)
	await _test_water_tower(world)
	await _test_fence(world)
	await _test_bridge(world)
	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _test_sound() -> void:
	_check(AudioServer.get_bus_index("Movie") >= 0 and AudioServer.get_bus_index("SFX") >= 0, "Movie and SFX audio buses exist")
	var theme: AudioStreamWAV = Sfx.LOOPS["theme"]
	_check(theme.loop_mode == AudioStreamWAV.LOOP_FORWARD and theme.loop_end > 0, "music loops seamlessly")
	for s in Sfx.SOUNDS:
		Sfx.play(s)
	Sfx.movie("squelch")
	_check(Sfx.SOUNDS.size() == 35, "all 35 sound effects load and play")


func _test_film() -> void:
	var film: CanvasLayer = preload("res://ui/film_layer.gd").new()
	add_child(film)
	_check(is_equal_approx(film.get_amount(), 1.0), "film look starts fully black-and-white")
	film.set_amount(0.0)
	_check(is_equal_approx(film.get_amount(), 0.0), "film look can switch to color (for the finale)")
	film.queue_free()


func _test_burrower(world: Node3D) -> void:
	var b: EnemyBase = preload("res://enemies/burrower.tscn").instantiate()
	b.position = Vector3(1.5, 0, -30)  # out of range at first
	b.target = cam
	var attacks := [0]
	b.attacked.connect(func(_e) -> void: attacks[0] += 1)
	world.add_child(b)
	await _frames(10)
	_check(b.is_hidden() and not b.receive_hit(1, 0, false, Vector3.ZERO), "burrower waits underground and can't be shot")

	b.position.z = -10  # the truck arrives
	await _until(func() -> bool: return not b.is_hidden() and b.is_telegraphing(), 2.0)
	_check(not b.is_hidden() and b.is_telegraphing(), "burrower bursts up and starts its warning ring")
	_check(b.ring_info().visible, "its ring is drawn by the HUD")
	await _until(func() -> bool: return attacks[0] > 0, 3.0)
	_check(attacks[0] == 1, "burrower bites when its ring closes")
	await _frames(25)
	_check(b.is_hidden(), "then dives back underground")
	await _until(func() -> bool: return not b.is_hidden(), 3.0)
	_check(not b.is_hidden(), "and pops up again")
	await _until(func() -> bool: return b.is_telegraphing(), 1.0)
	var died := [false]
	b.died.connect(func(_e, _k, weak) -> void: died[0] = weak)
	b.receive_hit(1.0, 0, true, Vector3.ZERO)
	_check(b.is_dead() and died[0], "one shot to the head kills it")
	await _frames(5)


func _test_dynamite(world: Node3D) -> void:
	var crate: DynamiteCrate = DynamiteCrate.new()
	crate.position = Vector3(0, 0, -15)
	world.add_child(crate)
	var near: Array[EnemyBase] = []
	for x in [-3.0, 0.0, 3.0]:
		var g: EnemyBase = preload("res://enemies/grunt.tscn").instantiate()
		g.position = Vector3(x, 0, -17)
		g.target = cam
		world.add_child(g)
		near.append(g)
	var far: EnemyBase = preload("res://enemies/grunt.tscn").instantiate()
	far.position = Vector3(0, 0, -30)
	far.target = cam
	world.add_child(far)
	await _frames(40)

	var result := [-1, -1]
	crate.exploded.connect(func(p: int, k: int) -> void: result[0] = p; result[1] = k)
	# Shoot it for real: a ray from the camera through the crate.
	var gun := Gun.new()
	gun.player_id = 1
	add_child(gun)
	gun.camera = cam
	GunInput.set_aim_uv(1, cam.unproject_position(crate.global_position + Vector3(0, 0.6, 0)) / get_viewport().get_visible_rect().size)
	GunInput.press_fire(1)
	await _frames(4)
	var all_dead := near.all(func(g: EnemyBase) -> bool: return g.is_dead())
	_check(result[1] == 3 and result[0] == 1, "shooting the crate blasts the 3 nearby weevils for player 2 (kills %d)" % result[1])
	_check(all_dead and not far.is_dead(), "weevils outside the blast survive")


func _test_dynamite_hint(world: Node3D) -> void:
	# A stand-in director that just records what gets said.
	var gs := GDScript.new()
	gs.source_code = "extends Node3D\nvar _finished := false\nvar runner := {\"moving\": false}\nvar said: Array = []\nfunc say(who, text, _s = 0.0, _r = false, _i = false, _w = 3.5):\n\tsaid.append(text)\n"
	gs.reload()
	var fake: Node3D = Node3D.new()
	fake.set_script(gs)
	world.add_child(fake)
	var crate := DynamiteCrate.new()
	fake.add_child(crate)
	crate.start_hint(0.2)
	await get_tree().create_timer(0.4).timeout
	_check(fake.said.size() == 1 and String(fake.said[0]).contains("DYNAMITE"), "scientist yells about dynamite nobody has shot")
	var crate2 := DynamiteCrate.new()
	fake.add_child(crate2)
	crate2.start_hint(0.2)
	crate2.explode(0)
	await get_tree().create_timer(0.4).timeout
	_check(fake.said.size() == 1, "no nag once it's blown")


func _test_water_tower(world: Node3D) -> void:
	var tower := WaterTower.new()
	tower.position = Vector3(-10, 0, -40)  # falls along +X, across x = -10..5
	world.add_child(tower)
	var in_path: Array[EnemyBase] = []
	for x in [-4.0, 0.0, 3.0]:
		var g: EnemyBase = preload("res://enemies/grunt.tscn").instantiate()
		g.position = Vector3(x, 0, -40.5)
		g.target = cam
		g.active = false
		world.add_child(g)
		in_path.append(g)
	var safe: EnemyBase = preload("res://enemies/grunt.tscn").instantiate()
	safe.position = Vector3(0, 0, -50)
	safe.target = cam
	safe.active = false
	world.add_child(safe)
	await _frames(40)
	var result := [-1, -1]
	tower.toppled.connect(func(p: int, k: int) -> void: result[0] = p; result[1] = k)
	var braces := tower.find_children("*", "TowerBrace", true, false)
	_check(braces.size() == 3, "water tower has three braces")
	braces[0].receive_hit(1, 1, false, Vector3.ZERO)
	braces[1].receive_hit(1, 1, false, Vector3.ZERO)
	await _frames(5)
	_check(not tower.fallen and tower.braces_left == 1, "two braces down, tower still standing")
	braces[2].receive_hit(1, 1, false, Vector3.ZERO)
	await _until(func() -> bool: return result[1] >= 0, 3.0)
	_check(result[1] == 3 and result[0] == 1, "tower crushes the 3 weevils in its path for player 2 (kills %d)" % result[1])
	_check(not safe.is_dead(), "weevils outside the fall line survive")


func _test_fence(world: Node3D) -> void:
	var fence := FenceGate.new()
	fence.position = Vector3(0, 0, -12)
	world.add_child(fence)
	await _frames(2)
	var board: Node3D = fence.get_child(0)
	var before := board.position
	fence.smash()
	await get_tree().create_timer(0.3).timeout
	_check(fence.smashed and board.position.distance_to(before) > 1.0, "truck smashes through the fence and the boards fly")


func _test_bridge(world: Node3D) -> void:
	var bridge := CreekBridge.new()
	bridge.position = Vector3(0, 0, -20)
	bridge.slowmo_seconds = 2.0  # long enough that a busy machine can't skip past it
	world.add_child(bridge)
	await _frames(2)
	var base := Engine.time_scale
	bridge.burst()
	await _frames(3)
	_check(bridge.big != null and is_instance_valid(bridge.big), "a pod hulk bursts up through the bridge")
	# Watch every frame for the dip instead of sampling once at a fixed moment.
	var lowest := base
	var until := Time.get_ticks_msec() + int((bridge.slowmo_delay + bridge.slowmo_seconds + 1.0) * 1000.0)
	while Time.get_ticks_msec() < until and lowest >= base * 0.5:
		await get_tree().process_frame
		lowest = minf(lowest, Engine.time_scale)
	_check(lowest < base * 0.5, "time slows down mid-jump (%.2fx)" % lowest)
	var back_by := Time.get_ticks_msec() + int((bridge.slowmo_seconds + 2.0) * 1000.0)
	while Time.get_ticks_msec() < back_by and not is_equal_approx(Engine.time_scale, base):
		await get_tree().process_frame
	_check(is_equal_approx(Engine.time_scale, base), "and comes back to normal speed")
	bridge.big.target = cam
	bridge.touchdown()
	_check(bridge.landed_done, "the truck lands on the far bank")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _until(cond: Callable, seconds: float) -> void:
	var t := 0.0
	while t < seconds and not cond.call():
		await get_tree().process_frame
		t += get_process_delta_time()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
