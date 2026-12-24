extends Node
## Ducking into cover (phone pointed at the floor, or Space on the keyboard).
##   godot --headless res://tests/cover_test.tscn

var reel: ReelDirector
var _failures := 0


func _ready() -> void:
	Engine.time_scale = 2.0
	reel = preload("res://scenes/night_02.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	await _secs(0.3)
	var base_y := reel.camera.position.y
	_check(reel.tailgate != null and reel.tailgate.get_child_count() >= 4, "the truck's tailgate is built under the view")

	for i in 3:
		GunInput.press_fire(0)
	await _secs(0.1)
	_check(reel.guns[0].ammo == 3, "fired three shots (ammo %d)" % reel.guns[0].ammo)

	GunInput.set_ducking(0, true)
	await _secs(0.6)
	_check(reel.is_ducking(0) and not reel.guns[0].enabled, "ducking puts the gun away")
	_check(reel.hud.p[0].ducking, "HUD shows IN COVER instead of the crosshair")
	_check(reel.guns[0].ammo == 6, "the gun is topped up behind cover (ammo %d)" % reel.guns[0].ammo)
	_check(reel.camera.position.y < base_y - 0.7, "the view drops behind the tailgate (%.2f m)" % (base_y - reel.camera.position.y))
	GunInput.press_fire(0)
	await _secs(0.05)
	_check(reel.guns[0].ammo == 6, "can't shoot from cover")

	# Wait for a real weevil, then let it swing while we're down.
	await _until(func() -> bool: return not get_tree().get_nodes_in_group("enemies").is_empty(), 30.0)
	var enemy: EnemyBase = get_tree().get_nodes_in_group("enemies")[0]
	var hearts: int = reel.players[0].hearts
	enemy.attacked.emit(enemy)
	_check(reel.players[0].hearts == hearts and reel.players[0].dodges == 1, "an attack goes over your head while ducked")

	GunInput.set_ducking(0, false)
	await _secs(0.5)
	_check(not reel.is_ducking(0) and reel.guns[0].enabled, "raising the phone pops you back up, gun ready")
	_check(absf(reel.camera.position.y - base_y) < 0.01, "the view comes back up")
	if is_instance_valid(enemy):
		enemy.attacked.emit(enemy)
		_check(reel.players[0].hearts == hearts - 1, "standing up, attacks hurt again")

	# Co-op: the view only drops when everyone is down.
	reel.set_player_active(1, true)
	await _secs(0.1)
	GunInput.set_ducking(0, true)
	await _secs(0.5)
	_check(absf(reel.camera.position.y - base_y) < 0.01 and not reel.guns[0].enabled and reel.guns[1].enabled,
		"co-op: one player ducking hides their gun but the view stays up")
	GunInput.set_ducking(1, true)
	await _secs(0.5)
	_check(reel.camera.position.y < base_y - 0.7, "co-op: both down drops the view")
	GunInput.set_ducking(0, false)
	GunInput.set_ducking(1, false)
	await _secs(0.3)

	var stats := reel.get_stats()
	_check(stats.cover > 0.0 and stats.cover < 1.0, "time in cover is tracked (%d%%)" % roundi(stats.cover * 100.0))
	var t := {"hits": 9, "shots": 10, "continues": 0, "hearts_lost": 0, "cover": 0.1}
	_check(reel._critic_stars(t, 1) == 4, "a brave, sharp run gets four stars")
	t.cover = 0.6
	_check(reel._critic_stars(t, 1) == 3, "hiding most of the picture costs the fourth star")
	_check(reel.lines_said.size() >= 0 and FileAccess.file_exists("res://audio/whoosh.wav"), "dodge whoosh is in the sound kit")

	print("DONE failures=%d" % _failures)
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures > 0 else 0)


func _secs(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0 / Engine.time_scale)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _until(cond: Callable, timeout: float) -> void:
	var t := 0.0
	while not cond.call() and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
