extends Node
## Headless checks for the aim math and wire format.
##   godot --headless res://tests/gyro_test.tscn

var _failures := 0


func _ready() -> void:
	_test_turn()
	_test_bias()
	_test_flick()
	_test_clamp_and_grip()
	_test_any_hold()
	_test_duck()
	_test_proto()
	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _run(a: GyroAim, g: Vector3, seconds: float, dt := 1.0 / 60.0) -> int:
	var flicks := 0
	var t := 0.0
	while t < seconds - 0.0001:
		if a.step(g, dt):
			flicks += 1
		t += dt
	return flicks


func _test_turn() -> void:
	var a := GyroAim.new()
	_run(a, Vector3(0, 0, -0.4), 0.5)  # turn right at ~23 deg/s for 0.5 s
	_check(absf(a.yaw - 11.46) < 0.6, "remote grip: turning right moves aim right (yaw %.2f)" % a.yaw)
	a.recenter()
	_run(a, Vector3(0.3, 0, 0), 0.5)   # tip the top edge up
	_check(a.pitch < -4.0, "remote grip: tipping up aims up (pitch %.2f)" % a.pitch)


func _test_bias() -> void:
	var a := GyroAim.new()
	var bias := Vector3(0.012, -0.006, 0.018)  # a typical cheap-gyro offset
	_run(a, bias, 240.0)  # four minutes held still
	var drift := Vector2(a.yaw, a.pitch).length()
	_check(drift < 1.7, "bias learning keeps 4 min of still drift under 5%% of screen (%.2f deg)" % drift)
	_check(a.bias.distance_to(bias) < 0.003, "learned bias matches the real offset")


func _test_flick() -> void:
	var a := GyroAim.new()
	_run(a, Vector3.ZERO, 1.0)
	# Wind-up below the threshold, then the snap.
	_run(a, Vector3(-3.0, 0, 0), 0.05)
	var flicks := _run(a, Vector3(-11.0, 0, 0), 0.05)
	flicks += _run(a, Vector3(5.0, 0, 0), 0.1)  # bounce back up
	_run(a, Vector3.ZERO, 0.5)
	_check(flicks == 1, "a downward flick reloads exactly once (%d)" % flicks)
	_check(absf(a.pitch) < 1.0, "flick doesn't leave the crosshair displaced (pitch %.2f)" % a.pitch)


func _test_clamp_and_grip() -> void:
	var a := GyroAim.new()
	_run(a, Vector3(0, 0, -3.0), 1.0)
	_check(is_equal_approx(a.yaw, a.range_x * 0.5), "screen edge acts as a wall")
	var c := GyroAim.new()
	c.grip = GyroAim.Grip.CAMERA
	_run(c, Vector3(-0.4, 0, 0), 0.5)
	_check(c.yaw > 10.0, "camera grip: turning right moves aim right (yaw %.2f)" % c.yaw)
	c.invert_x = true
	c.recenter()
	_run(c, Vector3(-0.4, 0, 0), 0.5)
	_check(c.yaw < -10.0, "invert left/right flips it")


## Simulates the phone held at different rolls around its pointing edge
## (flat, on either side, upside down, tilted up) and checks that turning
## right and tipping up always mean the same thing on screen.
func _test_any_hold() -> void:
	var fwd := Vector3(0, 0, -1)  # world: toward the TV
	var up := Vector3(0, 1, 0)
	var right := fwd.cross(up)
	for roll_deg in [0.0, 90.0, -90.0, 180.0, 35.0]:
		for tilt_deg in [0.0, 25.0]:
			# Phone axes in world space: top edge (y) at the TV, screen (z) up.
			var b := Basis(right, fwd, up)
			b = b.rotated(fwd, deg_to_rad(roll_deg)).rotated(right, deg_to_rad(tilt_deg))
			var to_phone := b.inverse()
			var gravity := to_phone * (-up * 9.81)

			var a := GyroAim.new()
			a.step(Vector3.ZERO, 1.0 / 60.0, gravity)
			var turn := to_phone * (-up * 0.4)  # clockwise from above = right
			_run_g(a, turn, gravity, 0.5)
			var ok_turn := a.yaw > 10.0 and absf(a.pitch) < 1.0

			a.recenter()
			var tip := to_phone * (right * 0.3)  # pointing edge rises
			_run_g(a, tip, gravity, 0.5)
			var ok_tip := a.pitch < -6.0 and absf(a.yaw) < 1.0
			_check(ok_turn and ok_tip and a.using_gravity,
				"any hold: roll %d°, tilt %d° (turn yaw %.1f, tip pitch %.1f)" % [roll_deg, tilt_deg, a.yaw, a.pitch])


## Gravity as seen by a phone pointed at the TV, rolled and tipped (+ = up).
func _pose_gravity(roll_deg: float, tilt_deg: float) -> Array:
	var fwd := Vector3(0, 0, -1)
	var up := Vector3(0, 1, 0)
	var right := fwd.cross(up)
	var b := Basis(right, fwd, up)
	b = b.rotated(fwd, deg_to_rad(roll_deg)).rotated(right, deg_to_rad(tilt_deg))
	var to_phone := b.inverse()
	return [to_phone * (-up * 9.81), to_phone]


func _test_duck() -> void:
	for roll_deg in [0.0, 90.0, -60.0]:
		var a := GyroAim.new()
		var aim_pose: Array = _pose_gravity(roll_deg, 8.0)
		_run_g(a, Vector3.ZERO, aim_pose[0], 0.2)
		a.recenter()
		# Nudge the aim right a little, so we can check it survives the duck.
		_run_g(a, aim_pose[1] * Vector3(0, -0.2, 0), aim_pose[0], 0.5)
		var yaw_before := a.yaw
		var floor_pose: Array = _pose_gravity(roll_deg, -45.0)
		# A one-frame dip (a flick) is not a duck.
		a.step(Vector3.ZERO, 1.0 / 60.0, floor_pose[0])
		_run_g(a, Vector3.ZERO, aim_pose[0], 0.1)
		var flick_ok := not a.ducking
		# Point at the floor and hold: duck. Swinging around down there
		# leaves the crosshair alone.
		_run_g(a, Vector3.ZERO, floor_pose[0], 0.3)
		var ducked := a.ducking
		_run_g(a, floor_pose[1] * Vector3(0, -0.6, 0), floor_pose[0], 0.5)
		var frozen := absf(a.yaw - yaw_before) < 0.5
		# Halfway back up (-30 from the aim) you're still in cover; at the TV you're up.
		_run_g(a, Vector3.ZERO, _pose_gravity(roll_deg, -20.0)[0], 0.2)
		var sticky := a.ducking
		_run_g(a, Vector3.ZERO, aim_pose[0], 0.2)
		var up_again := not a.ducking
		_check(flick_ok and ducked and frozen and sticky and up_again,
			"duck (roll %d°): flick ignored %s, ducks %s, aim held %s (%.1f→%.1f), hysteresis %s, pops up %s" % [roll_deg, flick_ok, ducked, frozen, yaw_before, a.yaw, sticky, up_again])
	# No gravity sensor: never ducks.
	var n := GyroAim.new()
	_run(n, Vector3(0, 0, 0), 0.5)
	_check(not n.ducking, "no gravity sensor: ducking stays off")


func _run_g(a: GyroAim, g: Vector3, gravity: Vector3, seconds: float) -> void:
	var dt := 1.0 / 60.0
	var t := 0.0
	while t < seconds - 0.0001:
		a.step(g, dt, gravity)
		t += dt


func _test_proto() -> void:
	var d := {"player": 1, "seq": 65535, "fire_count": 255, "reload_count": 3,
		"yaw": -4.25, "pitch": 2.5, "rtt_ms": 17, "flags": 3, "recenter_count": 9}
	var back := SaucerProto.decode_input(SaucerProto.encode_input(d))
	var same := true
	for k in d:
		if not is_equal_approx(float(back[k]), float(d[k])):
			same = false
	_check(same, "INPUT packet round-trips")
	_check(SaucerProto.counter_steps(255, 1) == 2, "fire counter wraps correctly")
	var w := SaucerProto.decode_welcome(SaucerProto.encode_welcome(1, Color(1, 0.85, 0.1), 34.0, 19.125))
	_check(w.player == 1 and is_equal_approx(w.range_x, 34.0), "WELCOME packet round-trips")


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
