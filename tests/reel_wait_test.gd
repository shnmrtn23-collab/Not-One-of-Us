extends Node
## Checks the ride waits on the title card for a phone (or mouse click).
##   godot --headless res://tests/reel_wait_test.tscn

var _failures := 0


func _ready() -> void:
	var reel: ReelDirector = preload("res://scenes/night_02.tscn").instantiate()
	add_child(reel)
	await get_tree().create_timer(4.0).timeout
	_check(reel.waiting_for_player and not reel.runner.moving, "ride waits while no phone is connected")
	_check(not reel.gun.enabled, "gun is off while waiting")

	GunInput.press_fire(0)  # a mouse click starts the show
	await get_tree().create_timer(0.2).timeout
	_check(reel.gun.ammo == reel.gun.clip_size, "the starting click doesn't spend a bullet")
	await get_tree().create_timer(reel.start_delay + 0.5).timeout
	_check(reel.runner.progress > 0.5, "ride starts after the title card")

	for i in reel.gun.clip_size:
		GunInput.press_fire(0)
	await get_tree().physics_frame
	_check(reel.gun.ammo == 0, "six shots empty the gun")
	GunInput.press_fire(0)  # trigger on empty
	await get_tree().create_timer(reel.gun.reload_time + 0.1).timeout
	_check(reel.gun.ammo == reel.gun.clip_size, "pulling the trigger on empty reloads in %.1fs" % reel.gun.reload_time)

	# Dialogue queue: stale lines drop, urgent lines cut in.
	reel.say("A", "first line", 1.0, false, true)  # clear the reel's own chatter first
	reel.say("B", "goes stale", 1.0, false, false, 0.3)
	reel.say("C", "still fresh", 1.0, false, false, 5.0)
	await get_tree().create_timer(0.1).timeout
	_check(reel.hud.line_showing() == "first line", "lines show one at a time")
	await get_tree().create_timer(1.4).timeout
	_check(reel.hud.line_showing() == "still fresh", "a line that waited too long is skipped")
	reel.say("D", "URGENT", 1.0, false, true)
	await get_tree().create_timer(0.1).timeout
	_check(reel.hud.line_showing() == "URGENT", "an urgent line interrupts")
	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
