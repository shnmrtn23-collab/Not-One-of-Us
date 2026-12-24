extends Node
## Arcade mode: all nine nights in one run, one score carried through,
## a medal per night, a cost to get back up, and a saved best run.
##   godot --headless res://tests/arcade_test.tscn

var _failures := 0


func _ready() -> void:
	Save.reset_progress()
	Save.arcade_best = {"score": 0, "medals": []}

	# The title offers it and starts at Night 1.
	var title: Node = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	await _frames(3)
	var idx := -1
	for i in title._items.size():
		if String(title._items[i].text).begins_with("ARCADE"):
			idx = i
	_check(idx >= 0, "the title has ARCADE")
	title.queue_free()
	await _frames(2)
	Save.start_arcade()

	# Night 1: survive it with a score; it carries into Night 2.
	var r1: ReelDirector = await _load(1)
	_check(r1._arcade_running, "Night 1 runs as an arcade night")
	r1.score = 12000
	r1.finish()
	await _frames(3)
	_check(int(Save.arcade.night) == 2 and int(Save.arcade.score) == 12000, "the run moves on to Night 2 with the score (%s)" % str(Save.arcade))
	_check(String(r1.hud._center_label.text).begins_with("NIGHT SURVIVED  -  "), "the end card shows the night's medal: %s" % r1.hud._center_label.text)
	_check((Save.arcade.medals as Array).size() == 1, "one medal recorded")
	r1.queue_free()
	await _frames(2)

	var r2: ReelDirector = await _load(2)
	_check(r2.score == 12000, "Night 2 starts with the carried score (%d)" % r2.score)
	_check(String(r2.hud._sub_label.text).contains("ARCADE  ·  NIGHT 2 OF 9"), "the title card says where you are in the run")
	r2.players[0].out = true
	r2._continue(0)
	await _frames(2)
	_check(r2.score == 12000 - Save.ARCADE_CONTINUE_COST, "getting back up costs points (%d)" % r2.score)
	r2.queue_free()
	await _frames(2)

	# Jump to the last night: finishing it ends the run and saves the best.
	Save.arcade.night = 9
	Save.arcade.score = 90000
	Save.arcade.medals = ["GOLD", "SILVER", "BRONZE", "GOLD", "", "SILVER", "GOLD", "GOLD"]
	var r9: ReelDirector = await _load(9)
	r9.score = 95000
	r9.finish()
	await _frames(3)
	_check(String(r9.hud._center_label.text).begins_with("ARCADE COMPLETE  -  NEW BEST"), "the last night ends the run: %s" % r9.hud._center_label.text)
	_check(String(r9.hud._sub_label.text).contains("Final score 95000"), "the final card shows the total")
	_check(int(Save.arcade_best.score) == 95000 and (Save.arcade_best.medals as Array).size() == 9, "the best run is saved with nine medals")
	_check(r9._arcade_final, "the next trigger goes back to the title")
	r9.queue_free()
	await _frames(2)

	# Night select outside a run is a normal night.
	Save.end_arcade()
	var rn: ReelDirector = await _load(4)
	_check(not rn._arcade_running and rn.score == 0, "a night from night select isn't part of a run")
	rn.queue_free()
	await _frames(2)

	_check(Save.medal_for(4) == "GOLD" and Save.medal_for(3) == "SILVER" and Save.medal_for(2) == "BRONZE" and Save.medal_for(1) == "", "medals: 4 stars gold, 3 silver, 2 bronze")

	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _load(n: int) -> ReelDirector:
	var r: ReelDirector = load(Save.night_path(n)).instantiate()
	r.wait_for_phone = false
	r.start_delay = 0.1
	add_child(r)
	await _frames(5)
	return r


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
