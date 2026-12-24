extends Node
## Voices and Reel 2 sounds are in place.
##   godot --headless res://tests/audio_test.tscn

var _failures := 0


func _ready() -> void:
	await get_tree().process_frame
	_check(Sfx._voice_bank != null and Sfx._voice_index.size() >= 70, "voice bank loaded (%d clips)" % Sfx._voice_index.size())
	# Every scripted line in both reels has a recording.
	var missing := []
	for path in ["res://scenes/night_fell.tscn", "res://scenes/reel_01.tscn", "res://scenes/night_sheriff.tscn", "res://scenes/reel_02.tscn", "res://scenes/night_mill.tscn", "res://scenes/reel_03.tscn", "res://scenes/night_mothership.tscn"]:
		var reel := (load(path) as PackedScene).instantiate()
		for ev in reel.get_node("Timeline").get_children():
			if ev is RailEvent and ev.kind == RailEvent.Kind.SAY and not Sfx.has_voice(ev.speaker, ev.text):
				missing.append("%s: %s" % [ev.speaker, ev.text])
		reel.free()
	_check(missing.is_empty(), "every reel line is voiced %s" % str(missing))
	for line in [["GUS", "Order up!"], ["DR. CROSS", "The DYNAMITE, son! Shoot the dynamite!"], ["FOLK2", "HELP!"], ["GUS", "Easy! Shoot the pods, not the neighbors!"]]:
		_check(Sfx.has_voice(line[0], line[1]), "voiced: %s" % line[1])
	var len_s := Sfx.voice("GUS", "Order up!")
	_check(len_s > 0.2 and Sfx.is_speaking(), "a line plays (%.2fs)" % len_s)
	Sfx.stop_voice()
	await get_tree().process_frame
	_check(not Sfx.is_speaking(), "and can be cut off")
	_check(Sfx.bark("FOLK0", "HELP!") > 0.0, "townsfolk can shout over the dialogue")
	_check(Sfx.voice("GUS", "a line nobody recorded") == 0.0, "unrecorded lines stay silent")
	for s in ["bell", "chain", "glass", "zap", "creak", "horn", "calliope", "crowd", "spit", "splat", "buzz", "lift", "rush"]:
		_check(Sfx.SOUNDS.has(s), "sound: %s" % s)
	Sfx.set_ambience("night")
	await get_tree().process_frame
	_check(Sfx._ambience.playing, "night ambience loops")
	Sfx.set_ambience("")
	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
