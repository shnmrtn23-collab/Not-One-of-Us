extends Node
## Headless playthrough of Reel 1.
## 1) Sends real mouse/key events to check the mouse input path.
## 2) A bot aims at weak spots through GunInput and plays the whole reel.
## Prints PASS/FAIL lines and DONE, then quits.
##   godot --headless res://tests/reel_01_test.tscn

const REEL := preload("res://scenes/reel_01.tscn")
const TIME_SCALE := 3.0
const TIMEOUT := 700.0  # game seconds

## Hold fire this long to soak damage and test continues.
@export var idle_seconds := 0.0

var reel: ReelDirector
var _t := 0.0
var _fire_cd := 0.0
var _done := false
var _failures := 0
var _max_head_turn := 0.0


func _ready() -> void:
	Engine.time_scale = TIME_SCALE
	reel = REEL.instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	reel.reel_finished.connect(_on_finished)
	await get_tree().process_frame
	await _test_mouse_path()


func _test_mouse_path() -> void:
	var size := get_viewport().get_visible_rect().size
	var motion := InputEventMouseMotion.new()
	# Events arrive in window pixels; convert from viewport space so the test
	# holds at any window size (headless windows are tiny).
	motion.position = get_tree().root.get_final_transform() * (size * Vector2(0.25, 0.75))
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await get_tree().process_frame
	_check(GunInput.get_aim_uv(0).distance_to(Vector2(0.25, 0.75)) < 0.01, "mouse motion moves crosshair")

	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = motion.position
	Input.parse_input_event(click)
	await get_tree().process_frame
	_check(reel.gun.ammo == reel.gun.clip_size - 1, "left click fires one shot")

	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.physical_keycode = KEY_R
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().create_timer(0.6).timeout
	_check(reel.gun.ammo == reel.gun.clip_size, "R key reloads")


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	if _t > TIMEOUT:
		_check(false, "reel finished before timeout (progress %.1f / %.1f)" % [reel.runner.progress, reel.runner.get_length()])
		for n in get_tree().get_nodes_in_group("enemies"):
			var e := n as EnemyBase
			print("  stuck enemy wave %d at %s, in frustum %s" % [e.wave, e.global_position, reel.camera.is_position_in_frustum(e.aim_point())])
		_end()
		return

	_max_head_turn = maxf(_max_head_turn, rad_to_deg(reel.runner.head.quaternion.get_angle()))

	if reel._game_over:
		GunInput.press_fire(0)  # buy another ticket
		return

	_fire_cd -= delta
	if _fire_cd > 0.0 or _t < maxf(2.0, idle_seconds):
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


func _pick_target() -> Node3D:
	var best: EnemyBase = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as EnemyBase
		if e == null or e.is_dead() or e.is_hidden():
			continue
		var p := e.aim_point()
		if reel.camera.is_position_behind(p) or not reel.camera.is_position_in_frustum(p):
			continue
		var d := reel.camera.global_position.distance_to(p)
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		for n in get_tree().get_nodes_in_group("practice_targets"):
			var p: Vector3 = n.aim_point()
			if not reel.camera.is_position_behind(p) and reel.camera.is_position_in_frustum(p):
				return n
	return best


func _on_finished(stats: Dictionary) -> void:
	print("STATS ", stats)
	print("REEL LENGTH %.0f game seconds" % _t)
	_check(stats.kills >= 15, "all 15 grunts killed (got %d)" % stats.kills)
	_check(stats.score > 0, "score counted")
	_check(stats.stars >= 1 and stats.stars <= 4, "critic rating in range")
	var cans := reel.get_node("CanRange") as CanRange
	if idle_seconds <= 0.0:
		_check(cans.done and cans.cans_left == 0, "tutorial: all six cans knocked off the fence")
	else:
		_check(cans.done, "tutorial times out and lets the ride go on if nobody shoots")
	# Story beats.
	var said := "\n".join(reel.lines_said)
	print(said)
	_check(reel.lines_said.size() >= 3 and reel.lines_said[0].begins_with("DR. CROSS: Gus, it's Dr. Cross again"), "scientist's radio intro plays first")
	_check(said.contains("crate of dynamite"), "Gus points out the dynamite at the swarm")
	_check((reel.get_node("Barn") as Barn).opened, "barn doors burst open for the ambush")
	_check((reel.get_node("TruckGrab") as TruckGrab).played, "the saucer comes down and lifts the truck")
	_check(reel.film.get_burn() > 0.95, "reel ends on a film burn")
	_check(reel.runner.progress < reel.runner.get_length() - 1.0, "truck never reaches the end of the road (it gets dragged off)")
	if idle_seconds > 0.0:
		_check(stats.continues >= 1 and stats.hearts_lost >= 5, "ran out of hearts and continued (%d tickets)" % stats.continues)
	_check(_max_head_turn > 30.0, "camera turned for the right flank (%.0f deg)" % _max_head_turn)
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
