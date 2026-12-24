extends Node
## Two-player co-op playthrough of Reel 1.
## Player 2 drops in, gets knocked out while player 1 keeps playing, buys a
## ticket with their own trigger, then both players shoot through the reel.
##   godot --headless res://tests/coop_test.tscn

const TIME_SCALE := 3.0

var reel: ReelDirector
var _t := 0.0
var _phase := 0
var _cd := [0.0, 0.0]
var _targets_seen := {}
var _failures := 0
var _done := false


func _ready() -> void:
	Engine.time_scale = TIME_SCALE
	reel = preload("res://scenes/night_02.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	reel.reel_finished.connect(_on_finished)
	await get_tree().process_frame
	reel.set_player_active(1, true)
	await get_tree().process_frame
	_check(reel.guns.size() == 2 and reel.guns[1].enabled, "player 2 drops in with their own gun")
	_check(reel.hud.p[1].active, "player 2's gauges appear on the HUD")
	reel.players[1].hearts = 1  # make player 2 go down first


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	for e in get_tree().get_nodes_in_group("enemies"):
		_targets_seen[(e as EnemyBase).target_player] = true
	if _t > 700.0:
		_check(false, "co-op reel finished in time (phase %d)" % _phase)
		_end()
		return

	match _phase:
		0:  # nobody shoots until player 2 is knocked out
			if reel.players[1].out:
				_check(not reel._game_over and reel.runner.is_processing(), "show goes on while only player 2 is out")
				_check(not reel.guns[1].enabled, "player 2's gun is off while out")
				var all_p1 := true
				for e in get_tree().get_nodes_in_group("enemies"):
					if (e as EnemyBase).target_player != 0:
						all_p1 = false
				_check(all_p1, "enemies switch to player 1 when player 2 is out")
				GunInput.press_fire(1)  # player 2 buys another ticket
				_phase = 1
		1:
			if not reel.players[1].out:
				_check(reel.players[1].continues == 1 and reel.players[1].hearts == reel.max_hearts, "player 2 continues with their own trigger")
				_check(reel.players[0].continues == 0, "player 1's tickets aren't charged")
				_phase = 2
		2:
			_bot(delta)


func _bot(delta: float) -> void:
	var enemies := _visible_enemies()
	for pid in 2:
		if reel.players[pid].out:
			GunInput.press_fire(pid)
			continue
		_cd[pid] -= delta
		if _cd[pid] > 0.0:
			continue
		var g: Gun = reel.guns[pid]
		if g.ammo <= 0:
			if not g.is_reloading():
				GunInput.press_reload(pid)
			continue
		if enemies.is_empty():
			continue
		var e: Node3D = enemies[mini(pid, enemies.size() - 1)]
		var screen := reel.camera.unproject_position(e.aim_point())
		GunInput.set_aim_uv(pid, screen / get_viewport().get_visible_rect().size)
		GunInput.press_fire(pid)
		_cd[pid] = 0.2


func _visible_enemies() -> Array:
	var list := []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as EnemyBase
		var p := e.aim_point()
		if e.is_dead() or e.is_hidden() or reel.camera.is_position_behind(p) or not reel.camera.is_position_in_frustum(p):
			continue
		list.append(e)
	list.sort_custom(func(a, b) -> bool:
		return reel.camera.global_position.distance_to(a.aim_point()) < reel.camera.global_position.distance_to(b.aim_point()))
	if list.is_empty():
		for n in get_tree().get_nodes_in_group("practice_targets"):
			var p: Vector3 = n.aim_point()
			if not reel.camera.is_position_behind(p) and reel.camera.is_position_in_frustum(p):
				list.append(n)
	return list


func _on_finished(stats: Dictionary) -> void:
	print("STATS ", stats)
	_check(stats.players.size() == 2, "end card reports both players")
	var both_scored: bool = stats.players.size() == 2 and stats.players[0].kills > 0 and stats.players[1].kills > 0
	_check(both_scored, "both players got kills")
	_check(stats.kills >= 15, "all 15 grunts killed (%d)" % stats.kills)
	_check(_targets_seen.has(0) and _targets_seen.has(1), "enemies went after both players")
	_check(reel.players[0].hearts_lost > 0, "player 1 took hits from their own attackers")
	_end()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1


func _end() -> void:
	_done = true
	print("DONE failures=%d" % _failures)
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures > 0 else 0)
