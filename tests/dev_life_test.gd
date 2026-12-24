extends Node
## Night life (scenery/ambient_life.gd) and the playtest helpers
## (core/dev_tools.gd).   godot --headless res://tests/dev_life_test.tscn

var _failures := 0


func _ready() -> void:
	for amb in ["amb_field", "amb_creek", "amb_woods", "amb_town"]:
		_check(Sfx.LOOPS.has(amb) and Sfx.LOOPS[amb].get_length() > 20.0, "%s loads and loops" % amb)
	for k in ["dog_far", "owl", "whippoorwill", "bullfrog", "screech"]:
		_check(Sfx.SOUNDS.has(k), "%s loads" % k)
	for n in [1, 3, 5]:
		var r = load("res://scenes/night_%02d.tscn" % n).instantiate()
		r.wait_for_phone = false
		add_child(r)
		for i in 3:
			await get_tree().process_frame
		var life: AmbientLife = r.get_node("Landscape").ambient
		_check(life != null, "night %d has night life (%s)" % [n, life.profile if life else "-"])
		if life:
			_check(life.counts["fireflies"] > 0 and life.counts["mist"] > 0, "night %d: %d fireflies, %d mist sheets, %d moths" % [n, life.counts["fireflies"], life.counts["mist"], life.counts["moths"]])
		if n == 1:
			_check(life.counts["moths"] > 0, "moths round the farm's lights")
			var before: float = r.runner.progress
			var nxt: int = r.runner._next
			DevTools.skip(60.0)
			_check(r.runner.progress >= before + 59.0 and r.runner._next > nxt, "skip ahead jumps the truck 60 m past its events (%.0f->%.0f m, event %d->%d of %d)" % [before, r.runner.progress, nxt, r.runner._next, r.runner._events.size()])
			DevTools.god = true
			var hearts: int = r.players[0].hearts if r.players[0].has("hearts") else -1
			r._hurt_player(0, Vector3.ZERO)
			_check(not r.players[0].has("hearts") or r.players[0].hearts == hearts, "god mode: no damage")
			DevTools.god = false
		if n == 3:
			_check(life.profile == "creek", "the creek gets frogs and mist on the water")
		r.queue_free()
		await get_tree().process_frame
	print("DONE failures=%d" % _failures)
	get_tree().quit()


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
