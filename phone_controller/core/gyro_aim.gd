class_name GyroAim
extends RefCounted
## Turns raw gyroscope rates into aim angles, Wii-remote style.
##
## Relative aiming: rotation rate is integrated into yaw/pitch degrees, with
## (0, 0) = wherever you last recentered (the middle of the TV). The screen
## edges act as walls, so overshooting just drags the reference along.
##
## Drift control: while the phone is held still we slowly learn the gyro's
## resting bias and subtract it. Recenter fixes whatever is left.
##
## Flick reload: a sharp downward flick reloads, and the aim movement from the
## flick's wind-up is undone so the crosshair doesn't jump.
##
## Any hold: with gravity available, turning is measured around the real
## world "up" and tilting around the real horizontal, so the phone can be held
## flat, on its side, or anywhere between - only the pointing edge matters.
##
## Ducking: point the phone at the floor (well below where you calibrated) to
## duck into cover; raise it back toward the TV to pop up. While the phone
## points below the screen the crosshair stays frozen, so you come back up
## aiming where you left off. Needs the gravity sensor.

enum Grip {
	REMOTE,  ## Top edge points at the TV, held at any roll (default).
	CAMERA,  ## Back of the phone points at the TV (screen facing you).
}

## Device axis that points at the TV for each grip.
const POINTING_AXIS := {Grip.REMOTE: Vector3(0, 1, 0), Grip.CAMERA: Vector3(0, 0, -1)}

var grip: Grip = Grip.REMOTE
var sensitivity := 1.0
var invert_x := false
var invert_y := false
## Full-screen width/height in degrees (sent by the PC in WELCOME).
var range_x := 34.0
var range_y := 19.125

## Downward flick speed that counts as a reload (rad/s, ~290 deg/s).
var flick_threshold := 5.0
## Rates below this (rad/s) after bias removal are ignored as noise.
var deadzone := 0.008

var yaw := 0.0    ## degrees, + right
var pitch := 0.0  ## degrees, + down
var bias := Vector3.ZERO

var _t := 0.0
var _still_t := 0.0
var _suppress_until := 0.0
var _flick_ready_at := 0.0
var _history: Array[Vector3] = []  # (time, d_yaw, d_pitch) of applied moves
var _up := Vector3.ZERO     # world up, in phone coordinates (unit)
var _right := Vector3.ZERO  # world horizontal "right", in phone coordinates
## True when the last sample used gravity (any-hold mode).
var using_gravity := false

## Degrees below the calibrated aim that count as "pointing at the floor".
var duck_enter := 32.0
var duck_exit := 22.0
## The pose must be held this long before you duck (so flicks don't count).
var duck_hold := 0.12
## True while ducked into cover.
var ducking := false
## Pointing elevation in degrees (+ up), and the one saved at recenter.
var elevation := 0.0
var calib_elevation := 0.0
var _duck_pose_t := 0.0


func recenter() -> void:
	yaw = 0.0
	pitch = 0.0
	_history.clear()
	calib_elevation = elevation
	ducking = false
	_duck_pose_t = 0.0


## How far below the calibrated aim the phone is pointing (degrees, + = lower).
func drop() -> float:
	return calib_elevation - elevation


## Below this the phone is pointing off the bottom of the TV: aim freezes.
func aim_zone() -> float:
	return maxf(14.0, range_y * 0.5 / maxf(sensitivity, 0.1) + 4.0)


## Yaw rate (+right) and pitch rate (+down) in rad/s for the current grip,
## assuming the classic hold (only used when there's no gravity sensor).
func grip_rates(g: Vector3) -> Vector2:
	match grip:
		Grip.CAMERA:
			return Vector2(-g.x, g.y)
		_:
			return Vector2(-g.z, -g.x)


## Yaw/pitch rates measured around the real world axes, whatever the roll.
## `gravity` is Godot's Input.get_gravity(): points down, in phone coordinates.
func world_rates(w: Vector3, gravity: Vector3) -> Vector2:
	var up := -gravity.normalized()
	_up = up if _up == Vector3.ZERO else _up.slerp(up, 0.5).normalized()
	var f: Vector3 = POINTING_AXIS[grip]
	var flat := f - _up * f.dot(_up)  # pointing direction, levelled
	if flat.length() > 0.2:           # not aiming straight up or down
		_right = flat.normalized().cross(_up)
	if _right == Vector3.ZERO:
		return grip_rates(w)
	# Turning right = clockwise seen from above = negative spin about up.
	# Tipping down = negative spin about the right axis.
	return Vector2(-w.dot(_up), -w.dot(_right))


## Feed one gyroscope sample (rad/s) and, if available, the gravity vector.
## Returns true if this sample was a flick.
func step(raw: Vector3, dt: float, gravity := Vector3.ZERO) -> bool:
	_t += dt
	_learn_bias(raw, dt)
	using_gravity = gravity.length() > 4.0
	var r := world_rates(raw - bias, gravity) if using_gravity else grip_rates(raw - bias)
	if using_gravity:
		_update_duck(gravity, dt)

	var flicked := false
	if r.y > flick_threshold and _t >= _flick_ready_at:
		flicked = true
		_flick_ready_at = _t + 0.6
		_suppress_until = _t + 0.3
		# Undo the wind-up: the moves just before the flick crossed the line.
		for h in _history:
			if _t - h.x <= 0.15:
				yaw -= h.y
				pitch -= h.z
		_history.clear()
	if _t < _suppress_until:
		return flicked

	if using_gravity and drop() > aim_zone():
		return flicked  # pointing at the floor: hold the crosshair still
	if absf(r.x) < deadzone:
		r.x = 0.0
	if absf(r.y) < deadzone:
		r.y = 0.0
	if invert_x:
		r.x = -r.x
	if invert_y:
		r.y = -r.y
	_apply(rad_to_deg(r.x) * dt * sensitivity, rad_to_deg(r.y) * dt * sensitivity)
	return flicked


## Touchpad fallback: deltas already in degrees.
func add_degrees(d_yaw: float, d_pitch: float) -> void:
	_apply(d_yaw, d_pitch)


func _apply(d_yaw: float, d_pitch: float) -> void:
	var ny := clampf(yaw + d_yaw, -range_x * 0.5, range_x * 0.5)
	var np := clampf(pitch + d_pitch, -range_y * 0.5, range_y * 0.5)
	_history.append(Vector3(_t, ny - yaw, np - pitch))
	while not _history.is_empty() and _t - _history[0].x > 0.2:
		_history.pop_front()
	yaw = ny
	pitch = np


func _update_duck(gravity: Vector3, dt: float) -> void:
	var up := -gravity.normalized()
	var f: Vector3 = POINTING_AXIS[grip]
	elevation = rad_to_deg(asin(clampf(f.dot(up), -1.0, 1.0)))
	if not ducking:
		if drop() > duck_enter:
			_duck_pose_t += dt
			if _duck_pose_t >= duck_hold:
				ducking = true
		else:
			_duck_pose_t = 0.0
	elif drop() < duck_exit:
		ducking = false
		_duck_pose_t = 0.0


func _learn_bias(raw: Vector3, dt: float) -> void:
	if raw.distance_to(bias) < 0.04:
		_still_t += dt
		if _still_t > 0.5:
			bias = bias.lerp(raw, minf(1.0, dt * 0.6))
	else:
		_still_t = 0.0
