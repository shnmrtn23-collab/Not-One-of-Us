extends Node
## Gamepad input source for GunInput - a fallback for when there's no phone.
## Left (or right) stick moves the crosshair, right trigger or RB fires,
## A fires too during a night, X reloads, left trigger or LB ducks,
## Start pauses (ui/pause_menu.gd). Menus use the d-pad and A as usual.
## Every pad drives player 1; co-op partners join with phones.

@export var player_id := 0
## Crosshair speed in screen-widths a second at full tilt (times the
## AIM SENSITIVITY setting).
@export var speed := 0.95
const DEADZONE := 0.18
const TRIGGER_ON := 0.55
const TRIGGER_OFF := 0.35

var _fire_held := false
var _duck_held := false
var _duck_button := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if Input.get_connected_joypads().is_empty():
		return
	var stick := Vector2.ZERO
	for pad in Input.get_connected_joypads():
		var l := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		var r := Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		for s in [l, r]:
			if s.length() > stick.length():
				stick = s
	move_aim(stick, delta)

	var trig := 0.0
	var duck := 0.0
	for pad in Input.get_connected_joypads():
		trig = maxf(trig, Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT))
		duck = maxf(duck, Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT))
	if not _fire_held and trig > TRIGGER_ON:
		_fire_held = true
		_fire()
	elif _fire_held and trig < TRIGGER_OFF:
		_fire_held = false
	var duck_now := _duck_button or duck > TRIGGER_ON or (_duck_held and duck > TRIGGER_OFF)
	if duck_now != _duck_held:
		_duck_held = duck_now
		GunInput.set_ducking(player_id, duck_now)


## Nudge the crosshair by a stick reading (also used by the tests).
func move_aim(stick: Vector2, delta: float) -> void:
	var m := stick.length()
	if m < DEADZONE:
		return
	# Gentle near the centre for fine aim, fast at full tilt.
	var k := pow((minf(m, 1.0) - DEADZONE) / (1.0 - DEADZONE), 1.6)
	var sens := 1.0
	if has_node("/root/Save"):
		sens = float(Save.settings.get("aim", 1.0))
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1.0)
	var v := stick / m * k * speed * sens * delta
	v.y *= aspect  # same speed in pixels both ways
	GunInput.set_aim_uv(player_id, GunInput.get_aim_uv(player_id) + v)


func _input(event: InputEvent) -> void:
	if not event is InputEventJoypadButton:
		return
	match event.button_index:
		JOY_BUTTON_RIGHT_SHOULDER:
			if event.pressed:
				_fire()
		JOY_BUTTON_A:
			# A is also "accept" in menus; only fire with it in a night.
			if event.pressed and not get_tree().paused and get_tree().current_scene is ReelDirector:
				_fire()
		JOY_BUTTON_X:
			if event.pressed:
				GunInput.press_reload(player_id)
		JOY_BUTTON_LEFT_SHOULDER:
			_duck_button = event.pressed
			if _duck_button != _duck_held:
				_duck_held = _duck_button
				GunInput.set_ducking(player_id, _duck_button)


func _fire() -> void:
	if get_tree().paused:
		return  # the pause menu takes A; a lost-phone card takes the mouse
	GunInput.press_fire(player_id)
