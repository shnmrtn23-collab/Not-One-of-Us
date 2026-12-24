extends Node
## Headless playthrough of Reel 2 by a bot, down either fork.
##   godot --headless res://tests/night_05_test.tscn        (long way, depot)
##   godot --headless res://tests/night_05_short_test.tscn  (shoots the padlock)

const TIME_SCALE := 3.0
const TIMEOUT := 800.0

@export var shortcut := false

var reel: ReelDirector
var _t := 0.0
var _fire_cd := 0.0
var _done := false
var _failures := 0
var _saw_grab := false


func _ready() -> void:
	Engine.time_scale = TIME_SCALE
	reel = load("res://scenes/night_05.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	reel.reel_finished.connect(_on_finished)


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t > TIMEOUT:
		_check(false, "reel finished before timeout (progress %.1f / %.1f, waiting wave %d)" % [reel.runner.progress, reel.runner.get_length(), reel._waiting_wave])
		for n in get_tree().get_nodes_in_group("enemies"):
			var e := n as EnemyBase
			var q := PhysicsRayQueryParameters3D.create(reel.camera.global_position, e.aim_point())
			q.collide_with_areas = true
			var hit := reel.camera.get_world_3d().direct_space_state.intersect_ray(q)
			print("  stuck enemy wave %d at %s hidden %s rising %s tele %.2f visible %s ray %s" % [e.wave, e.global_position, e.is_hidden(), e._rising, e._telegraph_t, _visible(e.aim_point()), hit.get("collider")])
		print("  camera at %s looking %s head quat %s, runner rot %s, cam pos local %s" % [reel.camera.global_position, -reel.camera.global_basis.z, reel.runner.head.quaternion, reel.runner.global_rotation_degrees, reel.camera.position])
		for n in get_tree().get_nodes_in_group("townsfolk"):
			print("  stuck townsfolk wave %d at %s state %d" % [n.wave, n.global_position, n.state])
		_end()
		return
	for n in get_tree().get_nodes_in_group("townsfolk"):
		if n.state == Townsfolk.State.GRABBED:
			_saw_grab = true
	if reel._game_over:
		GunInput.press_fire(0)
		return
	_fire_cd -= delta
	if _fire_cd > 0.0 or _t < 2.0:
		return
	if reel.gun.ammo <= 0:
		if not reel.gun.is_reloading():
			GunInput.press_reload(0)
		return
	var target := _pick_target()
	if target:
		var screen := reel.camera.unproject_position(target.aim_point())
		GunInput.set_aim_uv(0, screen / get_viewport().get_visible_rect().size)
		GunInput.press_fire(0)
		_fire_cd = 0.15


func _visible(p: Vector3) -> bool:
	return not reel.camera.is_position_behind(p) and reel.camera.is_position_in_frustum(p)


func _pick_target() -> Node3D:
	# The padlock first, if we're going for the shortcut.
	if shortcut and not reel.branch_decided:
		var gate := reel.get_node("SiloGate") as SiloGate
		var lock: TowerBrace = gate._lock
		if not lock.done and _visible(lock.global_position) and reel.camera.global_position.distance_to(lock.global_position) < 48.0:
			return lock
	var best: EnemyBase = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as EnemyBase
		if e == null or e.is_dead() or e.is_hidden() or not _visible(e.aim_point()):
			continue
		var d := reel.camera.global_position.distance_to(e.aim_point())
		if e._grabbing:
			d -= 100.0  # save the hostage first
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		for n in get_tree().get_nodes_in_group("practice_targets"):
			if _visible(n.aim_point()):
				return n
	return best


func _on_finished(stats: Dictionary) -> void:
	print("STATS ", stats)
	print("REEL LENGTH %.0f game seconds" % _t)
	_check(stats.finished, "the reel reaches its end card")
	_check(stats.took_shortcut == shortcut, "took the %s route" % ("shortcut" if shortcut else "long"))
	_check(stats.townsfolk_total >= (9 if shortcut else 11), "townsfolk came out to be rescued (%d)" % stats.townsfolk_total)
	_check(stats.townsfolk_saved >= stats.townsfolk_total / 2, "the bot saved most of them (%d of %d, %d lost, %d shot)" % [stats.townsfolk_saved, stats.townsfolk_total, stats.townsfolk_lost, stats.townsfolk_shot])
	_check(stats.kills >= 20, "pods killed (%d)" % stats.kills)
	_check(stats.impostors >= (2 if shortcut else 4), "pods disguised as townsfolk came out (%d, %d spotted)" % [stats.impostors, stats.pods_spotted])
	var said := "\n".join(reel.lines_said)
	print(said)
	_check(reel.lines_said[0].begins_with("GUS: Main Street"), "opens on Main Street")
	_check(said.contains("NOT the townsfolk"), "Dr. Cross explains the rescue rule")
	_check(said.contains("throws no shadow"), "Dr. Cross explains how to spot a pod")
	_check((reel.get_node("NeonSign") as NeonSign).fallen or said.contains("two chains"), "the neon sign is hinted or dropped")
	if shortcut:
		_check((reel.get_node("SiloGate") as SiloGate).open, "the padlock was shot and the gate swung open")
		_check(said.contains("Shortcut it is"), "Gus takes the shortcut")
		_check(not said.contains("depot"), "no depot beats on the shortcut")
	else:
		_check(said.contains("go 'round by the depot"), "Gus takes the long way")
		_check(said.contains("midnight freight"), "depot ambush plays")
	_check((reel.get_node("FairGlimpse") as FairGlimpse).played, "ending: the town walks off toward the mill")
	_check(reel.film.get_burn() > 0.95, "the night ends on static")
	_check(reel.end_line.contains("COTTON MILL"), "end card teases Night 5")
	_end()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1


func _end() -> void:
	_done = true
	print("grab seen: %s" % _saw_grab)
	print("DONE failures=%d" % _failures)
	Engine.time_scale = 1.0
	get_tree().quit(1 if _failures > 0 else 0)
