extends Node
## Checks the walkie-talkie: clips load, lines rate-limit, urgent ones cut in.
##   godot --headless res://tests/walkie_test.tscn

var _failures := 0


func _ready() -> void:
	var w := Walkie.new()
	add_child(w)
	await get_tree().process_frame
	var total := 0
	for line in SaucerProto.VOICE_NAMES:
		total += w._takes[line].size()
	_check(total == 20, "all 20 walkie-talkie clips load (%d)" % total)
	_check(w.say("reload"), "a line plays")
	_check(not w.say("reload"), "the same line can't repeat right away")
	_check(not w.say("bullseye"), "a normal line doesn't talk over another")
	_check(w.say("look_out"), "an urgent line cuts in")
	w.volume = 0.0
	w._player.stop()
	_check(not w.say("hurt"), "volume off means silence")
	w.volume = 0.8
	var takes := {}
	for i in 6:
		w._last_time.clear()
		w._player.stop()
		w.say("hurt")
		takes[w._last_take["hurt"]] = true
	_check(takes.size() > 1, "takes rotate")
	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
