extends Node
## Civil Defense supply drops (power-ups) and the slower pacing.
##   godot --headless res://tests/powerup_test.tscn

var reel: ReelDirector
var _failures := 0


func _ready() -> void:
	reel = preload("res://scenes/night_02.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	await _secs(0.3)

	# Slower pacing reaches the weevils.
	await _until(func() -> bool: return not get_tree().get_nodes_in_group("enemies").is_empty(), 30.0)
	var e: EnemyBase = get_tree().get_nodes_in_group("enemies")[0]
	_check(is_equal_approx(e.telegraph_time, 2.5 * reel.telegraph_scale) or is_equal_approx(e.telegraph_time, 1.8 * reel.telegraph_scale),
		"weevils wind up slower (%.2fs)" % e.telegraph_time)

	# A crate falls into view and can be shot.
	var d := reel.drop_supply(SupplyDrop.Kind.SPEED_LOADER)
	await _secs(1.0)
	var cam := reel.camera
	_check(not cam.is_position_behind(d.global_position) and get_viewport().get_visible_rect().has_point(cam.unproject_position(d.global_position)),
		"the crate is on screen while it falls")
	# Shoot it with player 1's real gun.
	GunInput.set_aim_uv(0, cam.unproject_position(d.global_position) / get_viewport().get_visible_rect().size)
	GunInput.press_fire(0)
	await _secs(0.2)
	_check(not is_instance_valid(d), "shooting the crate collects it")
	_check(reel.guns[0].infinite, "Speed Loader: endless shots")
	var ammo := reel.guns[0].ammo
	for i in 10:
		GunInput.press_fire(0)
		await get_tree().process_frame
	_check(reel.guns[0].ammo == ammo, "firing doesn't use ammo (%d)" % reel.guns[0].ammo)
	_check(reel.hud._banner_label.visible and reel.hud._banner_label.text.begins_with("SPEED LOADER"), "HUD shows the timer: %s" % reel.hud._banner_label.text)
	reel._speed_until[0] = reel._clock
	await _secs(0.1)
	_check(not reel.guns[0].infinite and not reel.hud._banner_label.visible, "it wears off")

	# A flare slows every pod.
	var b := reel.drop_supply(SupplyDrop.Kind.BUG_BOMB)
	b.receive_hit(1.0, 0, false, Vector3.ZERO)
	_check(EnemyBase.time_mult < 1.0, "a flare slows the pods")
	reel._bomb_until = reel._clock
	await _secs(0.1)
	_check(is_equal_approx(EnemyBase.time_mult, 1.0), "and wears off")

	# First Aid heals whoever is worst off.
	reel.set_player_active(1, true)
	await _secs(0.1)
	reel.players[1].hearts = 1
	var a := reel.drop_supply(SupplyDrop.Kind.FIRST_AID)
	a.receive_hit(1.0, 0, false, Vector3.ZERO)
	_check(reel.players[1].hearts == 3 and reel.players[0].hearts == reel.max_hearts, "First Aid patches up the hurt player (P2 hearts %d)" % reel.players[1].hearts)

	# A crate nobody shoots drifts away.
	var m := reel.drop_supply(SupplyDrop.Kind.FIRST_AID)
	m.fall_time = 0.3
	await _secs(0.6)
	_check(not is_instance_valid(m), "a missed crate falls out of view")
	await _until(func() -> bool: return "Civil Defense" in " ".join(reel.lines_said), 25.0)
	_check(reel.lines_said.size() > 0 and "Civil Defense" in " ".join(reel.lines_said), "Dr. Cross explains the first drop")

	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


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
