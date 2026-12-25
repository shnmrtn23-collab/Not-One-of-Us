extends Node
## The story: radio intermissions, the copy of Dr. Cross, the two big
## choices, familiar faces, endings and the Gazette.
##   godot --headless res://tests/story_test.tscn

var _failures := 0


func _ready() -> void:
	Save.reset_progress()
	Save.set_setting("difficulty", 1)

	# --- Story data -------------------------------------------------------------
	var keys := ["opening", "after_1", "after_2", "after_3", "after_4", "after_5", "after_5_alone", "after_6", "after_7",
		"after_8_real", "after_8_copy", "ending_dawn", "ending_augustus", "ending_calm", "ending_not_one"]
	var empty := []
	for k in keys:
		if Story.script(k, Save.story).size() < 3:
			empty.append(k)
	_check(empty.is_empty(), "every radio scene has lines %s" % str(empty))
	_check(Story.after_night(5, {"faces": {"mabel": true}}) == "after_5" and Story.after_night(5, {"faces": {}}) == "after_5_alone", "Night 5's scene depends on Mabel")
	_check(Story.after_night(8, {"cross": "copy"}) == "after_8_copy" and Story.after_night(8, {"cross": "real"}) == "after_8_real", "Night 8's scene depends on which Cross")
	_check(Story.ending_for({"cross": "real", "june": "real"}) == "dawn" and Story.ending_for({"cross": "copy", "june": "real"}) == "augustus"
		and Story.ending_for({"cross": "real", "june": "copy"}) == "calm" and Story.ending_for({"cross": "copy", "june": "copy"}) == "not_one", "two choices, four endings")
	var faces_saved := Story.faces({"faces": {"mabel": true, "pastor": false}})
	_check(String(faces_saved[0].text).begins_with("Mabel's Diner reopens") and String(faces_saved[1].text).contains("No one knows who rang it"), "the epilogue names who you saved and who you lost")
	_check(Sfx.has_voice("DALE", "Good evening, Cotton Hollow. Folks, look up tonight. The weather bureau says we're in for a meteor shower the like of which this county's never seen."), "the radio announcer is voiced")
	_check(Sfx.has_voice("CROSS_COPY", Story.copy_line("The big top! Folks are trapped in the big top!")), "the copy of Cross has its own voice")

	# --- The radio scene ----------------------------------------------------------
	RadioScene.pending_key = "after_4"
	RadioScene.pending_next = ""
	var radio: RadioScene = load("res://scenes/radio.tscn").instantiate()
	add_child(radio)
	await _secs(4.5)
	_check(radio.lines_shown.size() >= 1 and radio.lines_shown[0].begins_with("GUARD:"), "the radio scene plays its lines: %s" % str(radio.lines_shown))
	radio._skip = true
	await _secs(0.3)
	_check(radio.finished, "pulling the trigger skips it")
	radio.queue_free()
	await _frames(2)

	# --- The copy of Dr. Cross on the radio (Night 7) ------------------------------
	var r7: ReelDirector = await _load(7)
	r7.say("DR. CROSS", "The big top! Folks are trapped in the big top!", 2.0, true, true, 5.0)
	await _frames(3)
	_check(" ".join(r7.lines_said).contains("CROSS_COPY: The big top. Everyone is waiting"), "in Night 7 the copy does the talking, its own way")
	r7.queue_free()
	await _frames(2)

	# --- Night 8: two Crosses. Shoot the copy. -------------------------------------
	var r8: ReelDirector = await _load(8)
	r8.runner.stop()
	r8.story_choice("cross")
	await _frames(3)
	_check(is_instance_valid(r8._choice_real) and is_instance_valid(r8._choice_copy), "two Dr. Crosses come toward the truck")
	_check(r8._choice_real.outfit == 8 and r8._choice_copy.impostor and r8._choice_copy.get_node_or_null("Shadow") == null, "same coat; only the real one has a shadow")
	_check(r8._choice_real.model_name == "dr_cross" and r8._choice_copy.model_name == "dr_cross_copy", "the real Dr. Cross and the copy use their own models")
	_check(r8.copy_cross(), "until you choose, the radio voice is still the copy")
	r8._choice_copy.receive_hit(1.0, 0, false, Vector3.ZERO)
	await _frames(2)
	_check(Save.story.cross == "real" and r8._choice_result == "real", "shooting the copy saves the real Dr. Cross")
	_check(not r8.copy_cross(), "after that the real Cross does the talking")
	await _until(func() -> bool: return r8._choice_done, 15.0)
	_check(r8._choice_done, "the choice resolves when the real one reaches the truck")
	r8.queue_free()
	await _frames(2)

	# --- Night 8 again: shoot the real one (Normal). --------------------------------
	var r8b: ReelDirector = await _load(8)
	r8b.runner.stop()
	r8b.story_choice("cross")
	await _frames(3)
	r8b._choice_real.receive_hit(1.0, 0, false, Vector3.ZERO)
	await _frames(2)
	_check(Save.story.cross == "copy", "shooting the real one lets the copy in")
	_check(" ".join(r8b.lines_said).contains(Story.CROSS_WRONG) or r8b._lines.size() > 0, "Gus calls for the Doc")
	r8b.queue_free()
	await _frames(2)

	# --- Night 8 on Easy: one warning, then nobody shot = the copy rides along. -----
	Save.set_setting("difficulty", 0)
	var r8c: ReelDirector = await _load(8)
	r8c.runner.stop()
	r8c.story_choice("cross")
	await _frames(3)
	r8c._choice_real.receive_hit(1.0, 0, false, Vector3.ZERO)
	await _frames(2)
	_check(r8c._choice_result == "" and r8c._choice_retry == 0, "on Easy the first wrong shot only gets a warning")
	await _until(func() -> bool: return r8c._choice_result != "", 20.0)
	_check(Save.story.cross == "copy", "nobody shot: the copy reaches the truck and rides along")
	r8c.queue_free()
	Save.set_setting("difficulty", 1)
	await _frames(2)

	# --- Night 9: two Junes, humming. ------------------------------------------------
	var r9: ReelDirector = await _load(9)
	r9.runner.stop()
	r9.story_choice("june")
	await _frames(3)
	_check(r9._choice_real.outfit == 9 and r9._choice_real.hum == "hum_real" and r9._choice_copy.hum == "hum_wrong", "two Junes: one hums the right hymn, one the wrong tune")
	_check(r9._choice_copy.get_node_or_null("Hum") != null, "the hum plays from where she stands")
	r9._choice_copy.receive_hit(1.0, 0, false, Vector3.ZERO)
	await _frames(2)
	_check(Save.story.june == "real", "shooting the copy frees the real June")
	r9.queue_free()
	await _frames(2)

	# --- Familiar faces (Night 5): Mabel reaches the truck. --------------------------
	var r5: ReelDirector = await _load(5)
	r5.runner.stop()
	r5.runner.set_process(false)
	var sp := EnemySpawner.new()
	sp.wave = 50
	sp.townsfolk = true
	sp.outfit = 0
	add_child(sp)
	sp.global_position = r5.camera.global_position + Vector3(2, -r5.camera.global_position.y, -8)
	r5._spawn_townsfolk(sp)
	await _until(func() -> bool: return r5._faces_saved.get("mabel", false), 12.0)
	_check(r5._faces_saved.get("mabel", false), "Mabel reaching the truck counts as saving her")
	await _until(func() -> bool: return " ".join(r5.lines_said).contains("she left with the pastor"), 8.0)
	_check(" ".join(r5.lines_said).contains("she left with the pastor"), "Mabel tells Gus about June")
	r5.finish()
	await _frames(2)
	_check(Save.story.faces.get("mabel", false) and Save.story.faces.has("dill") and not Save.story.faces.dill, "the night writes who was saved (Mabel) and who wasn't (Mr. Dill)")
	r5.queue_free()
	await _frames(2)

	# --- Endings and the Gazette ------------------------------------------------------
	_check(not Save.gazette_unlocked(3), "Gazette pages start locked")
	Save.best[3] = {"score": 1, "stars": 3}
	_check(Save.gazette_unlocked(3), "a silver medal prints the night's front page")
	Save.saw_ending("dawn")
	_check(Story.gazette_page(9, true)[1] == "WHAT HAPPENED IN COTTON HOLLOW?", "after the best ending, page 9 is the week-later edition")
	GazetteScene.page = 9
	var gz: GazetteScene = load("res://scenes/gazette.tscn").instantiate()
	add_child(gz)
	await _frames(3)
	_check(gz.page_text()[1] == "WHAT HAPPENED IN COTTON HOLLOW?", "the Gazette page draws")
	gz.queue_free()
	await _frames(2)
	var title: Node = load("res://scenes/title.tscn").instantiate()
	add_child(title)
	await _frames(3)
	var has_extras := false
	for it in title._items:
		has_extras = has_extras or String(it.text).begins_with("EXTRAS")
	_check(has_extras, "the title has Extras")
	title._show_screen("gazette")
	_check(title._items.size() == 10 and not title._items[0].get("do", Callable()).is_valid() and title._items[2].get("do", Callable()).is_valid(), "the Gazette list shows locked and printed pages")
	title.queue_free()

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


func _secs(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _until(cond: Callable, timeout: float) -> void:
	var end := Time.get_ticks_msec() + int(timeout * 1000.0)
	while not cond.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _check(ok: bool, what: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + what)
	if not ok:
		_failures += 1
