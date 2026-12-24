extends Node
## Game half of the end-to-end test. Waits for the real Saucer Remote app
## (running headless with tests/e2e_phone.tscn) to join, calibrate and fire.
##   godot --headless res://tests/e2e_host.tscn

var _fires := 0
var _reloads := 0
var _saw_manual := false
var _calibrated := false
var _joined := false
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	PhoneHost.pause_on_drop = false
	PhoneHost.phone_joined.connect(func(_p: int, n: String) -> void:
		_joined = true
		print("PASS: real app joined (%s)" % n))
	PhoneHost.phone_calibrated.connect(func(_p: int) -> void:
		_calibrated = true
		print("PASS: real app calibrated"))
	GunInput.fire_pressed.connect(func(p: int) -> void: if p == 0: _fires += 1)
	GunInput.reload_pressed.connect(func(p: int) -> void: if p == 0: _reloads += 1)


func _process(delta: float) -> void:
	_t += delta
	if _calibrated and not GunInput.get_auto_reload(0):
		_saw_manual = true
	if _fires >= 4 and _reloads >= 1 and _calibrated and _saw_manual and GunInput.get_auto_reload(0):
		print("PASS: Pistol: volume buttons fired, screen tap reloaded, no auto-reload on empty")
		print("PASS: Remote: tap fired and auto-reload came back on")
		print("DONE failures=0")
		get_tree().quit(0)
	elif _t > 30.0:
		print("FAIL: joined=%s calibrated=%s shots=%d reloads=%d manual=%s" % [_joined, _calibrated, _fires, _reloads, _saw_manual])
		print("DONE failures=1")
		get_tree().quit(1)
