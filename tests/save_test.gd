extends Node
## Saving, the title menu, and settings.
##   godot --headless res://tests/save_test.tscn

var _failures := 0


func _ready() -> void:
	Save.reset_progress()
	_check(not Save.has_progress() and Save.unlocked == 1, "fresh start: only Night 1 open")
	_check(Save.night_number("res://scenes/night_05.tscn") == 5 and Save.night_name(9) == "THE MOTHERSHIP", "nine nights in order")
	Save.record("res://scenes/night_01.tscn", 4200, 3)
	_check(Save.unlocked == 2 and Save.current == 2, "surviving Night 1 opens Night 2 and CONTINUE points there")
	Save.record("res://scenes/night_01.tscn", 1000, 1)
	_check(Save.best[1].score == 4200 and Save.best[1].stars == 3, "keeps the best score and stars")
	# Title menu.
	var title: Node = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	await get_tree().process_frame
	_check(title._items[0].text.begins_with("CONTINUE  -  NIGHT 2"), "menu offers CONTINUE once there's progress")
	title._show_screen("nights")
	_check(title._items.size() == 10, "night select lists nine nights and BACK")
	_check(not title._items[2].get("do", Callable()).is_valid(), "nights you haven't reached are locked")
	_check(title._items[0].text.contains("4200"), "night select shows your best score")
	title._show_screen("settings")
	var sub_i := -1
	for i in title._items.size():
		if title._items[i].get("key", "") == "subtitles":
			sub_i = i
	title._activate(sub_i)
	_check(Save.settings.subtitles == false, "subtitles can be switched off")
	var music_db := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	title._step_volume("music", -1)
	_check(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")) < music_db, "music volume turns down")
	title.queue_free()
	await get_tree().process_frame
	# Settings reach the game.
	Save.set_setting("difficulty", 0)
	var reel: ReelDirector = load("res://scenes/night_02.tscn").instantiate()
	reel.wait_for_phone = false
	add_child(reel)
	await get_tree().process_frame
	_check(reel.max_hearts == 7, "Easy gives more hearts (%d)" % reel.max_hearts)
	reel.hud.show_line("GUS", "Testing", 2.0)
	_check(not reel.hud._line_panel.visible, "subtitles stay hidden when switched off")
	_check(Save.current == 2, "starting a night remembers it for CONTINUE")
	Save.set_setting("difficulty", 1)
	Save.set_setting("subtitles", true)
	Save.reset_progress()
	print("DONE failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
