extends Node
## Headless playthrough of Night 3 (the County Fair) by a bot.
##   godot --headless res://tests/reel_02_test.tscn        (long way, depot)
##   godot --headless res://tests/reel_02_short_test.tscn  (shoots the padlock)

const TIME_SCALE := 3.0
const TIMEOUT := 800.0

@export var shortcut := false

var reel: ReelDirector
var _t := 0.0
var _fire_cd := 0.0
var _done := false
var _failures := 0
var _saw_grab := false
var _globs_seen := 0
var _globs_spawned := 0
var _globs_popped := 0
var _sentinel_seen := false
var _sentinel_killed := false
var _sentinel_armor_ok := false


func _ready() -> void:
	Engine.time_scale = TIME_SCALE
	reel = load("res://scenes/reel_03.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	reel.reel_finished.connect(_on_finished)
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is Sentinel:
			_sentinel_seen = true
			n.died.connect(func(_e: EnemyBase, _k: int, weak: bool) -> void: _sentinel_killed = true; _sentinel_armor_ok = weak)
		if n is SpitGlob:
			_globs_spawned += 1
			n.popped.connect(func(_g: Node, _p: int) -> void: _globs_popped += 1))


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
	for g in get_tree().get_nodes_in_group("globs"):
		if _visible(g.global_position):
			_globs_seen += 1
			return g
	var t3 := _pick_target2()
	if t3 == null:
		for dk in get_tree().get_nodes_in_group("gallery_ducks"):
			if _visible(dk.aim_point()):
				return dk
	return t3


func _pick_target2() -> Node3D:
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
	_check(stats.townsfolk_total >= 7, "fairgoers came out to be rescued (%d)" % stats.townsfolk_total)
	_check(stats.townsfolk_saved >= stats.townsfolk_total / 2, "the bot saved most of them (%d of %d)" % [stats.townsfolk_saved, stats.townsfolk_total])
	_check(stats.kills >= 35, "pods killed (%d)" % stats.kills)
	_check(_sentinel_seen and _sentinel_killed, "the robot guard rises out of the big top and goes down")
	_check(_sentinel_armor_ok, "it went down to shots through the open visor")
	print("globs spat %d, shot down %d" % [_globs_spawned, _globs_popped])
	var said := "\n".join(reel.lines_said)
	print(said)
	_check(said.contains("They spit spores"), "Dr. Cross explains the spore pods")
	_check(said.contains("left a guard behind"), "Dr. Cross names the robot")
	_check(said.contains("Everyone else up there"), "the saucer leaves for home")
	_check(said.contains("Mirrors!"), "the Hall of Mirrors plays")
	_check(said.contains("into the coaster"), "everyone piles into the coaster")
	_check((reel.get_node("ShootingGallery") as ShootingGallery).ducks_left < 12, "ducks got knocked down")
	_check((reel.get_node("BigTop") as BigTop).played, "the big top's roof bursts off")
	_check(reel.film.get_burn() > 0.95, "the night ends on static")
	_check(reel.end_line.contains("MOTHERSHIP"), "end card teases the last night")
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
